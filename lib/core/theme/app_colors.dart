import 'package:flutter/material.dart';

import 'app_palette.dart';
import 'app_themes.dart';

/// Cores do tema ativo.
///
/// Os getters leem a paleta escolhida pelo usuário, aplicada por
/// `ActivePaletteScope` (em `app.dart`) a cada troca de tema. Por isso não são
/// `const`. As cores de cada tema ficam em `palettes/`; nenhuma tela define
/// cor própria.
class AppColors {
  const AppColors._();

  /// Paleta em uso. Só `ActivePaletteScope` e testes devem trocá-la.
  static AppPalette palette = AppThemes.defaultDark;

  // Tokens semânticos.
  static Color get background => palette.background;
  static Color get surface => palette.surface;
  static Color get surfaceMuted => palette.surfaceMuted;
  static Color get border => palette.border;
  static Color get borderStrong => palette.borderStrong;
  static Color get textPrimary => palette.textPrimary;
  static Color get textSecondary => palette.textSecondary;
  static Color get textTertiary => palette.textTertiary;
  static Color get primary => palette.primary;
  static Color get onPrimary => palette.onPrimary;
  static Color get primaryStrong => palette.primaryStrong;
  static Color get primarySoft => palette.primarySoft;
  static Color get accent => palette.accent;
  static Color get glow => palette.glow;

  /// [glow] com outra opacidade. Num tema sem brilho continua transparente
  /// (aplicar opacidade direto no transparente gera uma sombra preta).
  static Color glowAlpha(double alpha) => palette.glow.a == 0
      ? palette.glow
      : palette.glow.withValues(alpha: alpha);
  static Color get highlight => palette.highlight;

  static Color get success => palette.success;
  static Color get successBg => palette.successBg;
  static Color get error => palette.error;
  static Color get errorBg => palette.errorBg;
  static Color get warning => palette.warning;
  static Color get warningBg => palette.warningBg;
}
