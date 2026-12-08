import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/backend/contracts/deck_transfer_gateway.dart';
import '../../core/backend/gateway_providers.dart';
import '../../core/database/app_database.dart';
import '../../core/identity/device_user_id.dart';
import '../../core/storage/preferences_provider.dart';
import 'deck_transfer_package.dart';

final legacyDriveMigrationProvider = Provider<LegacyDriveMigration>((ref) {
  return LegacyDriveMigration(
    database: ref.watch(appDatabaseProvider),
    gateway: ref.watch(deckTransferGatewayProvider),
    preferences: ref.watch(sharedPreferencesProvider),
    userId: ref.watch(deviceUserIdProvider),
    isWeb: kIsWeb,
  );
});

/// Passagem única do envio Web → celular e do catálogo para a sincronização
/// completa.
///
/// Os dois fluxos antigos deixaram cópias com data mais nova que a do
/// original: o celular criava os cards dos pacotes recebidos com a data da
/// importação, e a Web criava decks só com o título a partir do catálogo. Na
/// sincronização vence a data mais recente, então essas cópias apagariam os
/// insights dos cards e a descrição e a configuração do agente dos decks. A
/// migração zera a data das cópias nunca editadas, e o original vence.
///
/// Os decks copiados no celular ficam como estão: zerar a data os mandaria
/// para o fim da biblioteca, que é ordenada por ela.
class LegacyDriveMigration {
  const LegacyDriveMigration({
    required AppDatabase database,
    required DeckTransferGateway gateway,
    required SharedPreferences preferences,
    required String userId,
    required bool isWeb,
  }) : _database = database,
       _gateway = gateway,
       _preferences = preferences,
       _userId = userId,
       _isWeb = isWeb;

  final AppDatabase _database;
  final DeckTransferGateway _gateway;
  final SharedPreferences _preferences;
  final String _userId;
  final bool _isWeb;

  Future<void> run({
    required String accessToken,
    required String accountId,
  }) async {
    final doneKey = 'drive_legacy_migrated:$_userId:$accountId';
    if (_preferences.getBool(doneKey) ?? false) {
      return;
    }

    if (_isWeb) {
      await _markCatalogStubs(accessToken, accountId);
    } else {
      await _markPackageCopies(accessToken, accountId);
    }

    if (!await _preferences.setBool(doneKey, true)) {
      throw StateError('Legacy migration could not be recorded');
    }
  }

  /// No celular: recebe os pacotes ainda não importados e marca as cópias.
  Future<void> _markPackageCopies(String accessToken, String accountId) async {
    final importedKey = 'drive_imported_packages:$_userId:$accountId';
    final imported =
        _preferences.getStringList(importedKey)?.toSet() ?? <String>{};
    final cardIds = <String>{};

    await for (final id in _gateway.listPackageIds(accessToken: accessToken)) {
      final DeckTransferPackage package;
      try {
        package = DeckTransferPackage.decode(
          await _gateway.readFile(id, accessToken: accessToken),
        );
      } on DeckTransferFileMissing {
        continue;
      } on FormatException {
        continue;
      }

      if (!imported.contains(id)) {
        await importPackage(package);
      }
      cardIds.addAll(package.cards.map((card) => card.id));
    }

    await (_database.update(_database.cardsTable)..where(
          (table) =>
              table.id.isIn(cardIds) &
              table.updatedAt.equalsExp(table.createdAt),
        ))
        .write(const CardsTableCompanion(updatedAt: Value(0)));
  }

  /// Na Web: os decks trazidos pelo catálogo tinham só o título.
  Future<void> _markCatalogStubs(String accessToken, String accountId) async {
    final deckIds = <String>{};
    await for (final id in _gateway.listCatalogIds(accessToken: accessToken)) {
      try {
        deckIds.addAll(
          decodeDeckCatalog(
            await _gateway.readFile(id, accessToken: accessToken),
          ).map((deck) => deck.id),
        );
      } on DeckTransferFileMissing {
        continue;
      } on FormatException {
        continue;
      }
    }
    await (_database.update(_database.decksTable)..where(
          (table) =>
              table.id.isIn(deckIds) &
              table.userId.equals(_userId) &
              table.updatedAt.equalsExp(table.createdAt),
        ))
        .write(const DecksTableCompanion(updatedAt: Value(0)));
  }

  Future<int> importPackage(DeckTransferPackage package) {
    return _database.transaction(() async {
      final deck = await _database.decksDao.getDeckByIdIncludingDeleted(
        package.deckId,
      );
      if (deck != null && (deck.deletedAt != null || deck.userId != _userId)) {
        return 0;
      }

      final now = DateTime.now().millisecondsSinceEpoch;
      if (deck == null) {
        await _database.decksDao.upsertDeck(
          DecksTableCompanion.insert(
            id: package.deckId,
            userId: _userId,
            title: package.title,
            description: Value(package.description),
            createdAt: now,
            updatedAt: now,
          ),
        );
      }

      var inserted = 0;
      for (final card in package.cards) {
        if (await _database.cardsDao.getCardByIdIncludingDeleted(card.id) !=
            null) {
          continue;
        }
        await _database.cardsDao.upsertCard(
          CardsTableCompanion.insert(
            id: card.id,
            deckId: package.deckId,
            front: card.front,
            back: card.back,
            dueDate: now,
            createdAt: now,
            updatedAt: now,
          ),
        );
        inserted += 1;
      }
      return inserted;
    });
  }
}
