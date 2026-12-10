import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memora/core/constants/app_constants.dart';
import 'package:memora/core/database/app_database.dart';
import 'package:memora/core/identity/device_user_id.dart';
import 'package:memora/core/storage/preferences_provider.dart';
import 'package:memora/core/theme/app_theme.dart';
import 'package:memora/core/utils/responsive.dart';
import 'package:memora/features/cards/card_model.dart';
import 'package:memora/features/cards/card_repository.dart';
import 'package:memora/features/cards/card_text.dart';
import 'package:memora/features/decks/deck_card_counts_provider.dart';
import 'package:memora/features/decks/deck_model.dart';
import 'package:memora/features/decks/deck_repository.dart';
import 'package:memora/features/decks/deck_screen.dart';
import 'package:memora/features/decks/widgets/deck_web_body.dart';
import 'package:memora/features/study/study_screen.dart';
import 'package:memora/features/study/study_text.dart';
import 'package:memora/features/study/widgets/study_summary.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  tearDown(() {
    Responsive.debugForceWeb = null;
  });

  final sampleDeck = DeckModel(
    id: 'deck-1',
    userId: 'device-user-1',
    title: 'Biologia Celular',
    description: 'Mitose, meiose e organelas',
    agentTemplate: 'tutor',
    agentName: 'Tutor',
    agentLevel: 'intermediario',
    agentLanguage: 'pt-BR',
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 2),
  );

  final sampleCard = CardModel(
    id: 'card-1',
    deckId: 'deck-1',
    front: 'Qual organela produz ATP?',
    back: 'Mitocôndria',
    easeFactor: 2.5,
    intervalDays: 1,
    repetitions: 0,
    dueDate: DateTime(2026, 1, 1),
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  );

  testWidgets('DeckScreen mantém layout mobile com FAB quando não é Web', (
    tester,
  ) async {
    Responsive.debugForceWeb = false;
    tester.view.physicalSize = const Size(430, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final prefs = await _preferences();
    await tester.pumpWidget(
      _wrap(
        prefs: prefs,
        deck: sampleDeck,
        cards: [sampleCard],
        child: const DeckScreen(deckId: 'deck-1'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(DeckWebBody), findsNothing);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  testWidgets(
    'DeckScreen no Web desktop exibe DeckWebBody em 2 colunas sem FAB',
    (tester) async {
      Responsive.debugForceWeb = true;
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final prefs = await _preferences();
      await tester.pumpWidget(
        _wrap(
          prefs: prefs,
          deck: sampleDeck,
          cards: [sampleCard],
          child: const DeckScreen(deckId: 'deck-1'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DeckWebBody), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.text(CardText.newCard), findsOneWidget);
      expect(find.text(CardText.importJson), findsOneWidget);
      expect(find.text(sampleCard.front), findsOneWidget);
    },
  );

  testWidgets(
    'StudyScreen no Web desktop aceita atalhos de teclado (Espaço e 3)',
    (tester) async {
      Responsive.debugForceWeb = true;
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.decksDao.upsertDeck(
        DecksTableCompanion.insert(
          id: sampleDeck.id,
          userId: sampleDeck.userId,
          title: sampleDeck.title,
          createdAt: sampleDeck.createdAt.millisecondsSinceEpoch,
          updatedAt: sampleDeck.updatedAt.millisecondsSinceEpoch,
        ),
      );
      await db.cardsDao.upsertCard(
        CardsTableCompanion.insert(
          id: sampleCard.id,
          deckId: sampleCard.deckId,
          front: sampleCard.front,
          back: sampleCard.back,
          dueDate: sampleCard.dueDate.millisecondsSinceEpoch,
          createdAt: sampleCard.createdAt.millisecondsSinceEpoch,
          updatedAt: sampleCard.updatedAt.millisecondsSinceEpoch,
        ),
      );

      final prefs = await _preferences();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.dark,
            home: const StudyScreen(deckId: 'deck-1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(StudyText.webShortcutsHint), findsOneWidget);
      expect(find.text(sampleCard.front), findsOneWidget);

      // Espaço vira o card e exibe badges de atalho 1..4 e preview de intervalos
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();

      expect(find.text(sampleCard.back), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('1d'), findsNWidgets(2));
      expect(find.text('3d'), findsOneWidget);
      expect(find.text('16d'), findsOneWidget);

      // Tecla 3 avalia como "Bom" e conclui a sessão de 1 card
      await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
      await tester.pumpAndSettle();

      expect(find.byType(StudySummary), findsOneWidget);

      // Desmonta os streams do Drift antes do teardown para zerar timers.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
      await db.close();
    },
  );

  testWidgets(
    'StudyScreen reforça "Não sei" na sessão sem gravar revisão duplicada no FSRS',
    (tester) async {
      Responsive.debugForceWeb = true;
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.decksDao.upsertDeck(
        DecksTableCompanion.insert(
          id: sampleDeck.id,
          userId: sampleDeck.userId,
          title: sampleDeck.title,
          createdAt: sampleDeck.createdAt.millisecondsSinceEpoch,
          updatedAt: sampleDeck.updatedAt.millisecondsSinceEpoch,
        ),
      );
      for (var i = 0; i < 6; i++) {
        await db.cardsDao.upsertCard(
          CardsTableCompanion.insert(
            id: 'card-$i',
            deckId: sampleDeck.id,
            front: 'Pergunta $i',
            back: 'Resposta $i',
            dueDate: sampleCard.dueDate.millisecondsSinceEpoch,
            createdAt: sampleCard.createdAt.millisecondsSinceEpoch + i,
            updatedAt: sampleCard.updatedAt.millisecondsSinceEpoch + i,
          ),
        );
      }

      final prefs = await _preferences();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            appDatabaseProvider.overrideWithValue(db),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.dark,
            home: const StudyScreen(deckId: 'deck-1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1º card: vira e marca "Não sei" (tecla 1) -> entra para reforço na fila
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
      await tester.pumpAndSettle();

      // Responde todos os cards restantes (incluindo o retry) com "Bom" (tecla 3)
      var sawRetryBanner = false;
      var steps = 0;
      while (find.byType(StudySummary).evaluate().isEmpty && steps < 12) {
        if (find.text(StudyText.retryBanner).evaluate().isNotEmpty) {
          sawRetryBanner = true;
        }
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
        if (find.text(StudyText.retryBanner).evaluate().isNotEmpty) {
          // No retry não exibe preview de intervalos porque não altera FSRS.
          expect(find.text('16d'), findsNothing);
        }
        await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
        await tester.pumpAndSettle();
        steps += 1;
      }

      expect(sawRetryBanner, isTrue);
      expect(find.byType(StudySummary), findsOneWidget);
      // 6 cards únicos -> exatamente 6 revisões gravadas (retry não duplica!)
      final reviews = await db.reviewsDao.getReviewsForDecks([sampleDeck.id]);
      expect(reviews, hasLength(6));
      expect(reviews.where((r) => r.rating == 0), hasLength(1));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
      await db.close();
    },
  );

  testWidgets('StudyScreen no mobile não exibe dicas de atalho Web', (
    tester,
  ) async {
    Responsive.debugForceWeb = false;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final prefs = await _preferences();
    await tester.pumpWidget(
      _wrap(
        prefs: prefs,
        deck: sampleDeck,
        cards: [sampleCard],
        child: const StudyScreen(deckId: 'deck-1'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(StudyText.webShortcutsHint), findsNothing);
    expect(find.text(StudyText.tapToReveal.toUpperCase()), findsOneWidget);
  });
}

Widget _wrap({
  required SharedPreferences prefs,
  required DeckModel deck,
  required List<CardModel> cards,
  required Widget child,
}) {
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      deckStreamProvider.overrideWith(
        (ref, id) => Stream<DeckModel?>.value(deck),
      ),
      cardsPageProvider.overrideWith(
        (ref, query) => Stream<List<CardModel>>.value(cards),
      ),
      cardsStreamProvider.overrideWith(
        (ref, id) => Stream<List<CardModel>>.value(cards),
      ),
      dueCardsStreamProvider.overrideWith(
        (ref, query) => Stream<List<CardModel>>.value(cards),
      ),
      deckCardCountsStreamProvider.overrideWith(
        (ref, id) => Stream<DeckCardCounts>.value((
          total: cards.length,
          due: 1,
          learned: 0,
        )),
      ),
      appDatabaseProvider.overrideWith((ref) {
        final database = AppDatabase(NativeDatabase.memory());
        ref.onDispose(database.close);
        return database;
      }),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,
      home: child,
    ),
  );
}

Future<SharedPreferences> _preferences() async {
  SharedPreferences.setMockInitialValues({
    AppConstants.kOnboardingKey: true,
    DeviceUserId.storageKey: 'device-user-1',
  });
  return SharedPreferences.getInstance();
}
