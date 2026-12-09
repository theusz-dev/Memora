import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memora/core/theme/active_palette_scope.dart';
import 'package:memora/core/theme/app_colors.dart';
import 'package:memora/core/theme/app_theme.dart';
import 'package:memora/core/theme/app_themes.dart';

void main() {
  test('cada tema tem id único e os padrões estão registrados', () {
    final ids = AppThemes.all.map((palette) => palette.id).toList();

    expect(ids.toSet(), hasLength(ids.length));
    expect(ids, isNot(contains(AppThemes.systemPreference)));
    expect(AppThemes.all, contains(AppThemes.defaultLight));
    expect(AppThemes.all, contains(AppThemes.defaultDark));
    expect(AppThemes.all, contains(AppThemes.legacyLight));
    expect(AppThemes.all, contains(AppThemes.legacyDark));
    expect(AppThemes.defaultLight.brightness, Brightness.light);
    expect(AppThemes.defaultDark.brightness, Brightness.dark);
  });

  test('preferências antigas e desconhecidas continuam válidas', () {
    expect(AppThemes.fixedPalette('light'), AppThemes.legacyLight);
    expect(AppThemes.fixedPalette('dark'), AppThemes.legacyDark);
    expect(AppThemes.fixedPalette(AppThemes.systemPreference), isNull);
    expect(AppThemes.fixedPalette('tema-removido'), isNull);
    for (final palette in AppThemes.all) {
      expect(AppThemes.fixedPalette(palette.id), palette);
    }
  });

  testWidgets('trocar o tema troca as cores de AppColors', (tester) async {
    Color? seen;
    Widget app(ThemeData theme) => MaterialApp(
      theme: theme,
      themeAnimationDuration: Duration.zero,
      builder: (context, child) => ActivePaletteScope(child: child!),
      home: Builder(
        builder: (context) {
          seen = AppColors.background;
          return const SizedBox();
        },
      ),
    );

    for (final palette in AppThemes.all) {
      await tester.pumpWidget(app(AppTheme.fromPalette(palette)));
      expect(seen, palette.background);
    }
  });
}
