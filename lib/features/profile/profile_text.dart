class ProfileText {
  const ProfileText._();

  static const String title = 'Perfil';
  static const String account = 'Conta';
  static const String name = 'Nome';
  static const String appearance = 'Aparência';
  static const String chooseTheme = 'Escolha o tema do app';
  static const String systemTheme = 'Automático';
  static String systemThemeHint(String light, String dark) =>
      '$light no modo claro do aparelho, $dark no escuro';

  /// Substitui o e-mail no cabeçalho: sem conta, o que define o perfil é o
  /// aparelho em que ele mora.
  static const String onThisDevice = 'Tudo guardado neste aparelho';

  /// Rodapé com a versão instalada. Lido via `package_info_plus`, então
  /// acompanha o `version:` do `pubspec.yaml` sem edição manual.
  static String version(String version, String buildNumber) =>
      'Versão $version+$buildNumber';
}
