import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../models/notice.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/utils/time_ago.dart';
import '../../../viewmodels/notices_viewmodel.dart';
import 'attachment_sheet.dart';

/// One notice. Tap opens it in place and marks it read; swipe toggles read.
///
/// Unread is shown with more than colour: a bold title, a "New" label, a
/// thicker border and an unread icon style. Read cards fade back.
class NoticeCard extends ConsumerWidget {
  const NoticeCard({super.key, required this.notice, required this.serverTime});

  final Notice notice;
  final DateTime serverTime;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spacing = context.spacing;
    final colors = context.appColors;
    final theme = Theme.of(context);
    final lang = context.locale.languageCode;
    final expanded = ref.watch(
      noticesViewModelProvider.select(
        (s) => s.value?.expandedIds.contains(notice.id) ?? false,
      ),
    );
    final unread = !notice.isRead;

    final titleStyle = theme.textTheme.titleSmall?.copyWith(
      fontWeight: unread ? FontWeight.w700 : FontWeight.w400,
      color: unread ? theme.colorScheme.onSurface : colors.readText,
    );
    final metaStyle = theme.textTheme.bodySmall?.copyWith(
      color: unread ? theme.colorScheme.onSurfaceVariant : colors.readText,
    );
    final radius = BorderRadius.circular(spacing.cardRadius);

    final meta =
        '${timeAgo(context, notice.publishedAt, serverTime)} · '
        '${context.tr('category.${notice.category.name}')}';

    return Dismissible(
      key: ValueKey('dismiss-${notice.id}'),
      confirmDismiss: (direction) async {
        unawaited(
          ref.read(noticesViewModelProvider.notifier).toggleBySwipe(notice.id),
        );
        return false;
      },
      background: _SwipeBackground(
        unread: unread,
        alignment: AlignmentDirectional.centerStart,
        radius: radius,
      ),
      secondaryBackground: _SwipeBackground(
        unread: unread,
        alignment: AlignmentDirectional.centerEnd,
        radius: radius,
      ),
      child: Semantics(
        button: true,
        expanded: expanded,
        value: context.tr(unread ? 'a11y.unread' : 'a11y.read'),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: unread ? colors.unreadSurface : colors.readSurface,
            borderRadius: radius,
            border: Border.all(
              color: unread ? colors.unreadBorder : colors.readBorder,
              width: unread ? 1.5 : 1,
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: radius,
              onTap: () => ref
                  .read(noticesViewModelProvider.notifier)
                  .onNoticeTap(notice.id),
              child: Padding(
                padding: EdgeInsets.all(spacing.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CategoryTile(category: notice.category, unread: unread),
                    SizedBox(width: spacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            notice.title(lang),
                            style: titleStyle,
                            maxLines: expanded ? null : 2,
                            overflow: expanded ? null : TextOverflow.ellipsis,
                          ),
                          SizedBox(height: spacing.xs),
                          Text(meta, style: metaStyle),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 200),
                            alignment: Alignment.topCenter,
                            child: expanded
                                ? _Details(notice: notice, lang: lang)
                                : const SizedBox(width: double.infinity),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: spacing.sm),
                    if (unread)
                      Text(
                        context.tr('notices.new'),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    else
                      Icon(
                        expanded
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        color: colors.readText,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.notice, required this.lang});

  final Notice notice;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.only(top: spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(notice.body(lang), style: theme.textTheme.bodyMedium),
          if (notice.hasLink) ...[
            SizedBox(height: spacing.md),
            ActionChip(
              avatar: const Icon(Icons.attach_file_rounded),
              label: Text(attachmentName(notice.link!)),
              onPressed: () => showAttachmentSheet(context, notice.link!),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category, required this.unread});

  final NoticeCategory category;
  final bool unread;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final colors = context.appColors;
    final icon = switch (category) {
      NoticeCategory.exams => Icons.campaign_outlined,
      NoticeCategory.classes => Icons.videocam_outlined,
      NoticeCategory.general => Icons.description_outlined,
    };

    return Container(
      width: spacing.tileSize,
      height: spacing.tileSize,
      decoration: BoxDecoration(
        color: unread ? colors.tile : colors.readTile,
        borderRadius: BorderRadius.circular(spacing.tileRadius),
      ),
      child: Icon(icon, color: unread ? colors.tileIcon : colors.readTileIcon),
    );
  }
}

class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({
    required this.unread,
    required this.alignment,
    required this.radius,
  });

  final bool unread;
  final AlignmentGeometry alignment;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final colors = context.appColors;

    return Container(
      alignment: alignment,
      padding: EdgeInsets.symmetric(horizontal: spacing.lg),
      decoration: BoxDecoration(
        color: unread ? colors.swipeRead : colors.swipeUnread,
        borderRadius: radius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            unread ? Icons.done_all_rounded : Icons.mark_email_unread_outlined,
            color: colors.onSwipe,
          ),
          SizedBox(width: spacing.sm),
          Text(
            context.tr(unread ? 'swipe.mark_read' : 'swipe.mark_unread'),
            style: TextStyle(
              color: colors.onSwipe,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
