import 'package:material_ui/material_ui.dart';

/// Notice-board colours that do not fit the Material colour scheme.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.unreadSurface,
    required this.unreadBorder,
    required this.readSurface,
    required this.readBorder,
    required this.readText,
    required this.tile,
    required this.tileIcon,
    required this.readTile,
    required this.readTileIcon,
    required this.badge,
    required this.onBadge,
    required this.skeleton,
    required this.softCircle,
    required this.errorCircle,
    required this.snackbar,
    required this.onSnackbar,
    required this.snackbarAction,
    required this.swipeRead,
    required this.swipeUnread,
    required this.onSwipe,
  });

  static const light = AppColors(
    unreadSurface: Color(0xFFFFFFFF),
    unreadBorder: Color(0xFF0891B2),
    readSurface: Color(0xFFE7EFF2),
    readBorder: Color(0xFFC2D3DA),
    readText: Color(0xFF425761),
    tile: Color(0xFFE6F6FA),
    tileIcon: Color(0xFF0891B2),
    readTile: Color(0xFFD5E2E7),
    readTileIcon: Color(0xFF4B626D),
    badge: Color(0xFF0891B2),
    onBadge: Color(0xFFFFFFFF),
    skeleton: Color(0xFFDDE3EC),
    softCircle: Color(0xFFE6F6FA),
    errorCircle: Color(0xFFFCE8E8),
    snackbar: Color(0xFF1F2A37),
    onSnackbar: Color(0xFFFFFFFF),
    snackbarAction: Color(0xFFFFB84D),
    swipeRead: Color(0xFF0891B2),
    swipeUnread: Color(0xFF52656E),
    onSwipe: Color(0xFFFFFFFF),
  );

  static const dark = AppColors(
    unreadSurface: Color(0xFF14282F),
    unreadBorder: Color(0xFF38BDD8),
    readSurface: Color(0xFF0E1C22),
    readBorder: Color(0xFF28414C),
    readText: Color(0xFF93AAB4),
    tile: Color(0xFF0E4452),
    tileIcon: Color(0xFF7FDCEE),
    readTile: Color(0xFF1A2F38),
    readTileIcon: Color(0xFF7D97A2),
    badge: Color(0xFF38BDD8),
    onBadge: Color(0xFF062029),
    skeleton: Color(0xFF1E3039),
    softCircle: Color(0xFF0E4452),
    errorCircle: Color(0xFF3A1B1E),
    snackbar: Color(0xFFE6F1F5),
    onSnackbar: Color(0xFF0F2530),
    snackbarAction: Color(0xFFB36B00),
    swipeRead: Color(0xFF38BDD8),
    swipeUnread: Color(0xFF6F8791),
    onSwipe: Color(0xFF062029),
  );

  final Color unreadSurface;
  final Color unreadBorder;
  final Color readSurface;
  final Color readBorder;
  final Color readText;
  final Color tile;
  final Color tileIcon;
  final Color readTile;
  final Color readTileIcon;
  final Color badge;
  final Color onBadge;
  final Color skeleton;
  final Color softCircle;
  final Color errorCircle;
  final Color snackbar;
  final Color onSnackbar;
  final Color snackbarAction;
  final Color swipeRead;
  final Color swipeUnread;
  final Color onSwipe;

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      unreadSurface: Color.lerp(unreadSurface, other.unreadSurface, t)!,
      unreadBorder: Color.lerp(unreadBorder, other.unreadBorder, t)!,
      readSurface: Color.lerp(readSurface, other.readSurface, t)!,
      readBorder: Color.lerp(readBorder, other.readBorder, t)!,
      readText: Color.lerp(readText, other.readText, t)!,
      tile: Color.lerp(tile, other.tile, t)!,
      tileIcon: Color.lerp(tileIcon, other.tileIcon, t)!,
      readTile: Color.lerp(readTile, other.readTile, t)!,
      readTileIcon: Color.lerp(readTileIcon, other.readTileIcon, t)!,
      badge: Color.lerp(badge, other.badge, t)!,
      onBadge: Color.lerp(onBadge, other.onBadge, t)!,
      skeleton: Color.lerp(skeleton, other.skeleton, t)!,
      softCircle: Color.lerp(softCircle, other.softCircle, t)!,
      errorCircle: Color.lerp(errorCircle, other.errorCircle, t)!,
      snackbar: Color.lerp(snackbar, other.snackbar, t)!,
      onSnackbar: Color.lerp(onSnackbar, other.onSnackbar, t)!,
      snackbarAction: Color.lerp(snackbarAction, other.snackbarAction, t)!,
      swipeRead: Color.lerp(swipeRead, other.swipeRead, t)!,
      swipeUnread: Color.lerp(swipeUnread, other.swipeUnread, t)!,
      onSwipe: Color.lerp(onSwipe, other.onSwipe, t)!,
    );
  }
}

/// Short access to the colors: `context.appColors.badge`.
extension AppColorsX on BuildContext {
  AppColors get appColors => Theme.of(this).extension<AppColors>()!;
}