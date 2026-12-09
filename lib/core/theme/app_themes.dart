import 'app_palette.dart';
import 'palettes/lamparina_palette.dart';
import 'palettes/lousa_palette.dart';
import 'palettes/nevoa_palette.dart';
import 'palettes/obsidiana_palette.dart';
import 'palettes/original_palette.dart';
import 'palettes/papel_palette.dart';
import 'palettes/salvia_palette.dart';
import 'palettes/sumi_palette.dart';
import 'palettes/tinta_palette.dart';

/// Registro dos temas do app. Para adicionar ou remover um tema, mexa só aqui
/// e em `palettes/` (ver `lib/core/theme/README.md`).
class AppThemes {
  const AppThemes._();

  /// Temas na ordem em que aparecem no seletor de aparência.
  static const List<AppPalette> all = [
    tintaPalette,
    lamparinaPalette,
    salviaPalette,
    lousaPalette,
    obsidianaPalette,
    papelPalette,
    nevoaPalette,
    sumiPalette,
    originalPalette,
    originalLightPalette,
  ];

  /// Usados no modo "Automático". Precisam estar em [all].
  static const AppPalette defaultLight = tintaPalette;
  static const AppPalette defaultDark = lamparinaPalette;

  /// Antes dos temas nomeados, a preferência era só `light` ou `dark`, sempre
  /// no visual Original. Quem salvou um desses continua vendo o mesmo tema.
  /// Precisam estar em [all].
  static const AppPalette legacyLight = originalLightPalette;
  static const AppPalette legacyDark = originalPalette;

  /// Tema de quem nunca escolheu um.
  static final String defaultPreference = defaultDark.id;

  /// Preferência que acompanha o tema claro/escuro do aparelho.
  static const String systemPreference = 'system';

  /// Tema fixo da preferência salva, ou `null` no modo automático. Ids
  /// desconhecidos (tema removido, ou criado numa versão mais nova em outro
  /// aparelho) também caem no automático.
  static AppPalette? fixedPalette(String preference) {
    switch (preference) {
      case 'light':
        return legacyLight;
      case 'dark':
        return legacyDark;
    }
    for (final palette in all) {
      if (palette.id == preference) return palette;
    }
    return null;
  }

  /// Aceita os ids registrados, o modo automático e os valores antigos.
  static bool isKnownPreference(String value) =>
      value == systemPreference ||
      value == 'light' ||
      value == 'dark' ||
      all.any((palette) => palette.id == value);
}
