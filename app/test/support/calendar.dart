// The Day box opens a month calendar (ui/day_calendar.dart). This taps a day on it, turning the months forward to it first.
import 'package:core_academy/ui/day_calendar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Taps [day] on the open calendar card, after turning to its month with the arrow.
Future<void> tapCalendarDay(WidgetTester t, DateTime day) async {
  final circle = find.byKey(DayCalendar.keyFor(day));
  for (var i = 0; i < 60 && circle.evaluate().isEmpty; i++) {
    await t.tap(find.byKey(DayCalendar.nextKey));
    await t.pump();
  }
  await t.ensureVisible(circle);
  await t.pump();
  await t.tap(circle);
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

/// Opens nothing: the key of [day]'s circle, for a test that looks without tapping.
Key calendarDayKey(DateTime day) => DayCalendar.keyFor(day);
