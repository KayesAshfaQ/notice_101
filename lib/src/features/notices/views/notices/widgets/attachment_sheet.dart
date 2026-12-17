import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_spacing.dart';

/// File-like name for the chip: the last path segment, or the host.
String attachmentName(String link) {
  final uri = Uri.tryParse(link);
  if (uri == null) return link;
  final segments = uri.pathSegments.where((s) => s.isNotEmpty);
  return segments.isEmpty ? uri.host : segments.last;
}

/// The links are fictional, so this previews the link and lets the student
/// copy it instead of opening a browser.
Future<void> showAttachmentSheet(BuildContext context, String link) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) {
      final spacing = sheetContext.spacing;
      final theme = Theme.of(sheetContext);

      return SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(spacing.lg, 0, spacing.lg, spacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                sheetContext.tr('attachment.title'),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: spacing.md),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.attach_file_rounded),
                title: Text(attachmentName(link)),
                subtitle: SelectableText(link),
              ),
              SizedBox(height: spacing.sm),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.copy_rounded),
                  label: Text(sheetContext.tr('attachment.copy')),
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final message = sheetContext.tr('attachment.copied');
                    await Clipboard.setData(ClipboardData(text: link));
                    if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                    messenger
                      ..hideCurrentSnackBar()
                      ..showSnackBar(SnackBar(content: Text(message)));
                  },
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
