import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memora/core/database/app_database.dart';
import 'package:memora/features/drive_sync/deck_transfer_package.dart';
import 'package:memora/features/drive_sync/legacy_drive_migration.dart';
import 'package:memora/features/drive_sync/sync_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_drive.dart';

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);
  tearDownAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = false);

  const phoneUser = 'phone000-installation';
  const webUser = 'web00000-installation';
  const account = 'google-account';
  const token = 'token';
  final t0 = DateTime(2026, 11).millisecondsSinceEpoch;

  late SharedPreferences preferences;
  late AppDatabase phone;
  late AppDatabase web;
  late FakeDrive drive;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    phone = AppDatabase(NativeDatabase.memory());
    web = AppDatabase(NativeDatabase.memory());
    drive = FakeDrive();
  });

  tearDown(() async {
    await phone.close();
    await web.close();
  });

  LegacyDriveMigration migration(AppDatabase database, String userId) =>
      LegacyDriveMigration(
        database: database,
        gateway: drive,
        preferences: preferences,
        userId: userId,
        isWeb: identical(database, web),
      );

  /// O que o controller faz: migra uma vez e sincroniza.
  Future<void> sync(AppDatabase database, String userId) async {
    await migration(
      database,
      userId,
    ).run(accessToken: token, accountId: account);
    await SyncRepository(
      database: database,
      gateway: drive,
      preferences: preferences,
      userId: userId,
    ).sync(accessToken: token, accountId: account);
  }

  Future<void> seedDeck(
    AppDatabase database,
    String userId,
    String id, {
    String? description,
    String? agentPrompt,
    required int at,
  }) => database.decksDao.upsertDeck(
    DecksTableCompanion.insert(
      id: id,
      userId: userId,
      title: 'Deck $id',
      description: Value(description),
      agentPrompt: Value(agentPrompt),
      createdAt: at,
      updatedAt: at,
    ),
  );

  Future<void> seedCard(
    AppDatabase database,
    String id,
    String deckId, {
    String? insight,
    required int at,
  }) => database.cardsDao.upsertCard(
    CardsTableCompanion.insert(
      id: id,
      deckId: deckId,
      front: 'Frente $id',
      back: 'Verso $id',
      insight: Value(insight),
      dueDate: at,
      createdAt: at,
      updatedAt: at,
    ),
  );

  void publishPackage(String id, String deckId, List<String> cardIds) {
    drive.packages[id] = DeckTransferPackage(
      deckId: deckId,
      title: 'Deck $deckId',
      description: null,
      cards: [
        for (final card in cardIds)
          TransferCard(id: card, front: 'Frente $card', back: 'Verso $card'),
      ],
    ).encode();
  }

  test('web insights survive the copies the phone received', () async {
    // Na Web: deck com cards e um insight gerado antes do envio.
    await seedDeck(web, webUser, 'web-deck', agentPrompt: 'Tutor', at: t0);
    await seedCard(web, 'a', 'web-deck', at: t0);
    await seedCard(web, 'b', 'web-deck', at: t0);
    await web.cardsDao.updateInsight(cardId: 'b', insight: 'Dica');
    publishPackage('package', 'web-deck', ['a', 'b']);

    // No celular, recebido pelo fluxo antigo e com um card estudado.
    await migration(
      phone,
      phoneUser,
    ).importPackage(DeckTransferPackage.decode(drive.packages['package']!));
    await phone.cardsDao.updateProgress(
      cardId: 'a',
      easeFactor: 2.5,
      intervalDays: 3,
      repetitions: 1,
      dueDate: DateTime(2027),
    );

    await sync(phone, phoneUser);
    await sync(web, webUser);
    await sync(phone, phoneUser);

    for (final database in [phone, web]) {
      expect((await database.cardsDao.getCardById('b'))?.insight, 'Dica');
      expect((await database.cardsDao.getCardById('a'))?.intervalDays, 3);
    }
  });

  test('imports packages the phone had not received yet', () async {
    publishPackage('package', 'web-deck', ['a']);

    await sync(phone, phoneUser);

    expect(await phone.cardsDao.getCardById('a'), isNotNull);
  });

  test('web catalog stubs do not overwrite the phone deck', () async {
    await seedDeck(
      phone,
      phoneUser,
      'phone-deck',
      description: 'Capítulo 1',
      agentPrompt: 'Seja breve',
      at: t0,
    );
    drive.catalogs['catalog'] = jsonEncode({
      'version': 1,
      'decks': [
        {'id': 'phone-deck', 'title': 'Deck phone-deck'},
      ],
    });
    // O que o botão de catálogo da Web criava: só o título, com data nova.
    await seedDeck(web, webUser, 'phone-deck', at: t0 + 1000);

    await sync(web, webUser);
    await sync(phone, phoneUser);
    await sync(web, webUser);

    for (final database in [phone, web]) {
      final deck = await database.decksDao.getDeckById('phone-deck');
      expect(deck?.description, 'Capítulo 1');
      expect(deck?.agentPrompt, 'Seja breve');
    }
  });

  test('a stub edited on the web is kept as an edit', () async {
    drive.catalogs['catalog'] = jsonEncode({
      'version': 1,
      'decks': [
        {'id': 'deck', 'title': 'Deck deck'},
      ],
    });
    await seedDeck(web, webUser, 'deck', at: t0);
    await web.decksDao.upsertDeck(
      DecksTableCompanion.insert(
        id: 'deck',
        userId: webUser,
        title: 'Renomeado na Web',
        createdAt: t0,
        updatedAt: t0 + 1,
      ),
    );

    await migration(web, webUser).run(accessToken: token, accountId: account);

    expect((await web.decksDao.getDeckById('deck'))?.updatedAt, t0 + 1);
  });

  test('runs once per installation and account', () async {
    await migration(
      phone,
      phoneUser,
    ).run(accessToken: token, accountId: account);
    publishPackage('late', 'web-deck', ['a']);

    await migration(
      phone,
      phoneUser,
    ).run(accessToken: token, accountId: account);

    expect(await phone.cardsDao.getCardById('a'), isNull);
  });

  test('an invalid package does not block valid ones', () async {
    drive.packages['bad'] = '{bad json';
    publishPackage('good', 'web-deck', ['a']);

    await migration(
      phone,
      phoneUser,
    ).run(accessToken: token, accountId: account);

    expect(await phone.cardsDao.getCardById('a'), isNotNull);
  });

  test('a deleted card or deck is not recreated by a package', () async {
    final legacy = migration(phone, phoneUser);
    publishPackage('package', 'deck', ['card']);
    final package = DeckTransferPackage.decode(drive.packages['package']!);

    expect(await legacy.importPackage(package), 1);
    await phone.cardsDao.markCardDeleted('card', 1);
    expect(await legacy.importPackage(package), 0);

    await phone.decksDao.markDeckDeleted('deck', 1);
    publishPackage('more', 'deck', ['new']);
    expect(
      await legacy.importPackage(
        DeckTransferPackage.decode(drive.packages['more']!),
      ),
      0,
    );
    expect(await phone.cardsDao.getCardById('new'), isNull);
  });
}
