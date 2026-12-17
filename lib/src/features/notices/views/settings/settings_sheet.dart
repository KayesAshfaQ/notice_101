import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../viewmodels/theme_viewmodel.dart';

/// Language and appearance settings.
Future<void> showSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const _SettingsSheet(),
  );
}

class _SettingsSheet extends ConsumerWidget {
  const _SettingsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spacing = context.spacing;
    final colors = context.appColors;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final unselectedCardBg = isDark
        ? colors.unreadSurface
        : theme.scaffoldBackgroundColor;
    final themeMode = ref.watch(themeViewModelProvider);
    final currentLang = context.locale.languageCode;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: spacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: spacing.xxl + spacing.xs,
                  height: spacing.xxl + spacing.xs,
                  decoration: BoxDecoration(
                    color: colors.tile,
                    borderRadius: BorderRadius.circular(spacing.tileRadius),
                  ),
                  child: Icon(
                    Icons.tune_rounded,
                    size: 20,
                    color: colors.tileIcon,
                  ),
                ),
                SizedBox(width: spacing.md),
                Expanded(
                  child: Text(
                    context.tr('notices.settings'),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: () => Navigator.of(context).pop(),
                  style: IconButton.styleFrom(
                    backgroundColor: unselectedCardBg,
                    foregroundColor: scheme.onSurfaceVariant,
                  ),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            SizedBox(height: spacing.md),
            Divider(height: 1, color: scheme.outlineVariant),
            SizedBox(height: spacing.lg),
            _SectionHeader(
              icon: Icons.translate_rounded,
              label: context.tr('settings.language'),
            ),
            SizedBox(height: spacing.sm),
            Row(
              spacing: spacing.md,
              children: [
                Expanded(
                  child: _LanguageOptionCard(
                    badge: 'EN',
                    label: context.tr('settings.lang_en'),
                    selected: currentLang == 'en',
                    onTap: () => context.setLocale(const Locale('en')),
                  ),
                ),
                Expanded(
                  child: _LanguageOptionCard(
                    badge: 'বাং',
                    label: context.tr('settings.lang_bn'),
                    selected: currentLang == 'bn',
                    onTap: () => context.setLocale(const Locale('bn')),
                  ),
                ),
              ],
            ),
            SizedBox(height: spacing.xl),
            _SectionHeader(
              icon: Icons.palette_outlined,
              label: context.tr('settings.theme'),
            ),
            SizedBox(height: spacing.sm),
            Row(
              spacing: spacing.sm,
              children: [
                Expanded(
                  child: _ThemeOptionCard(
                    icon: Icons.brightness_auto_rounded,
                    label: context.tr('settings.theme_system'),
                    selected: themeMode == ThemeMode.system,
                    onTap: () => ref
                        .read(themeViewModelProvider.notifier)
                        .select(ThemeMode.system),
                  ),
                ),
                Expanded(
                  child: _ThemeOptionCard(
                    icon: Icons.light_mode_rounded,
                    label: context.tr('settings.theme_light'),
                    selected: themeMode == ThemeMode.light,
                    onTap: () => ref
                        .read(themeViewModelProvider.notifier)
                        .select(ThemeMode.light),
                  ),
                ),
                Expanded(
                  child: _ThemeOptionCard(
                    icon: Icons.dark_mode_rounded,
                    label: context.tr('settings.theme_dark'),
                    selected: themeMode == ThemeMode.dark,
                    onTap: () => ref
                        .read(themeViewModelProvider.notifier)
                        .select(ThemeMode.dark),
                  ),
                ),
              ],
            ),
            SizedBox(height: spacing.xl),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Row(
      children: [
        Icon(icon, size: 18, color: scheme.primary),
        SizedBox(width: spacing.sm),
        Text(
          label,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _SelectableCard extends StatelessWidget {
  const _SelectableCard({
    required this.selected,
    required this.onTap,
    required this.padding,
    required this.child,
  });

  final bool selected;
  final VoidCallback onTap;
  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final colors = context.appColors;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(spacing.cardRadius);
    final unselectedBg = isDark
        ? colors.unreadSurface
        : theme.scaffoldBackgroundColor;
    final unselectedBorder = isDark ? colors.readBorder : scheme.outlineVariant;

    return Semantics(
      button: true,
      selected: selected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: selected ? scheme.primaryContainer : unselectedBg,
          borderRadius: radius,
          border: Border.all(
            color: selected ? scheme.primary : unselectedBorder,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

class _LanguageOptionCard extends StatelessWidget {
  const _LanguageOptionCard({
    required this.badge,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String badge;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final colors = context.appColors;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final unselectedBadgeBg = isDark ? colors.readTile : scheme.surface;

    return _SelectableCard(
      selected: selected,
      onTap: onTap,
      padding: EdgeInsets.symmetric(
        horizontal: spacing.md,
        vertical: spacing.md,
      ),
      child: Row(
        children: [
          Container(
            width: spacing.xxl,
            height: spacing.xxl,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? scheme.primary : unselectedBadgeBg,
              borderRadius: BorderRadius.circular(spacing.sm),
            ),
            child: Text(
              badge,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
              ),
            ),
          ),
          SizedBox(width: spacing.sm),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? scheme.onPrimaryContainer : scheme.onSurface,
              ),
            ),
          ),
          SizedBox(width: spacing.xs),
          Icon(
            selected
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 18,
            color: selected
                ? scheme.primary
                : (isDark ? colors.readBorder : scheme.outlineVariant),
          ),
        ],
      ),
    );
  }
}

class _ThemeOptionCard extends StatelessWidget {
  const _ThemeOptionCard({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final colors = context.appColors;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final unselectedBadgeBg = isDark ? colors.readTile : scheme.surface;

    return _SelectableCard(
      selected: selected,
      onTap: onTap,
      padding: EdgeInsets.symmetric(
        horizontal: spacing.sm,
        vertical: spacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            width: spacing.xxl + spacing.sm,
            height: spacing.xxl + spacing.sm,
            decoration: BoxDecoration(
              color: selected ? scheme.primary : unselectedBadgeBg,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 20,
              color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
            ),
          ),
          SizedBox(height: spacing.sm),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? scheme.onPrimaryContainer : scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
