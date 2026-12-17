import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/utils/time_ago.dart';
import '../../../viewmodels/notices_state.dart';
import '../../../viewmodels/notices_viewmodel.dart';
import '../../settings/settings_sheet.dart';

/// Title, unread badge, "Mark all read" and the settings button.
class NoticesHeader extends ConsumerWidget {
  const NoticesHeader({super.key, required this.showActions});

  /// Hidden while loading or on error, like the wireframes.
  final bool showActions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spacing = context.spacing;
    final theme = Theme.of(context);
    final unread = ref.watch(unreadCountProvider);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        spacing.lg,
        spacing.md,
        spacing.sm,
        spacing.sm,
      ),
      child: Row(
        children: [
          Text(
            context.tr('notices.title'),
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          if (showActions) ...[
            SizedBox(width: spacing.sm),
            _UnreadBadge(count: unread),
          ],
          const Spacer(),
          if (showActions)
            TextButton(
              onPressed: unread == 0
                  ? null
                  : () => ref
                        .read(noticesViewModelProvider.notifier)
                        .markAllRead(),
              child: Text(context.tr('notices.mark_all_read')),
            ),
          IconButton(
            tooltip: context.tr('notices.settings'),
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => showSettingsSheet(context),
          ),
        ],
      ),
    );
  }
}

class _UnreadBadge extends StatelessWidget {
  const _UnreadBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final colors = context.appColors;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: count == 0
          ? const SizedBox.shrink(key: ValueKey('no-badge'))
          : Semantics(
              label: context.tr(
                'notices.unread_badge',
                args: [localizeDigits(context, count)],
              ),
              child: Container(
                key: ValueKey(count),
                padding: EdgeInsets.symmetric(
                  horizontal: spacing.sm,
                  vertical: spacing.xs / 2,
                ),
                decoration: ShapeDecoration(
                  color: colors.badge,
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  localizeDigits(context, count),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: colors.onBadge,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
    );
  }
}
