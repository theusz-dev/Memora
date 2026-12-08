import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memora/core/ai/deepseek_key_store.dart';
import 'package:memora/core/constants/app_constants.dart';
import 'package:memora/core/database/app_database.dart';
import 'package:memora/features/decks/deck_repository.dart';
import 'package:memora/features/drive_sync/sync_repository.dart';
import 'package:memora/features/drive_sync/sync_snapshot.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_drive.dart';

void main() {
  // Dois bancos em memória simulam dois aparelhos.
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);
  tearDownAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = false);

  const phoneUser = 'phone000-installation';
  const webUser = 'web00000-installation';
  const account = 'google-account';
  const token = 'token';
  final t0 = DateTime(2026, 12).millisecondsSinceEpoch;

  late SharedPreferences preferences;
  late AppDatabase phone;
  late AppDatabase web;
  late FakeDrive drive;
  late SyncRepository phoneSync;
  late SyncRepository webSync;

  setUp(() async {
    // As preferências são globais no teste; o estado da sincronização é
    // separado por instalação, então os dois aparelhos podem dividi-las.
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    phone = AppDatabase(NativeDatabase.memory());
    web = AppDatabase(NativeDatabase.memory());
    drive = FakeDrive();
    phoneSync = SyncRepository(
      database: phone,
      gateway: drive,
      preferences: preferences,
      userId: phoneUser,
    );
    webSync = SyncRepository(
      database: web,
      gateway: drive,
      preferences: preferences,
      userId: webUser,
    );
  });

  tearDown(() async {
    await phone.close();
    await web.close();
  });

  Future<SyncResult> sync(SyncRepository repository) =>
      repository.sync(accessToken: token, accountId: account);

  Future<void> seedDeck(AppDatabase database, String userId) =>
      database.decksDao.upsertDeck(
        DecksTableCompanion.insert(
          id: 'deck',
          userId: userId,
          title: 'Biologia',
          description: const Value('Capítulo 1'),
          agentPrompt: const Value('Seja breve'),
          createdAt: t0,
          updatedAt: t0,
        ),
      );

  Future<void> seedCard(
    AppDatabase database,
    String id, {
    String front = 'DNA',
    int? updatedAt,
  }) => database.cardsDao.upsertCard(
    CardsTableCompanion.insert(
      id: id,
      deckId: 'deck',
      front: front,
      back: 'Ácido desoxirribonucleico',
      dueDate: t0,
      createdAt: t0,
      updatedAt: updatedAt ?? t0,
    ),
  );

  Future<void> review(AppDatabase database, String id, String cardId) =>
      database.reviewsDao.insertReview(
        ReviewsTableCompanion.insert(
          id: id,
          cardId: cardId,
          deckId: 'deck',
          rating: 2,
          easeBefore: 2.5,
          easeAfter: 2.5,
          intervalBefore: 1,
          intervalAfter: 3,
          reviewedAt: t0,
        ),
      );

  Future<void> chat(AppDatabase database, String id) =>
      database.chatMessagesDao.insertMessage(
        ChatMessagesTableCompanion.insert(
          id: id,
          deckId: 'deck',
          role: 'user',
          content: 'Explique o DNA',
          createdAt: t0,
        ),
      );

  test('copies everything from one device to the other', () async {
    await seedDeck(phone, phoneUser);
    await seedCard(phone, 'card');
    await phone.cardsDao.updateInsight(cardId: 'card', insight: 'Dupla hélice');
    await review(phone, 'review', 'card');
    await chat(phone, 'message');

    await sync(phoneSync);
    final result = await sync(webSync);

    expect(result.decks, 1);
    final deck = await web.decksDao.getDeckById('deck');
    expect(deck?.userId, webUser);
    expect(deck?.description, 'Capítulo 1');
    expect(deck?.agentPrompt, 'Seja breve');
    expect((await web.cardsDao.getCardById('card'))?.insight, 'Dupla hélice');
    expect(await web.reviewsDao.getExistingReviewIds(['review']), {'review'});
    expect(
      (await web.chatMessagesDao.getMessagesForDeck('deck')).single.content,
      'Explique o DNA',
    );
  });

  test('converges when both devices studied offline', () async {
    await seedDeck(phone, phoneUser);
    await seedCard(phone, 'a');
    await seedCard(phone, 'b');
    await sync(phoneSync);
    await sync(webSync);

    // Cada aparelho estuda um card diferente, sem rede.
    await seedCard(phone, 'a', front: 'DNA (celular)', updatedAt: t0 + 10);
    await review(phone, 'phone-review', 'a');
    await seedCard(web, 'b', front: 'RNA (web)', updatedAt: t0 + 20);
    await review(web, 'web-review', 'b');
    await chat(web, 'web-message');

    await sync(phoneSync);
    await sync(webSync);
    await sync(phoneSync);

    for (final database in [phone, web]) {
      expect(
        (await database.cardsDao.getCardById('a'))?.front,
        'DNA (celular)',
      );
      expect((await database.cardsDao.getCardById('b'))?.front, 'RNA (web)');
      expect(
        await database.reviewsDao.getExistingReviewIds([
          'phone-review',
          'web-review',
        ]),
        {'phone-review', 'web-review'},
      );
      expect(await database.chatMessagesDao.getMessagesForDeck('deck'), [
        isA<LocalChatMessage>().having((m) => m.id, 'id', 'web-message'),
      ]);
    }
  });

  test('the most recent edit of the same card wins on both', () async {
    await seedDeck(phone, phoneUser);
    await seedCard(phone, 'card');
    await sync(phoneSync);
    await sync(webSync);

    await seedCard(web, 'card', front: 'Antigo', updatedAt: t0 + 10);
    await seedCard(phone, 'card', front: 'Recente', updatedAt: t0 + 20);
    await sync(webSync);
    await sync(phoneSync);
    await sync(webSync);

    expect((await phone.cardsDao.getCardById('card'))?.front, 'Recente');
    expect((await web.cardsDao.getCardById('card'))?.front, 'Recente');
  });

  test('a deleted deck stays deleted everywhere, chat included', () async {
    await seedDeck(phone, phoneUser);
    await seedCard(phone, 'card');
    await chat(phone, 'message');
    await sync(phoneSync);
    await sync(webSync);

    await DeckRepository(database: phone, userId: phoneUser).deleteDeck('deck');
    await sync(phoneSync);
    await sync(webSync);
    // O web reenvia o que tinha; o celular não pode ressuscitar o deck.
    await sync(phoneSync);

    for (final database in [phone, web]) {
      expect(await database.decksDao.getDeckById('deck'), isNull);
      expect(await database.cardsDao.getCardById('card'), isNull);
      expect(
        await database.chatMessagesDao.getMessagesForDeck('deck'),
        isEmpty,
      );
    }
  });

  test('uploads and downloads only what changed', () async {
    await seedDeck(phone, phoneUser);
    await seedCard(phone, 'card');
    await sync(phoneSync);
    await sync(webSync);
    await sync(phoneSync);
    await sync(webSync);

    drive.writes = 0;
    drive.reads = 0;
    await sync(phoneSync);
    await sync(webSync);
    expect(drive.writes, 0);
    expect(drive.reads, 0);

    await review(phone, 'review', 'card');
    await sync(phoneSync);
    expect(drive.writes, 1, reason: 'only the studied deck is uploaded');
    await sync(webSync);
    expect(drive.reads, 1, reason: 'only the changed file is downloaded');
  });

  test('names each file after the installation and the deck', () async {
    await seedDeck(phone, phoneUser);
    await sync(phoneSync);

    expect(drive.files.values.map((file) => file.name), {
      'memora-sync-v1_phone000_settings.json',
      'memora-sync-v1_phone000_deck.json',
    });
  });

  test('recreates a snapshot that was deleted in Drive', () async {
    await seedDeck(phone, phoneUser);
    await seedCard(phone, 'card');
    await sync(phoneSync);
    drive.files.removeWhere((_, file) => file.name.endsWith('_deck.json'));

    await review(phone, 'review', 'card');
    await sync(phoneSync);
    await sync(webSync);

    expect(await web.reviewsDao.getExistingReviewIds(['review']), {'review'});
  });

  test('skips a corrupt file without failing the sync', () async {
    await seedDeck(phone, phoneUser);
    await sync(phoneSync);
    drive.files['corrupt'] = (name: 'x', content: [1, 2, 3]);

    expect((await sync(webSync)).decks, 1);
    expect(await web.decksDao.getDeckById('deck'), isNotNull);
  });

  group('settings', () {
    void remoteSettings({
      required SyncedSetting apiKey,
      required SyncedSetting theme,
    }) {
      drive.files['other-device'] = (
        name: 'memora-sync-v1_other000_settings.json',
        content: GZipEncoder().encodeBytes(
          utf8.encode(
            jsonEncode(settingsSnapshot(apiKey: apiKey, themeMode: theme)),
          ),
        ),
      );
    }

    test('a newer key and theme from another device are applied', () async {
      await preferences.setString(DeepSeekKeyNotifier.storageKey, 'sk-old');
      await preferences.setInt(DeepSeekKeyNotifier.updatedAtKey, t0);
      remoteSettings(
        apiKey: (value: 'sk-new', updatedAt: t0 + 1),
        theme: (value: 'light', updatedAt: t0 + 1),
      );

      expect((await sync(phoneSync)).settingsChanged, isTrue);
      expect(preferences.getString(DeepSeekKeyNotifier.storageKey), 'sk-new');
      expect(preferences.getString(AppConstants.kThemeModeKey), 'light');
    });

    test('an older remote key does not overwrite a newer one', () async {
      await preferences.setString(DeepSeekKeyNotifier.storageKey, 'sk-local');
      await preferences.setInt(DeepSeekKeyNotifier.updatedAtKey, t0 + 5);
      remoteSettings(
        apiKey: (value: 'sk-remote', updatedAt: t0),
        theme: (value: null, updatedAt: 0),
      );

      expect((await sync(phoneSync)).settingsChanged, isFalse);
      expect(preferences.getString(DeepSeekKeyNotifier.storageKey), 'sk-local');
    });

    test('a key set before sync existed beats a device without one', () async {
      remoteSettings(
        apiKey: (value: 'sk-legacy', updatedAt: 1),
        theme: (value: null, updatedAt: 0),
      );

      await sync(phoneSync);

      expect(
        preferences.getString(DeepSeekKeyNotifier.storageKey),
        'sk-legacy',
      );
    });

    test('a removed key is removed on the other device', () async {
      await preferences.setString(DeepSeekKeyNotifier.storageKey, 'sk-old');
      remoteSettings(
        apiKey: (value: null, updatedAt: t0),
        theme: (value: null, updatedAt: 0),
      );

      await sync(phoneSync);

      expect(preferences.getString(DeepSeekKeyNotifier.storageKey), isNull);
    });

    test('this device uploads its key with the time it changed', () async {
      await preferences.setString(DeepSeekKeyNotifier.storageKey, 'sk-phone');
      await preferences.setInt(DeepSeekKeyNotifier.updatedAtKey, t0);

      await sync(phoneSync);

      final file = drive.files.values.singleWhere(
        (file) => file.name.endsWith('_settings.json'),
      );
      final json = decodeSnapshot(file.content) as Map<String, dynamic>;
      expect(json['deepseekApiKey'], {'value': 'sk-phone', 'updatedAt': t0});
    });
  });
}
