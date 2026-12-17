import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_spacing.dart';

/// Light and dark themes. Palette: #0891B2 #E6F6FA #0F2530 #E5484D.
abstract final class AppTheme {
  static ThemeData get light => _build(
    scheme: const ColorScheme.light(
      primary: Color(0xFF0891B2),
      onPrimary: Color(0xFFFFFFFF),
      primaryContainer: Color(0xFFE6F6FA),
      onPrimaryContainer: Color(0xFF0F2530),
      secondary: Color(0xFF0891B2),
      onSecondary: Color(0xFFFFFFFF),
      secondaryContainer: Color(0xFFE6F6FA),
      onSecondaryContainer: Color(0xFF0F2530),
      surface: Color(0xFFFFFFFF),
      onSurface: Color(0xFF0F2530),
      onSurfaceVariant: Color(0xFF5C707A),
      outline: Color(0xFF8A9BA3),
      outlineVariant: Color(0xFFDDE8EB),
      error: Color(0xFFE5484D),
      onError: Color(0xFFFFFFFF),
    ),
    background: const Color(0xFFF6FAFB),
    colors: AppColors.light,
  );

  static ThemeData get dark => _build(
    scheme: const ColorScheme.dark(
      primary: Color(0xFF38BDD8),
      onPrimary: Color(0xFF062029),
      primaryContainer: Color(0xFF0E4452),
      onPrimaryContainer: Color(0xFFE6F6FA),
      secondary: Color(0xFF38BDD8),
      onSecondary: Color(0xFF062029),
      secondaryContainer: Color(0xFF0E4452),
      onSecondaryContainer: Color(0xFFE6F6FA),
      surface: Color(0xFF0A161C),
      onSurface: Color(0xFFE6F1F5),
      onSurfaceVariant: Color(0xFF9FB3BC),
      outline: Color(0xFF6F8791),
      outlineVariant: Color(0xFF1C2F37),
      error: Color(0xFFFF6B70),
      onError: Color(0xFF3A0A0C),
    ),
    background: const Color(0xFF0A161C),
    colors: AppColors.dark,
  );

  static ThemeData _build({
    required ColorScheme scheme,
    required Color background,
    required AppColors colors,
  }) {
    const spacing = AppSpacing();
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      extensions: [spacing, colors],
      appBarTheme: AppBarTheme(backgroundColor: background),
      chipTheme: ChipThemeData(
        showCheckmark: false,
        side: BorderSide(color: scheme.outline),
        selectedColor: scheme.primary,
        backgroundColor: Colors.transparent,
        labelStyle: TextStyle(color: scheme.onSurfaceVariant),
        secondaryLabelStyle: TextStyle(color: scheme.onPrimary),
        shape: const StadiumBorder(),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colors.snackbar,
        contentTextStyle: TextStyle(color: colors.onSnackbar),
        actionTextColor: colors.snackbarAction,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(spacing.md),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: colors.readBorder,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(spacing.xl)),
        ),
      ),
    );
  }
}
