import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/app_constants.dart';
import '../storage/preferences_provider.dart';
import 'app_themes.dart';

/// Tema escolhido: o id de uma paleta de [AppThemes.all] ou
/// [AppThemes.systemPreference]. Fica em `shared_preferences` e é sincronizado
/// pelo Drive junto com a data da mudança.
final themePreferenceProvider =
    NotifierProvider<ThemePreferenceNotifier, String>(
      ThemePreferenceNotifier.new,
    );

class ThemePreferenceNotifier extends Notifier<String> {
  @override
  String build() =>
      ref
          .watch(sharedPreferencesProvider)
          .getString(AppConstants.kThemeModeKey) ??
      AppThemes.defaultPreference;

  Future<void> select(String preference) async {
    state = preference;
    final preferences = ref.read(sharedPreferencesProvider);
    await preferences.setString(AppConstants.kThemeModeKey, preference);
    await preferences.setInt(
      AppConstants.kThemeModeUpdatedAtKey,
      DateTime.now().millisecondsSinceEpoch,
    );
  }
}
