import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_helpers.dart';
import '../../cycle/presentation/cycle_providers.dart';

class CalendarMarks {
  const CalendarMarks({
    required this.actual,
    required this.predicted,
    required this.fertile,
    required this.ovulation,
  });

  final Set<DateTime> actual;
  final Set<DateTime> predicted;
  final Set<DateTime> fertile;
  final Set<DateTime> ovulation;
}

final calendarMarksProvider = Provider<CalendarMarks>((ref) {
  final s = ref.watch(cycleSummaryProvider);
  final actual = <DateTime>{};
  final predicted = <DateTime>{};
  final fertile = <DateTime>{};
  final ovulation = <DateTime>{};

  for (final log in s.logs) {
    final start = dateOnly(log.startDate);
    final DateTime end;
    if (log.endDate != null) {
      end = dateOnly(log.endDate!);
    } else {
      // Haid yang masih berlangsung: tandai sampai hari ini (dibatasi).
      final cap = addDays(start, AppConstants.maxOpenPeriodDays - 1);
      final upToToday = s.today.isBefore(cap) ? s.today : cap;
      end = upToToday.isBefore(start) ? start : upToToday;
    }
    for (var d = start; !d.isAfter(end); d = addDays(d, 1)) {
      actual.add(d);
    }
  }

  for (final p in s.projections) {
    for (var i = 0; i < p.periodLength; i++) {
      predicted.add(addDays(p.nextPeriod, i));
    }
    for (var d = p.fertileStart; !d.isAfter(p.fertileEnd); d = addDays(d, 1)) {
      fertile.add(d);
    }
    ovulation.add(p.ovulation);
  }
  predicted.removeAll(actual);
  fertile.removeAll(actual);
  ovulation.removeAll(actual);

  return CalendarMarks(
    actual: actual,
    predicted: predicted,
    fertile: fertile,
    ovulation: ovulation,
  );
});
