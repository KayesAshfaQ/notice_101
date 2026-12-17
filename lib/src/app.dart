import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'features/notices/viewmodels/theme_viewmodel.dart';
import 'features/notices/views/notices/notices_screen.dart';
import 'core/theme/app_theme.dart';

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      onGenerateTitle: (context) => context.tr('app.title'),
      debugShowCheckedModeBanner: false,
      home: const NoticesScreen(),
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeViewModelProvider),
      locale: context.locale,
      supportedLocales: context.supportedLocales,
      // easy_localization's delegates target the old Material types, so
      // material_ui's own delegates are added for tooltips, chips, etc.
      localizationsDelegates: [
        ...context.localizationDelegates,
        ...GlobalMaterialLocalizations.delegates,
      ],
    );
  }
}
