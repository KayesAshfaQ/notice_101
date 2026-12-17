import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';


import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_colors.dart';

enum NoticesEmptyKind { noNotices, caughtUp, noneInCategory }

/// Friendly empty views: no notices at all, nothing unread, or an empty category.
class NoticesEmptyView extends StatelessWidget {
  const NoticesEmptyView({super.key, required this.kind});

  final NoticesEmptyKind kind;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final theme = Theme.of(context);

    final (icon, titleKey, messageKey) = switch (kind) {
      NoticesEmptyKind.noNotices => (
        Icons.campaign_outlined,
        'empty.title',
        'empty.message',
      ),
      NoticesEmptyKind.caughtUp => (
        Icons.check_circle_outline_rounded,
        'empty.caught_up_title',
        'empty.caught_up_message',
      ),
      NoticesEmptyKind.noneInCategory => (
        Icons.inbox_outlined,
        'empty.category_title',
        'empty.category_message',
      ),
    };

    return Center(
      child: Padding(
        padding: EdgeInsets.all(spacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: spacing.xxl + spacing.sm,
              backgroundColor: context.appColors.softCircle,
              child: Icon(
                icon,
                size: spacing.xxl,
                color: theme.colorScheme.primary,
              ),
            ),
            SizedBox(height: spacing.lg),
            Text(
              context.tr(titleKey),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: spacing.xs),
            Text(
              context.tr(messageKey),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
