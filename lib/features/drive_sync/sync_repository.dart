import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/ai/deepseek_key_store.dart';
import '../../core/backend/contracts/deck_transfer_gateway.dart';
import '../../core/backend/gateway_providers.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_themes.dart';
import '../../core/database/app_database.dart';
import '../../core/identity/device_user_id.dart';
import '../../core/storage/preferences_provider.dart';
import '../backup/backup_data.dart';
import '../backup/backup_repository.dart';
import 'sync_snapshot.dart';

final syncRepositoryProvider = Provider<SyncRepository>((ref) {
  return SyncRepository(
    database: ref.watch(appDatabaseProvider),
    gateway: ref.watch(deckTransferGatewayProvider),
    preferences: ref.watch(sharedPreferencesProvider),
    userId: ref.watch(deviceUserIdProvider),
  );
});

/// O que uma sincronização trouxe de outros aparelhos.
typedef SyncResult = ({int decks, bool settingsChanged});

/// Mantém todos os aparelhos da mesma conta Google com o mesmo conteúdo.
///
/// Cada instalação é dona de um arquivo por deck e de um de configurações, na
/// pasta privada do app no Drive. Ninguém escreve no arquivo de outro
/// aparelho, então não há escrita concorrente; cada um lê os arquivos dos
/// outros e mescla com as regras do backup (vence o `updatedAt` mais recente,
/// tombstones valem, revisões só somam). Com isso todos convergem.
class SyncRepository {
  SyncRepository({
    required AppDatabase database,
    required DeckTransferGateway gateway,
    required SharedPreferences preferences,
    required String userId,
  }) : _database = database,
       _gateway = gateway,
       _preferences = preferences,
       _userId = userId,
       _backup = BackupRepository(database: database, userId: userId);

  final AppDatabase _database;
  final DeckTransferGateway _gateway;
  final SharedPreferences _preferences;
  final String _userId;
  final BackupRepository _backup;

  /// Baixa o que mudou nos outros aparelhos e depois envia o que mudou aqui.
  ///
  /// Baixar primeiro evita que uma instalação nova, ainda vazia, envie
  /// configurações padrão antes de conhecer as dos outros aparelhos.
  Future<SyncResult> sync({
    required String accessToken,
    required String accountId,
  }) async {
    final result = await _pull(accessToken, accountId);
    await _push(accessToken, accountId);
    return result;
  }

  Future<SyncResult> _pull(String accessToken, String accountId) async {
    final ownIds = _ownFiles(accountId).values.map((file) => file.id).toSet();
    final seenKey = 'drive_sync_seen:$_userId:$accountId';
    final seen = _readMap(seenKey);
    var decks = 0;
    var settingsChanged = false;

    await for (final file in _gateway.listSnapshots(accessToken: accessToken)) {
      if (ownIds.contains(file.id) ||
          (file.checksum.isNotEmpty && seen[file.id] == file.checksum)) {
        continue;
      }

      final Object? json;
      try {
        json = await compute(
          decodeSnapshot,
          await _gateway.readSnapshot(file.id, accessToken: accessToken),
        );
      } on DeckTransferFileMissing {
        continue;
      } on FormatException {
        // Arquivo corrompido: tentar de novo não ajuda, então fica marcado.
        seen[file.id] = file.checksum;
        await _writeMap(seenKey, seen);
        continue;
      }

      if (json is Map<String, dynamic> && json['app'] == kBackupApp) {
        try {
          switch (json['kind']) {
            case 'deck':
              if (await _mergeDeck(json)) {
                decks += 1;
              }
            case kSettingsSnapshotKey:
              settingsChanged = await _mergeSettings(json) || settingsChanged;
          }
        } on BackupException {
          // Formato inválido ou de uma versão mais nova do app: fica marcado
          // e é relido quando o arquivo mudar.
        } on FormatException {
          // Idem.
        }
      }

      seen[file.id] = file.checksum;
      await _writeMap(seenKey, seen);
    }

    return (decks: decks, settingsChanged: settingsChanged);
  }

  /// Returns whether anything from the file was new here.
  Future<bool> _mergeDeck(Map<String, dynamic> json) {
    final backup = backupFromJson(json);
    if (backup.decks.length != 1) {
      throw const FormatException('A deck snapshot holds exactly one deck');
    }
    final deckId = backup.decks.single.id;
    final messages = _mapList(
      json['chatMessages'],
      LocalChatMessage.fromJson,
    ).where((message) => message.deckId == deckId).toList();

    return _database.transaction(() async {
      final summary = await _backup.applyBackup(backup);
      final deck = await _database.decksDao.getDeckByIdIncludingDeleted(deckId);
      // A conversa não tem tombstone: some junto com o deck.
      if (deck == null || deck.deletedAt != null) {
        await _database.chatMessagesDao.deleteMessagesForDeck(deckId);
        return !summary.isEmpty;
      }

      final existing = {
        for (final message
            in await _database.chatMessagesDao.getMessagesForDeck(deckId))
          message.id,
      };
      final added = messages
          .where((message) => !existing.contains(message.id))
          .toList();
      await _database.batch((batch) {
        batch.insertAll(
          _database.chatMessagesTable,
          added.map((message) => message.toCompanion(false)),
          mode: InsertMode.insertOrIgnore,
        );
      });
      return !summary.isEmpty || added.isNotEmpty;
    });
  }

  Future<bool> _mergeSettings(Map<String, dynamic> json) async {
    var changed = false;

    final apiKey = settingFromJson(json['deepseekApiKey']);
    if (apiKey != null && apiKey.updatedAt > _apiKey().updatedAt) {
      final value = apiKey.value?.trim();
      if (value == null || value.isEmpty) {
        await _preferences.remove(DeepSeekKeyNotifier.storageKey);
      } else {
        await _preferences.setString(DeepSeekKeyNotifier.storageKey, value);
      }
      await _preferences.setInt(
        DeepSeekKeyNotifier.updatedAtKey,
        apiKey.updatedAt,
      );
      changed = true;
    }

    final theme = settingFromJson(json['themeMode']);
    if (theme != null &&
        AppThemes.isKnownPreference(theme.value ?? '') &&
        theme.updatedAt > _themeMode().updatedAt) {
      await _preferences.setString(AppConstants.kThemeModeKey, theme.value!);
      await _preferences.setInt(
        AppConstants.kThemeModeUpdatedAtKey,
        theme.updatedAt,
      );
      changed = true;
    }

    return changed;
  }

  Future<void> _push(String accessToken, String accountId) async {
    final snapshots = <String, Map<String, Object?>>{
      kSettingsSnapshotKey: settingsSnapshot(
        apiKey: _apiKey(),
        themeMode: _themeMode(),
      ),
    };
    for (final deck in await _database.decksDao.getAllDecksIncludingDeleted(
      userId: _userId,
    )) {
      snapshots[deck.id] = deckSnapshot(
        deck: deck,
        cards: await _database.cardsDao.getCardsForDeckIncludingDeleted(
          deck.id,
        ),
        reviews: await _database.reviewsDao.getReviewsForDecks([deck.id]),
        messages: await _database.chatMessagesDao.getMessagesForDeck(deck.id),
      );
    }

    final own = _ownFiles(accountId);
    final changed = await compute(encodeChangedSnapshots, (
      snapshots: snapshots,
      previousHashes: {
        for (final MapEntry(:key, :value) in own.entries)
          if (value.hash case final hash?) key: hash,
      },
    ));

    for (final snapshot in changed) {
      var file = own[snapshot.key];
      for (var attempt = 0; ; attempt++) {
        if (file == null) {
          // Registrado antes do envio para uma nova tentativa reutilizar o ID.
          file = (
            id: await _gateway.reserveFileId(accessToken: accessToken),
            hash: null,
          );
          own[snapshot.key] = file;
          await _saveOwnFiles(accountId, own);
        }

        final saved = await _gateway.saveSnapshot(
          file.id,
          snapshot.content,
          name:
              'memora-sync-v1_${_userId.substring(0, 8)}_${snapshot.key}.json',
          accessToken: accessToken,
          create: file.hash == null,
        );
        if (saved) {
          break;
        }
        if (attempt > 0) {
          throw StateError('Sync snapshot could not be recreated');
        }
        // O arquivo foi apagado no Drive: cria outro.
        file = null;
      }

      own[snapshot.key] = (id: file.id, hash: snapshot.hash);
      await _saveOwnFiles(accountId, own);
    }
  }

  /// Configurações que nunca foram alteradas desde esta versão não têm data.
  /// Valem 1 se existem e 0 se não: um valor configurado vence um aparelho
  /// que nunca teve nenhum, e qualquer alteração datada vence as duas.
  SyncedSetting _apiKey() {
    final value = _preferences.getString(DeepSeekKeyNotifier.storageKey);
    return (
      value: value,
      updatedAt:
          _preferences.getInt(DeepSeekKeyNotifier.updatedAtKey) ??
          (value == null ? 0 : 1),
    );
  }

  SyncedSetting _themeMode() {
    final value = _preferences.getString(AppConstants.kThemeModeKey);
    return (
      value: value,
      updatedAt:
          _preferences.getInt(AppConstants.kThemeModeUpdatedAtKey) ??
          (value == null ? 0 : 1),
    );
  }

  /// Arquivos desta instalação: chave (deck ou configurações) → ID no Drive e
  /// hash do último conteúdo enviado. Sem hash, a criação não foi confirmada.
  Map<String, ({String id, String? hash})> _ownFiles(String accountId) {
    return {
      for (final MapEntry(:key, :value) in _readMap(
        _ownFilesKey(accountId),
      ).entries)
        if (value case [final String id, ...final rest])
          key: (id: id, hash: rest.isEmpty ? null : rest.first as String),
    };
  }

  Future<void> _saveOwnFiles(
    String accountId,
    Map<String, ({String id, String? hash})> files,
  ) => _writeMap(_ownFilesKey(accountId), {
    for (final MapEntry(:key, :value) in files.entries)
      key: [value.id, ?value.hash],
  });

  String _ownFilesKey(String accountId) =>
      'drive_sync_files:$_userId:$accountId';

  Map<String, dynamic> _readMap(String key) {
    final source = _preferences.getString(key);
    if (source == null) {
      return {};
    }
    try {
      return jsonDecode(source) as Map<String, dynamic>;
    } on Object {
      return {};
    }
  }

  Future<void> _writeMap(String key, Map<String, Object?> value) async {
    if (!await _preferences.setString(key, jsonEncode(value))) {
      throw StateError('Sync state could not be saved');
    }
  }

  List<T> _mapList<T>(Object? value, T Function(Map<String, dynamic>) parse) {
    if (value is! List) {
      return const [];
    }
    try {
      return value.whereType<Map<String, dynamic>>().map(parse).toList();
    } catch (_) {
      throw const FormatException('Invalid chat messages');
    }
  }
}
