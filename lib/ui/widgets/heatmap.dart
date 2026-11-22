import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/habit.dart';
import '../../util/dates.dart';
import '../theme.dart';

/// GitHub-style contribution grid: one column per week, one row per weekday,
/// ending with the current week on the right.
///
/// When today's count goes up, today's cell springs in; when that check-in
/// completes the day, a short wave ripples back through the filled cells.
class Heatmap extends StatefulWidget {
  const Heatmap({
    super.key,
    required this.habit,
    this.cell = 11,
    this.gap = 3,
    this.weeks,
    this.mondayFirst = true,
    this.frozenDays = const {},
    this.onTapDay,
  });

  final Habit habit;
  final double cell;
  final double gap;

  /// Number of week columns. If null, fills the available width.
  final int? weeks;
  final bool mondayFirst;

  /// Day keys forgiven by a streak freeze (drawn icy blue).
  final Set<String> frozenDays;
  final ValueChanged<DateTime>? onTapDay;

  @override
  State<Heatmap> createState() => _HeatmapState();
}

class _HeatmapState extends State<Heatmap> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late int _todayCount;
  bool _wave = false;

  @override
  void initState() {
    super.initState();
    _todayCount = widget.habit.countOn(DateTime.now());
  }

  @override
  void didUpdateWidget(Heatmap old) {
    super.didUpdateWidget(old);
    final now = DateTime.now();
    final c = widget.habit.countOn(now);
    if (c > _todayCount &&
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
      _wave = widget.habit.isDoneOn(now);
      _anim.forward(from: 0);
    }
    _todayCount = c;
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  /// Scale for a cell [dist] steps away from today at animation time [v].
  double _scale(double v, int dist) {
    if (v <= 0 || v >= 1) return 1;
    if (dist == 0) {
      final t = (v / 0.4).clamp(0.0, 1.0);
      return 0.55 + 0.45 * Curves.easeOutBack.transform(t);
    }
    if (!_wave || dist > 14) return 1;
    final t = ((v - 0.12 - dist * 0.045) / 0.28).clamp(0.0, 1.0);
    return 1 + 0.2 * math.sin(math.pi * t);
  }

  @override
  Widget build(BuildContext context) {
    final habit = widget.habit;
    final cell = widget.cell, gap = widget.gap;
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, c) {
        final n =
            widget.weeks ??
            ((c.maxWidth + gap) / (cell + gap)).floor().clamp(1, 60);
        final today = dateOnly(DateTime.now());
        final lastWeekStart = startOfWeek(
          today,
          mondayFirst: widget.mondayFirst,
        );
        final firstWeekStart = addDays(lastWeekStart, -7 * (n - 1));
        final todayRow = today.difference(lastWeekStart).inDays;
        final color = habitColor(habit.colorIndex);
        final empty = emptyCell(context);
        final radius = BorderRadius.circular(cell * 0.28);

        Widget cellFor(int w, int d, double v) {
          final day = addDays(firstWeekStart, 7 * w + d);
          final future = day.isAfter(today);
          final isToday = w == n - 1 && d == todayRow;
          final level = future ? 0 : heatLevel(habit.progressOn(day));
          final skipped = !future && habit.isSkippedOn(day);
          final frozen = widget.frozenDays.contains(dayKey(day));
          final Color fill;
          if (future) {
            fill = Colors.transparent;
          } else if (frozen && level == 0) {
            fill = Color.lerp(empty, freezeColor, 0.42)!;
          } else {
            fill = heatColor(level, empty, color);
          }
          Widget box = Container(
            width: cell,
            height: cell,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: radius,
              border: isToday
                  ? Border.all(
                      color: color.withValues(alpha: level == 4 ? 0.95 : 0.8),
                      width: 1.3,
                    )
                  : null,
              boxShadow: isToday
                  ? [
                      BoxShadow(
                        color: color.withValues(
                          alpha: level == 4 ? 0.55 : 0.28,
                        ),
                        blurRadius: cell * 0.9,
                        spreadRadius: -cell * 0.1,
                      ),
                    ]
                  : null,
            ),
            child: skipped
                ? Container(
                    width: cell * 0.46,
                    height: math.max(1.5, cell * 0.13),
                    decoration: BoxDecoration(
                      color: scheme.onSurface.withValues(alpha: 0.38),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  )
                : null,
          );
          if (v > 0 && v < 1 && level > 0) {
            final dist = (n - 1 - w) + (todayRow - d).abs();
            final s = _scale(v, dist);
            if (s != 1) box = Transform.scale(scale: s, child: box);
          }
          box = Padding(
            padding: EdgeInsets.only(bottom: d == 6 ? 0 : gap),
            child: box,
          );
          if (widget.onTapDay == null || future) return box;
          return GestureDetector(
            onTap: () => widget.onTapDay!(day),
            child: box,
          );
        }

        return SizedBox(
          height: 7 * cell + 6 * gap,
          child: AnimatedBuilder(
            animation: _anim,
            builder: (context, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(n, (w) {
                return Padding(
                  padding: EdgeInsets.only(right: w == n - 1 ? 0 : gap),
                  child: Column(
                    children: List.generate(
                      7,
                      (d) => cellFor(w, d, _anim.value),
                    ),
                  ),
                );
              }),
            ),
          ),
        );
      },
    );
  }
}
