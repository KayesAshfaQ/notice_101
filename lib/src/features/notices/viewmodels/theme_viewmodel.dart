import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/shared_preferences_provider.dart';

const _key = 'theme_mode';

/// Holds the selected [ThemeMode] and remembers it across restarts.
class ThemeViewModel extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final saved = ref.watch(sharedPreferencesProvider).getString(_key);
    return ThemeMode.values.firstWhere(
      (mode) => mode.name == saved,
      orElse: () => ThemeMode.system,
    );
  }

  Future<void> select(ThemeMode mode) async {
    if (state == mode) return;
    state = mode;
    await ref.read(sharedPreferencesProvider).setString(_key, mode.name);
  }
}

final themeViewModelProvider = NotifierProvider<ThemeViewModel, ThemeMode>(
  ThemeViewModel.new,
);
