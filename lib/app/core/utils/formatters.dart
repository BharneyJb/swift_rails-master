import 'package:intl/intl.dart';

/// How the app writes money, dates and times. Times are shown on the 24-hour
/// clock, in the phone's own time zone.
class Fmt {
  Fmt._();

  static String money(num amount) => '₦${NumberFormat('#,##0').format(amount)}';

  static String time(DateTime? value) =>
      value == null ? '--:--' : DateFormat('HH:mm').format(value);

  /// "Wed, 23 Dec", with the year added when it isn't this year.
  static String date(DateTime? value) {
    if (value == null) return '--';
    final sameYear = value.year == DateTime.now().year;
    return DateFormat(sameYear ? 'EEE, d MMM' : 'EEE, d MMM yyyy')
        .format(value);
  }

  /// "23 May 1995".
  static String dayMonthYear(DateTime value) =>
      DateFormat('d MMM yyyy').format(value);

  /// "Today", "Tomorrow", or the date.
  static String day(DateTime? value) {
    if (value == null) return '--';
    final now = DateTime.now();
    if (isSameDay(value, now)) return 'Today';
    if (isSameDay(value, DateTime(now.year, now.month, now.day + 1))) {
      return 'Tomorrow';
    }
    return date(value);
  }

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String duration(DateTime? from, DateTime? to) {
    if (from == null || to == null) return '';
    final length = to.difference(from);
    if (length.isNegative) return '';
    return '${length.inHours}h ${length.inMinutes.remainder(60)}m';
  }

  /// How long until [value], in the largest units that matter: "2 days",
  /// "3h 20m" or "12 min".
  static String until(DateTime value) {
    final left = value.difference(DateTime.now());
    if (left.inHours >= 48) return '${left.inDays} days';
    if (left.inMinutes >= 60) {
      return '${left.inHours}h ${left.inMinutes.remainder(60)}m';
    }
    if (left.inMinutes >= 1) return '${left.inMinutes} min';
    return 'less than a minute';
  }

  /// A server timestamp in local time, or null if there isn't a valid one.
  static DateTime? parse(dynamic value) =>
      value == null ? null : DateTime.tryParse(value.toString())?.toLocal();
}
