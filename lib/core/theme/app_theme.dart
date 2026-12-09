import 'package:flutter/material.dart';

import 'app_palette.dart';
import 'app_themes.dart';
import 'app_dimensions.dart';
import 'app_typography.dart';

class AppTheme {
  const AppTheme._();

  /// Tema de uma paleta. As telas leem cores por `AppColors`; o `ThemeData`
  /// cuida dos widgets do Material (campos, botões, diálogos, AppBar).
  static ThemeData fromPalette(AppPalette palette) =>
      _cache.putIfAbsent(palette.id, () => _build(palette));

  static final Map<String, ThemeData> _cache = {};

  static ThemeData _build(AppPalette palette) {
    final textTheme = _textTheme(
      primary: palette.textPrimary,
      secondary: palette.textSecondary,
    );
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: palette.primary,
          brightness: palette.brightness,
        ).copyWith(
          primary: palette.primary,
          onPrimary: palette.onPrimary,
          secondary: palette.accent,
          onSecondary: palette.onPrimary,
          error: palette.error,
          surface: palette.surface,
          onSurface: palette.textPrimary,
          onSurfaceVariant: palette.textSecondary,
          outline: palette.borderStrong,
          outlineVariant: palette.border,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: palette.brightness,
      scaffoldBackgroundColor: palette.background,
      colorScheme: colorScheme,
      extensions: [palette],
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        foregroundColor: palette.textPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: AppTypography.headingMedium.copyWith(
          color: palette.textPrimary,
        ),
      ),
      inputDecorationTheme: _inputDecorationTheme(palette),
      elevatedButtonTheme: _elevatedButtonTheme(palette),
      outlinedButtonTheme: _outlinedButtonTheme(palette),
      textButtonTheme: _textButtonTheme(palette),
      cardTheme: _cardTheme(palette.surface),
      dividerTheme: DividerThemeData(color: palette.border),
      dialogTheme: DialogThemeData(backgroundColor: palette.surface),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        modalBackgroundColor: palette.surface,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.textPrimary,
        contentTextStyle: AppTypography.bodyMedium.copyWith(
          color: palette.background,
        ),
      ),
    );
  }

  /// Atalhos para testes e telas isoladas.
  static ThemeData get lightTheme => fromPalette(AppThemes.defaultLight);
  static ThemeData get darkTheme => fromPalette(AppThemes.defaultDark);

  static TextTheme _textTheme({
    required Color primary,
    required Color secondary,
  }) {
    return TextTheme(
      displayLarge: AppTypography.displayLarge.copyWith(color: primary),
      headlineLarge: AppTypography.headingLarge.copyWith(color: primary),
      headlineMedium: AppTypography.headingMedium.copyWith(color: primary),
      bodyLarge: AppTypography.bodyLarge.copyWith(color: primary),
      bodyMedium: AppTypography.bodyMedium.copyWith(color: primary),
      bodySmall: AppTypography.bodySmall.copyWith(color: secondary),
      labelLarge: AppTypography.labelMedium.copyWith(color: primary),
      labelMedium: AppTypography.labelMedium.copyWith(color: primary),
      labelSmall: AppTypography.labelSmall.copyWith(color: secondary),
    );
  }

  static InputDecorationTheme _inputDecorationTheme(AppPalette palette) {
    final fillColor = palette.surface;
    final borderColor = palette.border;
    final focusedBorderColor = palette.primary;
    final textColor = palette.textPrimary;
    final borderRadius = BorderRadius.circular(AppDimensions.radiusMd);

    return InputDecorationTheme(
      filled: true,
      fillColor: fillColor,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.lg,
        vertical: AppDimensions.md,
      ),
      hintStyle: AppTypography.bodyLarge.copyWith(color: palette.textTertiary),
      labelStyle: AppTypography.bodyLarge.copyWith(color: textColor),
      errorStyle: AppTypography.bodySmall.copyWith(color: palette.error),
      border: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: BorderSide(color: focusedBorderColor),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: BorderSide(color: palette.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: BorderSide(color: palette.error),
      ),
    );
  }

  static ElevatedButtonThemeData _elevatedButtonTheme(AppPalette palette) {
    return ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        minimumSize: const Size.fromHeight(AppDimensions.minTouchTarget),
        backgroundColor: palette.primary,
        foregroundColor: palette.onPrimary,
        textStyle: AppTypography.labelMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        ),
      ),
    );
  }

  static OutlinedButtonThemeData _outlinedButtonTheme(AppPalette palette) {
    return OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(AppDimensions.minTouchTarget),
        foregroundColor: palette.textPrimary,
        textStyle: AppTypography.labelMedium,
        side: BorderSide(color: palette.borderStrong),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        ),
      ),
    );
  }

  static TextButtonThemeData _textButtonTheme(AppPalette palette) {
    return TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(
          AppDimensions.minTouchTarget,
          AppDimensions.minTouchTarget,
        ),
        foregroundColor: palette.primary,
        textStyle: AppTypography.labelMedium,
      ),
    );
  }

  static CardThemeData _cardTheme(Color surfaceColor) {
    return CardThemeData(
      color: surfaceColor,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
      ),
    );
  }
}
