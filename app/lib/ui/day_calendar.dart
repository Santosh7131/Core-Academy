// Any day, picked on a month calendar. It replaces the list of the next 14 days (30 when making tests), which stopped there, so a
// test could not open or close any later than that.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/format.dart' as f;
import '../theme.dart';
import 'kit.dart';

/// A day in a box: "Tomorrow · Fri 30 Oct", "Sat 31 Oct", and with its year when it is in another year ("Mon 4 Jan 2027").
String dayBox(DateTime d) => d.year == DateTime.now().year ? f.dayTitle(d) : '${f.dayTitle(d)} ${d.year}';

/// What the calendar card gave back: a day, or no day (its [noneLabel] button, "Now" or "No closing time"). [pickDay] gives null
/// when the card is closed without a choice.
typedef DayPick = ({DateTime? day});

/// A card with a month calendar. Days before [first] cannot be picked, and there is no last day: the arrows go on month after
/// month. It opens on the month of [selected]. With [noneLabel], a button under the calendar picks no day.
Future<DayPick?> pickDay(BuildContext context, {required String title, required DateTime first, DateTime? selected, String? noneLabel}) =>
    showCentredCard<DayPick>(
      context,
      title: title,
      builder: (ctx) => DayCalendar(first: first, selected: selected, noneLabel: noneLabel, onPick: (d) => Navigator.of(ctx).pop((day: d))),
    );

/// One month, Sunday first, with arrows to the month before and after. A tap on a day picks it.
class DayCalendar extends StatefulWidget {
  const DayCalendar({super.key, required this.first, this.selected, this.noneLabel, required this.onPick});

  /// The first day that can be picked.
  final DateTime first;
  final DateTime? selected;
  final String? noneLabel;

  /// Called with the day tapped, or with null for [noneLabel].
  final ValueChanged<DateTime?> onPick;

  /// A day's circle, so a test can tap it.
  static Key keyFor(DateTime d) => ValueKey<String>('day-${d.year}-${d.month}-${d.day}');
  static const nextKey = ValueKey<String>('month-next');
  static const previousKey = ValueKey<String>('month-previous');

  @override
  State<DayCalendar> createState() => _DayCalendarState();
}

class _DayCalendarState extends State<DayCalendar> {
  late final DateTime _first = _dayOf(widget.first);
  late final DateTime? _selected = widget.selected == null ? null : _dayOf(widget.selected!);

  /// The month on show, as its first day.
  late DateTime _month = _monthOf(_selected != null && !_selected.isBefore(_first) ? _selected : _first);

  static DateTime _dayOf(DateTime d) => DateTime(d.year, d.month, d.day);
  static DateTime _monthOf(DateTime d) => DateTime(d.year, d.month);

  bool get _canGoBack => _month.isAfter(_monthOf(_first));

  void _go(int months) => setState(() => _month = DateTime(_month.year, _month.month + months));

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final scale = MediaQuery.textScalerOf(context).scale(15) / 15;
    final rowHeight = math.max(46.0, 15 * scale * 2.4);
    // Sunday first, as on most calendars in India. DateTime counts Monday as 1 and Sunday as 7.
    final lead = DateTime(_month.year, _month.month, 1).weekday % 7;
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final rows = ((lead + days) / 7).ceil();

    Widget dayCircle(int n, double size) {
      final d = DateTime(_month.year, _month.month, n);
      final past = d.isBefore(_first);
      final chosen = d == _selected;
      final isToday = d == today;
      final circle = Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: chosen
            // In dark the action ground is a dark grey, close to today's: a light ring keeps the day chosen plain.
            ? BoxDecoration(color: actionFill, shape: BoxShape.circle, border: isDark ? Border.all(color: ink, width: 1.5) : null)
            : isToday
                ? BoxDecoration(color: fill, shape: BoxShape.circle)
                : null,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('$n',
              style: numStyle(size: 15, weight: chosen || isToday ? FontWeight.w700 : FontWeight.w500, color: chosen ? actionInk : (past ? faint : ink))),
        ),
      );
      if (past) return ExcludeSemantics(child: circle);
      return Pressable(key: DayCalendar.keyFor(d), label: f.dayTitle(d), onTap: () => widget.onPick(d), child: circle);
    }

    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        CircleBtn(
          key: DayCalendar.previousKey,
          icon: Ph.caretLeft,
          label: 'Month before',
          size: 38,
          ground: fill,
          tint: _canGoBack ? ink : faint,
          onTap: _canGoBack ? () => _go(-1) : null,
        ),
        Expanded(child: Text(DateFormat('MMMM y').format(_month), textAlign: TextAlign.center, style: sectionStyle)),
        CircleBtn(key: DayCalendar.nextKey, icon: Ph.caretRight, label: 'Month after', size: 38, ground: fill, onTap: () => _go(1)),
      ]),
      const SizedBox(height: 14),
      ExcludeSemantics(
        child: Row(children: [
          for (final w in const ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'])
            Expanded(child: Text(w, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.clip, style: labelStyle)),
        ]),
      ),
      const SizedBox(height: 6),
      LayoutBuilder(builder: (context, box) {
        final size = math.min(box.maxWidth / 7, rowHeight) - 4;
        return Column(mainAxisSize: MainAxisSize.min, children: [
          for (var r = 0; r < rows; r++)
            SizedBox(
              height: rowHeight,
              child: Row(children: [
                for (var c = 0; c < 7; c++)
                  Expanded(
                    child: Center(
                      child: switch (r * 7 + c - lead + 1) {
                        final n when n >= 1 && n <= days => dayCircle(n, size),
                        _ => const SizedBox.shrink(),
                      },
                    ),
                  ),
              ]),
            ),
        ]);
      }),
      if (widget.noneLabel != null) ...[
        const SizedBox(height: 14),
        SecondaryButton(widget.noneLabel!, icon: _selected == null ? Ph.check : null, onTap: () => widget.onPick(null)),
      ],
    ]);
  }
}
