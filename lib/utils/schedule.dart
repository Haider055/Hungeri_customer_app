import 'package:intl/intl.dart';

/// A slot like "2026-10-08T19:30:00+05:00" on the restaurant's clock,
/// whatever time zone the phone is in.
DateTime slotClock(String slot) =>
    DateTime.parse(slot.length > 19 ? slot.substring(0, 19) : slot);

String slotDay(DateTime d) {
  final now = DateTime.now();
  final days = DateTime.utc(d.year, d.month, d.day)
      .difference(DateTime.utc(now.year, now.month, now.day))
      .inDays;
  return switch (days) {
    0 => 'Today',
    1 => 'Tomorrow',
    _ => DateFormat('EEE d MMM').format(d),
  };
}

/// "Tomorrow, 7:30 PM".
String slotLabel(String slot) {
  final t = slotClock(slot);
  return '${slotDay(t)}, ${DateFormat('h:mm a').format(t)}';
}
