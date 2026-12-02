import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/backend/contracts/deck_transfer_gateway.dart';
import '../../core/backend/gateway_providers.dart';
import '../../core/constants/app_constants.dart';
import '../../core/database/app_database.dart';
import '../../core/identity/device_user_id.dart';
import '../../core/storage/preferences_provider.dart';
import 'deck_transfer_package.dart';

final driveSyncRepositoryProvider = Provider<DriveSyncRepository>((ref) {
  return DriveSyncRepository(
    database: ref.watch(appDatabaseProvider),
    gateway: ref.watch(deckTransferGatewayProvider),
    preferences: ref.watch(sharedPreferencesProvider),
    userId: ref.watch(deviceUserIdProvider),
  );
});

class DriveSyncRepository {
  const DriveSyncRepository({
    required AppDatabase database,
    required DeckTransferGateway gateway,
    required SharedPreferences preferences,
    required String userId,
  }) : _database = database,
       _gateway = gateway,
       _preferences = preferences,
       _userId = userId;

  final AppDatabase _database;
  final DeckTransferGateway _gateway;
  final SharedPreferences _preferences;
  final String _userId;

  Future<void> publishCatalog({
    required String accessToken,
    required String accountId,
    bool force = false,
  }) async {
    final decks = await _database.decksDao.getAllDecks(userId: _userId);
    decks.sort((left, right) => left.id.compareTo(right.id));
    final payload = encodeDeckCatalog(
      decks.map((deck) => (id: deck.id, title: deck.title)),
    );
    final key = 'drive_deck_catalog:$_userId:$accountId';
    final saved = _preferences.getStringList(key) ?? const [];
    if (!force && saved.length == 2 && saved[1] == payload) {
      return;
    }

    final previousId = saved.firstOrNull;
    if (previousId != null &&
        await _gateway.saveCatalog(
          previousId,
          payload,
          accessToken: accessToken,
          create: saved.length == 1,
        )) {
      await _saveCatalogCheckpoint(key, [previousId, payload]);
      return;
    }

    final id = await _gateway.reserveCatalogId(accessToken: accessToken);
    // Registrado antes do envio para uma nova tentativa reutilizar o ID.
    await _saveCatalogCheckpoint(key, [id]);
    if (await _gateway.saveCatalog(
      id,
      payload,
      accessToken: accessToken,
      create: true,
    )) {
      await _saveCatalogCheckpoint(key, [id, payload]);
    } else {
      throw StateError('Catalog could not be created');
    }
  }

  Future<void> _saveCatalogCheckpoint(String key, List<String> values) async {
    if (!await _preferences.setStringList(key, values)) {
      throw StateError('Catalog checkpoint could not be saved');
    }
  }

  Future<List<CatalogDeck>> loadCatalog(String accessToken) async {
    final decksById = <String, CatalogDeck>{};
    await for (final id in _gateway.listCatalogIds(accessToken: accessToken)) {
      try {
        final payload = await _gateway.readPackage(
          id,
          accessToken: accessToken,
        );
        for (final deck in decodeDeckCatalog(payload)) {
          decksById.putIfAbsent(deck.id, () => deck);
        }
      } on DeckTransferFileMissing {
        continue;
      } on FormatException {
        continue;
      }
    }
    return decksById.values.toList()..sort(
      (left, right) =>
          left.title.toLowerCase().compareTo(right.title.toLowerCase()),
    );
  }

  Future<void> syncCatalog(String accessToken) async {
    final decks = await loadCatalog(accessToken);
    final now = DateTime.now().millisecondsSinceEpoch;
    await _database.batch((batch) {
      batch.insertAll(_database.decksTable, [
        for (final deck in decks)
          DecksTableCompanion.insert(
            id: deck.id,
            userId: _userId,
            title: deck.title,
            createdAt: now,
            updatedAt: now,
          ),
      ], mode: InsertMode.insertOrIgnore);
    });
  }

  Future<void> publish(String deckId, String accessToken) async {
    final (deck, cards) = await _database.transaction(() async {
      final deck = await _database.decksDao.getDeckById(deckId);
      if (deck == null || deck.userId != _userId) {
        throw StateError('Deck not available');
      }
      return (deck, await _database.cardsDao.getCardsForDeck(deckId));
    });

    // Cada publicação é independente. Uma falha entre lotes é recuperável
    // porque a importação insere pelos IDs originais.
    const limit = AppConstants.kMaxCardsPerImport;
    for (var start = 0; start < math.max(1, cards.length); start += limit) {
      final package = DeckTransferPackage(
        deckId: deck.id,
        title: deck.title,
        description: deck.description,
        cards: [
          for (final card in cards.getRange(
            start,
            math.min(start + limit, cards.length),
          ))
            TransferCard(id: card.id, front: card.front, back: card.back),
        ],
      );
      await _gateway.publish(package.encode(), accessToken: accessToken);
    }
  }

  Future<({int cards, bool hasInvalidPackages})> pull({
    required String accessToken,
    required String accountId,
  }) async {
    final storageKey = 'drive_imported_packages:$_userId:$accountId';
    final imported =
        _preferences.getStringList(storageKey)?.toSet() ?? <String>{};
    var cards = 0;
    var hasInvalidPackages = false;

    await for (final id in _gateway.listPackageIds(accessToken: accessToken)) {
      if (imported.contains(id)) {
        continue;
      }

      try {
        final source = await _gateway.readPackage(id, accessToken: accessToken);
        cards += await importPackage(DeckTransferPackage.decode(source));
      } on DeckTransferFileMissing {
        continue;
      } on FormatException {
        hasInvalidPackages = true;
        continue;
      }

      imported.add(id);
      // Se o app encerrar antes de salvar, reimportar esses IDs é seguro.
      await _preferences.setStringList(storageKey, imported.toList());
    }

    return (cards: cards, hasInvalidPackages: hasInvalidPackages);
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
