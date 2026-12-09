import 'package:flutter/material.dart';

import '../app_palette.dart';

/// Preto e branco, sem sombra nem brilho. A tipografia faz o trabalho.
const tintaPalette = AppPalette(
  id: 'tinta',
  name: 'Tinta',
  description: 'Preto e branco, claro e sem distrações',
  brightness: Brightness.light,
  background: Color(0xFFFFFFFF),
  surface: Color(0xFFFFFFFF),
  surfaceMuted: Color(0xFFF6F6F6),
  border: Color(0xFFE6E6E6),
  borderStrong: Color(0xFFD4D4D4),
  textPrimary: Color(0xFF111111),
  textSecondary: Color(0xFF6B6B6B),
  textTertiary: Color(0xFFA8A8A8),
  primary: Color(0xFF111111),
  onPrimary: Color(0xFFFFFFFF),
  primaryStrong: Color(0xFF333333),
  primarySoft: Color(0xFFF0F0F0),
  accent: Color(0xFF111111),
  success: Color(0xFF1F6F43),
  successBg: Color(0xFFEDF5F0),
  error: Color(0xFFB42318),
  errorBg: Color(0xFFFBEDEB),
  warning: Color(0xFF8A6116),
  warningBg: Color(0xFFF8F1E4),
);
