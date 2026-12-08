import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/app_constants.dart';
import '../storage/preferences_provider.dart';

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final storedValue = ref
        .watch(sharedPreferencesProvider)
        .getString(AppConstants.kThemeModeKey);

    return switch (storedValue) {
      'light' => ThemeMode.light,
      'system' => ThemeMode.system,
      _ => ThemeMode.dark,
    };
  }

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    final preferences = ref.read(sharedPreferencesProvider);
    await preferences.setString(AppConstants.kThemeModeKey, mode.name);
    await preferences.setInt(
      AppConstants.kThemeModeUpdatedAtKey,
      DateTime.now().millisecondsSinceEpoch,
    );
  }
}
