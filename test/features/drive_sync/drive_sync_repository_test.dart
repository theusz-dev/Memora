import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memora/core/backend/contracts/deck_transfer_gateway.dart';
import 'package:memora/core/database/app_database.dart';
import 'package:memora/features/cards/card_repository.dart';
import 'package:memora/features/decks/deck_repository.dart';
import 'package:memora/features/drive_sync/deck_transfer_package.dart';
import 'package:memora/features/drive_sync/drive_sync_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const webUser = 'web-installation';
  const mobileUser = 'mobile-installation';
  const account = 'google-account';
  const token = 'test-token';

  late AppDatabase web;
  late AppDatabase mobile;
  late _DriveGateway gateway;
  late DriveSyncRepository publisher;
  late DriveSyncRepository receiver;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    web = AppDatabase(NativeDatabase.memory());
    mobile = AppDatabase(NativeDatabase.memory());
    gateway = _DriveGateway();
    publisher = DriveSyncRepository(
      database: web,
      gateway: gateway,
      preferences: preferences,
      userId: webUser,
    );
    receiver = DriveSyncRepository(
      database: mobile,
      gateway: gateway,
      preferences: preferences,
      userId: mobileUser,
    );
  });

  tearDown(() async {
    await web.close();
    await mobile.close();
  });

  test(
    'imports published cards once and preserves mobile study state',
    () async {
      final deckId = await DeckRepository(
        database: web,
        userId: webUser,
      ).createDeck(title: 'Biologia', description: 'Capítulo 1');
      final cards = CardRepository(database: web);
      await cards.createCard(
        deckId: deckId,
        front: 'DNA',
        back: 'Material genético',
      );
      await publisher.publish(deckId, token);

      final firstPayload = DeckTransferPackage.decode(gateway.packages.single);
      final cardId = firstPayload.cards.single.id;
      expect(firstPayload.deckId, deckId);
      expect(
        (await receiver.pull(accessToken: token, accountId: account)).cards,
        1,
      );
      expect((await mobile.decksDao.getDeckById(deckId))?.userId, mobileUser);

      final dueDate = DateTime(2027, 1, 10);
      await mobile.cardsDao.updateProgress(
        cardId: cardId,
        easeFactor: 2.5,
        intervalDays: 30,
        repetitions: 3,
        dueDate: dueDate,
      );
      await cards.createCard(
        deckId: deckId,
        front: 'RNA',
        back: 'Ácido ribonucleico',
      );
      await publisher.publish(deckId, token);

      expect(
        (await receiver.pull(accessToken: token, accountId: account)).cards,
        1,
      );
      expect(
        (await mobile.cardsDao.getCardById(cardId))?.dueDate,
        dueDate.millisecondsSinceEpoch,
      );
      expect((await mobile.cardsDao.getCardById(cardId))?.repetitions, 3);
      expect(await mobile.cardsDao.countCardsForDeck(deckId), 2);
      expect(gateway.reads, [0, 1]);

      expect(
        (await receiver.pull(accessToken: token, accountId: account)).cards,
        0,
      );
      expect(gateway.reads, [0, 1]);
    },
  );

  test('keeps deleted cards and decks deleted when sent again', () async {
    const package = DeckTransferPackage(
      deckId: 'deck',
      title: 'Biologia',
      description: null,
      cards: [
        TransferCard(id: 'card', front: 'DNA', back: 'Material genético'),
      ],
    );

    expect(await receiver.importPackage(package), 1);
    await mobile.cardsDao.markCardDeleted('card', 1);
    expect(await receiver.importPackage(package), 0);
    expect(await mobile.cardsDao.getCardById('card'), isNull);

    await mobile.decksDao.markDeckDeleted('deck', 1);
    const addition = DeckTransferPackage(
      deckId: 'deck',
      title: 'Biologia',
      description: null,
      cards: [
        TransferCard(id: 'new', front: 'RNA', back: 'Ácido ribonucleico'),
      ],
    );
    expect(await receiver.importPackage(addition), 0);
    expect(await mobile.decksDao.getDeckById('deck'), isNull);
    expect(await mobile.cardsDao.getCardById('new'), isNull);
  });

  test(
    'uses the phone deck ID to add web cards without copying mobile cards',
    () async {
      final deckId = await DeckRepository(
        database: mobile,
        userId: mobileUser,
      ).createDeck(title: 'Deck do celular', description: 'Descrição local');
      await CardRepository(
        database: mobile,
      ).createCard(deckId: deckId, front: 'Frente local', back: 'Verso local');

      await receiver.publishCatalog(accessToken: token, accountId: account);
      expect(jsonDecode(gateway.catalogs.values.single), {
        'version': 1,
        'decks': [
          {'id': deckId, 'title': 'Deck do celular'},
        ],
      });
      final deck = (await publisher.loadCatalog(token)).single;
      expect(deck.id, deckId);

      final secondDeck = await DeckRepository(
        database: mobile,
        userId: mobileUser,
      ).createDeck(title: 'Outro deck');
      await receiver.publishCatalog(accessToken: token, accountId: account);
      await publisher.syncCatalog(token);
      expect((await web.decksDao.getDeckById(secondDeck))?.title, 'Outro deck');
      await web.decksDao.markDeckDeleted(secondDeck, 1);
      expect((await web.decksDao.getDeckById(deckId))?.userId, webUser);
      expect(await web.cardsDao.countCardsForDeck(deckId), 0);
      await CardRepository(
        database: web,
      ).createCard(deckId: deckId, front: 'Card novo', back: 'Criado na Web');
      await publisher.syncCatalog(token);
      expect(await web.decksDao.getDeckById(secondDeck), isNull);
      expect(await web.decksDao.countDecks(userId: webUser), 1);
      await publisher.publish(deckId, token);
      expect(
        (await receiver.pull(accessToken: token, accountId: account)).cards,
        1,
      );
      expect(await mobile.cardsDao.countCardsForDeck(deckId), 2);
      expect(await mobile.decksDao.countDecks(userId: mobileUser), 2);
      expect(
        (await mobile.decksDao.getDeckById(deckId))?.description,
        'Descrição local',
      );
    },
  );

  test(
    'retries a catalog upload with its reserved ID and replaces the list',
    () async {
      final deckId = await DeckRepository(
        database: mobile,
        userId: mobileUser,
      ).createDeck(title: 'Deck do celular');
      gateway.loseNextCatalogResponse = true;
      await expectLater(
        receiver.publishCatalog(accessToken: token, accountId: account),
        throwsStateError,
      );
      final catalogId = gateway.catalogs.keys.single;
      await receiver.publishCatalog(accessToken: token, accountId: account);
      expect(gateway.catalogs.keys.single, catalogId);
      expect(gateway.reservations, 1);

      await receiver.publishCatalog(accessToken: token, accountId: account);
      expect(gateway.catalogWrites, 2);

      await mobile.decksDao.markDeckDeleted(deckId, 1);
      await receiver.publishCatalog(accessToken: token, accountId: account);
      expect(gateway.catalogs.keys.single, catalogId);
      expect(await publisher.loadCatalog(token), isEmpty);

      gateway.catalogs.clear();
      await receiver.publishCatalog(
        accessToken: token,
        accountId: account,
        force: true,
      );
      expect(gateway.catalogs.keys.single, isNot(catalogId));
      expect(gateway.reservations, 2);
    },
  );

  test('an invalid package does not block later valid packages', () async {
    gateway.packages.add('{bad json');
    const valid = DeckTransferPackage(
      deckId: 'deck',
      title: 'Biologia',
      description: null,
      cards: [
        TransferCard(id: 'card', front: 'DNA', back: 'Material genético'),
      ],
    );
    gateway.packages.add(valid.encode());

    expect(await receiver.pull(accessToken: token, accountId: account), (
      cards: 1,
      hasInvalidPackages: true,
    ));
    expect(await mobile.cardsDao.getCardById('card'), isNotNull);
  });
}

class _DriveGateway implements DeckTransferGateway {
  final packages = <String>[];
  final reads = <int>[];
  final catalogs = <String, String>{};
  var reservations = 0;
  var catalogWrites = 0;
  var loseNextCatalogResponse = false;

  @override
  Future<String> reserveCatalogId({required String accessToken}) async {
    reservations += 1;
    return 'catalog-$reservations';
  }

  @override
  Future<bool> saveCatalog(
    String id,
    String payload, {
    required String accessToken,
    required bool create,
  }) async {
    if (!create && !catalogs.containsKey(id)) {
      return false;
    }
    catalogWrites += 1;
    catalogs[id] = payload;
    if (loseNextCatalogResponse) {
      loseNextCatalogResponse = false;
      throw StateError('Connection lost after write');
    }
    return true;
  }

  @override
  Stream<String> listCatalogIds({required String accessToken}) async* {
    yield* Stream.fromIterable(catalogs.keys);
  }

  @override
  Future<void> publish(String payload, {required String accessToken}) async {
    packages.add(payload);
  }

  @override
  Stream<String> listPackageIds({required String accessToken}) async* {
    for (var index = 0; index < packages.length; index++) {
      yield index.toString();
    }
  }

  @override
  Future<String> readPackage(String id, {required String accessToken}) async {
    if (catalogs[id] case final catalog?) {
      return catalog;
    }
    final index = int.parse(id);
    reads.add(index);
    return packages[index];
  }
}
