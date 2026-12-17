import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../models/notice.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../viewmodels/notices_viewmodel.dart';

/// All / Unread / Exams / Classes / General chips.
class NoticesFilterBar extends ConsumerWidget {
  const NoticesFilterBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spacing = context.spacing;
    final active = ref.watch(
      noticesViewModelProvider.select(
        (s) => s.value?.filter ?? NoticeFilter.all,
      ),
    );

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: spacing.lg),
        child: Row(
          spacing: spacing.sm,
          children: [
            for (final filter in NoticeFilter.values)
              ChoiceChip(
                label: Text(context.tr('filters.${filter.name}')),
                selected: filter == active,
                labelStyle: TextStyle(
                  color: filter == active
                      ? Theme.of(context).colorScheme.onPrimary
                      : null,
                ),
                onSelected: (_) => ref
                    .read(noticesViewModelProvider.notifier)
                    .selectFilter(filter),
              ),
          ],
        ),
      ),
    );
  }
}
