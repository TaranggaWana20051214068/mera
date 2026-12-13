import 'package:intl/intl.dart';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

/// Selisih hari kalender dari [from] ke [to] (aman terhadap DST).
int daysBetween(DateTime from, DateTime to) =>
    DateTime.utc(to.year, to.month, to.day)
        .difference(DateTime.utc(from.year, from.month, from.day))
        .inDays;

String dateKey(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

String formatLong(DateTime d) => DateFormat('d MMMM yyyy', 'id_ID').format(d);
String formatShort(DateTime d) => DateFormat('d MMM', 'id_ID').format(d);
