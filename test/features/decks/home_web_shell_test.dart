import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memora/app.dart';
import 'package:memora/core/backend/gateway_providers.dart';
import 'package:memora/core/constants/app_constants.dart';
import 'package:memora/core/database/app_database.dart';
import 'package:memora/core/identity/device_user_id.dart';
import 'package:memora/core/storage/preferences_provider.dart';
import 'package:memora/core/utils/responsive.dart';
import 'package:memora/features/decks/deck_card_counts_provider.dart';
import 'package:memora/features/decks/deck_model.dart';
import 'package:memora/features/decks/deck_repository.dart';
import 'package:memora/features/decks/deck_text.dart';
import 'package:memora/features/decks/widgets/deck_form_modal.dart';
import 'package:memora/features/decks/widgets/home/home_bottom_nav.dart';
import 'package:memora/features/decks/widgets/home/home_web_sidebar.dart';
import 'package:memora/features/profile/profile_text.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_ai_gateway.dart';

void main() {
  tearDown(() {
    Responsive.debugForceWeb = null;
  });

  testWidgets('mobile mantém HomeBottomNav e nunca exibe HomeWebSidebar', (
    tester,
  ) async {
    Responsive.debugForceWeb = false;
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final preferences = await _preferences();
    await tester.pumpWidget(_app(preferences: preferences));
    await tester.pumpAndSettle();

    expect(find.byType(HomeBottomNav), findsOneWidget);
    expect(find.byType(HomeWebSidebar), findsNothing);
  });

  testWidgets('web estreito (< 840px) mantém layout mobile intocado', (
    tester,
  ) async {
    Responsive.debugForceWeb = true;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final preferences = await _preferences();
    await tester.pumpWidget(_app(preferences: preferences));
    await tester.pumpAndSettle();

    expect(find.byType(HomeBottomNav), findsOneWidget);
    expect(find.byType(HomeWebSidebar), findsNothing);
  });

  testWidgets(
    'web desktop (>= 840px) exibe HomeWebSidebar, alterna abas e abre modal como Dialog',
    (tester) async {
      Responsive.debugForceWeb = true;
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final preferences = await _preferences();
      await tester.pumpWidget(_app(preferences: preferences));
      await tester.pumpAndSettle();

      expect(find.byType(HomeWebSidebar), findsOneWidget);
      expect(find.byType(HomeBottomNav), findsNothing);

      await tester.tap(
        find.descendant(
          of: find.byType(HomeWebSidebar),
          matching: find.text(DeckText.decks),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(FloatingActionButton), findsNothing);

      await tester.tap(
        find.descendant(
          of: find.byType(HomeWebSidebar),
          matching: find.text(DeckText.newDeck),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsOneWidget);
      expect(find.byType(DeckFormModal), findsOneWidget);
    },
  );

  testWidgets(
    'web desktop renderiza Dashboard Bento, Biblioteca em grid e Perfil 2 colunas sem overflow',
    (tester) async {
      Responsive.debugForceWeb = true;
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final decks = [
        DeckModel(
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
        ),
        DeckModel(
          id: 'deck-2',
          userId: 'device-user-1',
          title: 'Flutter Avançado',
          description: 'RenderObjects e responsividade',
          agentTemplate: 'tutor',
          agentName: 'Tutor',
          agentLevel: 'intermediario',
          agentLanguage: 'pt-BR',
          createdAt: DateTime(2026, 1, 3),
          updatedAt: DateTime(2026, 1, 4),
        ),
      ];

      final preferences = await _preferences();
      await tester.pumpWidget(_app(preferences: preferences, decks: decks));
      await tester.pumpAndSettle();

      // Dashboard Web: Focus horizontal + botão Abrir deck
      expect(find.text(DeckText.webFocusLabel.toUpperCase()), findsOneWidget);
      expect(find.text(DeckText.openDeck), findsOneWidget);

      // Biblioteca Web: cabeçalho com contagem + grid
      await tester.tap(
        find.descendant(
          of: find.byType(HomeWebSidebar),
          matching: find.text(DeckText.decks),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(DeckText.decksCount(2)), findsOneWidget);
      expect(find.byType(SliverGrid), findsOneWidget);

      // Perfil Web: seção lateral de preferências
      await tester.tap(
        find.descendant(
          of: find.byType(HomeWebSidebar),
          matching: find.text(DeckText.profile),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(DeckText.webSettingsSection), findsOneWidget);
      expect(find.text(ProfileText.appearance), findsOneWidget);
    },
  );

  testWidgets('web desktop no limite 840px renderiza Biblioteca sem overflow', (
    tester,
  ) async {
    Responsive.debugForceWeb = true;
    tester.view.physicalSize = const Size(840, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final preferences = await _preferences();
    await tester.pumpWidget(_app(preferences: preferences));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(HomeWebSidebar),
        matching: find.text(DeckText.decks),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(HomeWebSidebar), findsOneWidget);
    expect(find.text(DeckText.decksCount(0)), findsOneWidget);
  });
}

Widget _app({
  required SharedPreferences preferences,
  List<DeckModel> decks = const [],
}) {
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(preferences),
      aiGatewayProvider.overrideWithValue(FakeAiGateway()),
      pdfTextGatewayProvider.overrideWithValue(FakePdfTextGateway()),
      decksStreamProvider.overrideWith(
        (ref) => Stream<List<DeckModel>>.value(decks),
      ),
      decksPageProvider.overrideWith(
        (ref, limit) => Stream<List<DeckModel>>.value(decks),
      ),
      deckCardCountsStreamProvider.overrideWith(
        (ref, deckId) =>
            Stream<DeckCardCounts>.value((total: 20, due: 5, learned: 0)),
      ),
      appDatabaseProvider.overrideWith((ref) {
        final database = AppDatabase(NativeDatabase.memory());
        ref.onDispose(database.close);
        return database;
      }),
    ],
    child: const MemoraApp(),
  );
}

Future<SharedPreferences> _preferences() async {
  SharedPreferences.setMockInitialValues({
    AppConstants.kOnboardingKey: true,
    DeviceUserId.storageKey: 'device-user-1',
  });
  return SharedPreferences.getInstance();
}
