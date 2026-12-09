import 'package:flutter/material.dart';

import '../app_palette.dart';

/// Cinza frio, branco limpo e azul contido, sem brilho.
const nevoaPalette = AppPalette(
  id: 'nevoa',
  name: 'Névoa',
  description: 'Cinza frio, branco limpo e azul contido',
  brightness: Brightness.light,
  background: Color(0xFFF4F5F7),
  surface: Color(0xFFFFFFFF),
  surfaceMuted: Color(0xFFF7F8FA),
  border: Color(0xFFE4E7EC),
  borderStrong: Color(0xFFD3D8E0),
  textPrimary: Color(0xFF1A1D23),
  textSecondary: Color(0xFF5F6773),
  textTertiary: Color(0xFF8A919C),
  primary: Color(0xFF3F6BC9),
  onPrimary: Color(0xFFFFFFFF),
  primaryStrong: Color(0xFF3158A8),
  primarySoft: Color(0xFFEFF3FC),
  accent: Color(0xFF3F6BC9),
  success: Color(0xFF2F7A5A),
  successBg: Color(0xFFE9F4EF),
  error: Color(0xFFB8433D),
  errorBg: Color(0xFFFBEDEC),
  warning: Color(0xFF8A6116),
  warningBg: Color(0xFFF8F1E4),
);
