import 'package:material_ui/material_ui.dart';

/// Spacing and shape values. Widgets read these from the theme, never raw numbers.
@immutable
class AppSpacing extends ThemeExtension<AppSpacing> {
  const AppSpacing({
    this.xs = 4,
    this.sm = 8,
    this.md = 12,
    this.lg = 16,
    this.xl = 24,
    this.xxl = 32,
    this.cardRadius = 16,
    this.tileSize = 44,
    this.tileRadius = 12,
  });

  final double xs;
  final double sm;
  final double md;
  final double lg;
  final double xl;
  final double xxl;
  final double cardRadius;
  final double tileSize;
  final double tileRadius;

  @override
  AppSpacing copyWith() => this;

  @override
  AppSpacing lerp(ThemeExtension<AppSpacing>? other, double t) => this;
}

/// Short access to the spaces: `context.spacing.md`.
extension AppSpacingX on BuildContext {
  AppSpacing get spacing => Theme.of(this).extension<AppSpacing>()!;
 
}