import 'package:flutter/material.dart';

/// Todas as cores de um tema do Memora.
///
/// Cada tema é um `AppPalette` em `palettes/` registrado em [AppThemes]. As
/// telas não leem a paleta direto: usam `AppColors`, que devolve as cores do
/// tema ativo. Ver `lib/core/theme/README.md` para adicionar ou remover um tema.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.id,
    required this.name,
    required this.description,
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.primary,
    required this.onPrimary,
    required this.primaryStrong,
    required this.primarySoft,
    required this.accent,
    required this.success,
    required this.successBg,
    required this.error,
    required this.errorBg,
    required this.warning,
    required this.warningBg,
    this.glow = Colors.transparent,
    this.highlight = Colors.transparent,
  });

  /// Valor salvo nas preferências e sincronizado pelo Drive. Nunca reutilize
  /// o id de um tema removido.
  final String id;

  /// Nome e descrição exibidos no seletor de aparência.
  final String name;
  final String description;

  /// Claro ou escuro: decide o `ThemeData` base e o modo "Automático".
  final Brightness brightness;

  /// Fundo das telas.
  final Color background;

  /// Cards, painéis, modais e barras.
  final Color surface;

  /// Superfície rebaixada: trilhos, campos e áreas dentro de um card.
  final Color surfaceMuted;

  final Color border;
  final Color borderStrong;

  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;

  /// Botões principais, item ativo e ícones de ação.
  final Color primary;

  /// Texto e ícones sobre [primary].
  final Color onPrimary;

  /// Variação de [primary] para gradientes, hover e pressionado.
  final Color primaryStrong;

  /// Fundo suave de chips, ícones e destaques.
  final Color primarySoft;

  /// Cor dos detalhes: anel de progresso, barras, links e realces.
  final Color accent;

  final Color success;
  final Color successBg;
  final Color error;
  final Color errorBg;
  final Color warning;
  final Color warningBg;

  /// Brilho em volta de painéis e botões. Transparente desliga o efeito.
  final Color glow;

  /// Reflexo de 1px no topo dos painéis. Transparente desliga o efeito.
  final Color highlight;

  bool get isDark => brightness == Brightness.dark;

  @override
  AppPalette copyWith() => this;

  /// Paletas não se interpolam: a troca de tema é instantânea.
  @override
  AppPalette lerp(covariant AppPalette? other, double t) =>
      t < 0.5 || other == null ? this : other;
}
