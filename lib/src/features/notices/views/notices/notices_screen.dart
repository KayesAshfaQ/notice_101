import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/notice.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../viewmodels/notices_state.dart';
import '../../viewmodels/notices_viewmodel.dart';
import 'widgets/notice_card.dart';
import 'widgets/notices_empty_view.dart';
import 'widgets/notices_error_view.dart';
import 'widgets/notices_filter_bar.dart';
import 'widgets/notices_header.dart';
import 'widgets/notices_skeleton.dart';

/// The whole app: one screen, notices open in place.
class NoticesScreen extends ConsumerWidget {
  const NoticesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Snackbars are side effects, so they use `ref.listen`, not `ref.watch`.
    ref.listen(
      noticesViewModelProvider.select((s) => s.value?.feedback),
      (previous, event) {
        if (event != null) {
          _showSnackBar(context, ref, event);
        }
      },
    );

    final feed = ref.watch(
      noticesViewModelProvider.select((s) => s.whenData((v) => v.feed)),
    );
    final ready = feed.hasValue && !feed.isLoading;
    final hasNotices = ready && feed.requireValue.notices.isNotEmpty;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            NoticesHeader(showActions: ready),
            if (hasNotices) const NoticesFilterBar(),
            Expanded(
              child: feed.when(
                loading: () => const NoticesSkeleton(),
                error: (_, _) => NoticesErrorView(
                  onRetry: () =>
                      ref.read(noticesViewModelProvider.notifier).reload(),
                ),
                data: (data) => _NoticeList(feed: data),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSnackBar(BuildContext context, WidgetRef ref, NoticeEvent event) {
    final (
      String message,
      String actionKey,
      VoidCallback onAction,
    ) = switch (event) {
      SaveFailed(:final id, :final toRead) => (
        context.tr(
          toRead ? 'feedback.save_failed' : 'feedback.save_failed_unread',
        ),
        'feedback.retry',
        () {
          if (!context.mounted) return;
          unawaited(
            ref.read(noticesViewModelProvider.notifier).setRead(id, toRead),
          );
        },
      ),
      MarkAllFailed() => (
        context.tr('feedback.mark_all_failed'),
        'feedback.retry',
        () {
          if (!context.mounted) return;
          unawaited(
            ref.read(noticesViewModelProvider.notifier).markAllRead(),
          );
        },
      ),
      RefreshFailed() => (
        context.tr('feedback.refresh_failed'),
        'feedback.retry',
        () {
          if (!context.mounted) return;
          unawaited(ref.read(noticesViewModelProvider.notifier).refresh());
        },
      ),
      ReadChanged(:final id, :final isRead) => (
        context.tr(isRead ? 'feedback.marked_read' : 'feedback.marked_unread'),
        'feedback.undo',
        () {
          if (!context.mounted) return;
          unawaited(
            ref.read(noticesViewModelProvider.notifier).setRead(id, !isRead),
          );
        },
      ),
    };

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: SnackBarAction(
            label: context.tr(actionKey),
            onPressed: onAction,
          ),
        ),
      );
  }
}

class _NoticeList extends ConsumerWidget {
  const _NoticeList({required this.feed});

  final NoticeFeed feed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spacing = context.spacing;
    final notices = ref.watch(visibleNoticesProvider);
    final filter = ref.watch(
      noticesViewModelProvider.select(
        (s) => s.value?.filter ?? NoticeFilter.all,
      ),
    );

    final Widget content;
    if (notices.isEmpty) {
      final kind = feed.notices.isEmpty
          ? NoticesEmptyKind.noNotices
          : filter == NoticeFilter.unread
          ? NoticesEmptyKind.caughtUp
          : NoticesEmptyKind.noneInCategory;
      // Scrollable, so pull to refresh also works on the empty view.
      content = CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: NoticesEmptyView(kind: kind),
          ),
        ],
      );
    } else {
      content = ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(spacing.lg),
        itemCount: notices.length,
        separatorBuilder: (_, _) => SizedBox(height: spacing.md),
        itemBuilder: (context, index) => NoticeCard(
          key: ValueKey(notices[index].id),
          notice: notices[index],
          serverTime: feed.serverTime,
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(noticesViewModelProvider.notifier).refresh(),
      child: content,
    );
  }
}
