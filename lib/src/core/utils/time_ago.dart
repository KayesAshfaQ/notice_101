import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

const _banglaDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];

/// Shows digits in Bangla when the app language is Bangla.
String localizeDigits(BuildContext context, Object value) {
  final text = value.toString();
  if (context.locale.languageCode != 'bn') return text;
  return text.replaceAllMapped(
    RegExp(r'\d'),
    (match) => _banglaDigits[int.parse(match[0]!)],
  );
}

/// Relative label such as "2 h ago", "Yesterday" or "Mon", measured from the
/// server's clock so the list looks the same on every device.
String timeAgo(BuildContext context, DateTime time, DateTime serverNow) {
  final now = serverNow.toLocal();
  final then = time.toLocal();
  final diff = now.difference(then);

  if (diff.inMinutes < 1) return context.tr('time.just_now');
  if (diff.inMinutes < 60) {
    return context.tr(
      'time.min_ago',
      args: [localizeDigits(context, diff.inMinutes)],
    );
  }

  final days = DateTime.utc(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime.utc(then.year, then.month, then.day)).inDays;

  if (days <= 0) {
    return context.tr(
      'time.h_ago',
      args: [localizeDigits(context, diff.inHours)],
    );
  }
  if (days == 1) return context.tr('time.yesterday');
  if (days < 7) {
    const keys = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
    return context.tr('time.${keys[then.weekday - 1]}');
  }
  return localizeDigits(context, '${then.day}/${then.month}');
}
