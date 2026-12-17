import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';


import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_colors.dart';

/// Shown when loading fails. Never shows the raw error.
class NoticesErrorView extends StatelessWidget {
  const NoticesErrorView({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: EdgeInsets.all(spacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: spacing.xxl + spacing.sm,
              backgroundColor: context.appColors.errorCircle,
              child: Icon(
                Icons.warning_amber_rounded,
                size: spacing.xxl,
                color: theme.colorScheme.error,
              ),
            ),
            SizedBox(height: spacing.lg),
            Text(
              context.tr('error.title'),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: spacing.xs),
            Text(
              context.tr('error.message'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            SizedBox(height: spacing.lg),
            FilledButton(
              onPressed: onRetry,
              child: Text(context.tr('error.retry')),
            ),
          ],
        ),
      ),
    );
  }
}
