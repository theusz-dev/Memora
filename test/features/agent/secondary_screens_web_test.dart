import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memora/core/constants/app_constants.dart';
import 'package:memora/core/identity/device_user_id.dart';
import 'package:memora/core/storage/preferences_provider.dart';
import 'package:memora/core/theme/app_theme.dart';
import 'package:memora/core/utils/responsive.dart';
import 'package:memora/core/widgets/glass_panel.dart';
import 'package:memora/features/agent/data/agent_text.dart';
import 'package:memora/features/agent/presentation/widgets/chat_input_bar.dart';
import 'package:memora/features/backup/backup_screen.dart';
import 'package:memora/features/backup/backup_text.dart';
import 'package:memora/features/onboarding/onboarding_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  tearDown(() {
    Responsive.debugForceWeb = null;
  });

  testWidgets('ChatInputBar no Web desktop envia ao pressionar Enter', (
    tester,
  ) async {
    Responsive.debugForceWeb = true;
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final controller = TextEditingController(text: 'Explique mitose');
    addTearDown(controller.dispose);
    var sent = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: ChatInputBar(
            isDark: true,
            controller: controller,
            enabled: true,
            isSending: false,
            onSend: () => sent = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(AgentText.webSendHint), findsOneWidget);

    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(sent, isTrue);
  });

  testWidgets('ChatInputBar no mobile não exibe dica de Enter Web', (
    tester,
  ) async {
    Responsive.debugForceWeb = false;
    tester.view.physicalSize = const Size(500, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: ChatInputBar(
            isDark: true,
            controller: controller,
            enabled: true,
            isSending: false,
            onSend: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(AgentText.webSendHint), findsNothing);
  });

  testWidgets('BackupScreen exibe Exportar e Importar lado a lado no Web', (
    tester,
  ) async {
    Responsive.debugForceWeb = true;
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({
      AppConstants.kOnboardingKey: true,
      DeviceUserId.storageKey: 'device-user-1',
    });
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const BackupScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final exportPos = tester.getTopLeft(find.text(BackupText.exportTitle));
    final importPos = tester.getTopLeft(find.text(BackupText.importTitle));

    expect(exportPos.dy, closeTo(importPos.dy, 4));
    expect(importPos.dx, greaterThan(exportPos.dx));
  });

  testWidgets('OnboardingScreen no Web desktop renderiza card GlassPanel', (
    tester,
  ) async {
    Responsive.debugForceWeb = true;
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({
      AppConstants.kOnboardingKey: false,
      DeviceUserId.storageKey: 'device-user-1',
    });
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const OnboardingScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(GlassPanel), findsWidgets);
  });
}
