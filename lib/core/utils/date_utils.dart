import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AppDateUtils {
  AppDateUtils._();
  static String formatDate(DateTime date) =>
      DateFormat('dd/MM/yyyy', 'ar').format(date);
  static String formatDateLong(DateTime date) =>
      DateFormat('EEEE، d MMMM yyyy', 'ar').format(date);
  static String formatMonthYear(DateTime date) =>
      DateFormat('MMMM yyyy', 'ar').format(date);
  static DateTime timestampToDateTime(Timestamp t) => t.toDate();
  static Timestamp dateTimeToTimestamp(DateTime d) => Timestamp.fromDate(d);
  static DateTime calculateEndDate(DateTime start, int durationDays) =>
      start.add(Duration(days: durationDays - 1));

  static DateTime calculateOneCalendarMonthLater(DateTime start) {
    var year = start.year;
    var month = start.month + 1;
    if (month > 12) {
      year += 1;
      month = 1;
    }
    final daysInTargetMonth = DateTime(year, month + 1, 0).day;
    final day = start.day > daysInTargetMonth ? daysInTargetMonth : start.day;
    return DateTime(year, month, day, 23, 59, 59);
  }
  static bool isExpired(DateTime endDate) {
    final today = _today();
    return DateTime(endDate.year, endDate.month, endDate.day).isBefore(today);
  }

  static bool isExpiringSoon(DateTime endDate, {int threshold = 7}) {
    final today = _today();
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    if (end.isBefore(today)) return false;
    return end.difference(today).inDays <= threshold;
  }

  static int daysRemaining(DateTime endDate) {
    final today = _today();
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    return end.difference(today).inDays;
  }

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  static DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);
  static DateTime endOfDay(DateTime d) =>
      DateTime(d.year, d.month, d.day, 23, 59, 59, 999);
  static DateTime startOfMonth(DateTime d) => DateTime(d.year, d.month, 1);
  static DateTime endOfMonth(DateTime d) =>
      DateTime(d.year, d.month + 1, 0, 23, 59, 59, 999);
  static DateTime startOfYear(DateTime d) => DateTime(d.year, 1, 1);
  static DateTime endOfYear(DateTime d) =>
      DateTime(d.year, 12, 31, 23, 59, 59, 999);
  static List<DateTime> getLast12Months() {
    final now = DateTime.now();
    return List.generate(
      12,
      (i) => DateTime(now.year, now.month - (11 - i), 1),
    );
  }

  static String getRelativeTime(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} سنة';
    if (diff.inDays > 30) return '${(diff.inDays / 30).floor()} شهر';
    if (diff.inDays > 0) return '${diff.inDays} يوم';
    if (diff.inHours > 0) return '${diff.inHours} ساعة';
    if (diff.inMinutes > 0) return '${diff.inMinutes} دقيقة';
    return 'الآن';
  }
}
