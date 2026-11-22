import 'dart:math';

import '../util/dates.dart';

/// Inputs to streak maths that live outside the habit itself.
class StreakRules {
  const StreakRules({this.freezesPerMonth = 0, this.mondayFirst = true});

  /// Automatic streak freezes per calendar month (Pro: 2, free: 0). A freeze
  /// forgives one missed scheduled day (or one missed week for weekly goals).
  final int freezesPerMonth;

  /// Week boundaries for "N times per week" habits.
  final bool mondayFirst;
}

/// Pro users get this many automatic freezes each month.
const proFreezesPerMonth = 2;

/// Streak lengths that trigger a celebration.
const streakMilestones = [7, 30, 100, 365];

class StreakResult {
  const StreakResult(
    this.current,
    this.best,
    this.frozenDays,
    this.freezesUsedByMonth,
  );
  final int current;
  final int best;

  /// Day keys of missed days that a freeze forgave (daily habits only).
  final Set<String> frozenDays;

  /// (year * 12 + month - 1) -> freezes used in that month.
  final Map<int, int> freezesUsedByMonth;
}

enum _Status { done, missed, neutral }

class _Unit {
  _Unit(this.status, this.monthKey, [this.dayKey]);
  final _Status status;
  final int monthKey;
  final String? dayKey;
}

int _monthKey(DateTime d) => d.year * 12 + d.month - 1;

class Habit {
  Habit({
    required this.id,
    required this.name,
    required this.emoji,
    required this.colorIndex,
    required this.createdAt,
    required this.notificationBase,
    this.target = 1,
    this.unit = '',
    Set<int>? days,
    this.weeklyTarget = 0,
    this.reminderMinutes,
    this.archived = false,
    this.order = 0,
    Map<String, int>? completions,
    Set<String>? skips,
  }) : days = days ?? <int>{},
       completions = completions ?? <String, int>{},
       skips = skips ?? <String>{};

  final String id;
  String name;
  String emoji;
  int colorIndex;

  /// How many times per day counts as "done" (1 = simple check).
  int target;

  /// Optional unit label for counted habits, e.g. "glasses".
  String unit;

  /// Scheduled weekdays (DateTime.monday..DateTime.sunday). Empty = every day.
  /// Ignored when [weeklyTarget] is set.
  Set<int> days;

  /// "N times per week" goal. 0 = use [days] (specific weekdays) instead.
  /// When set, any day can be checked in and the streak counts weeks.
  int weeklyTarget;

  /// Reminder time as minutes after midnight, or null for no reminder.
  int? reminderMinutes;

  bool archived;
  int order;
  final DateTime createdAt;

  /// Base id for this habit's local notifications (base*10 + weekday).
  final int notificationBase;

  /// dayKey -> count logged that day.
  final Map<String, int> completions;

  /// Day keys the user marked as skipped / rest days. A skipped day neither
  /// counts as done nor breaks the streak.
  final Set<String> skips;

  bool get isWeekly => weeklyTarget > 0;

  /// "day" or "week": the unit of [currentStreak].
  String get streakUnit => isWeekly ? 'week' : 'day';

  bool isScheduledOn(DateTime day) =>
      isWeekly || days.isEmpty || days.contains(day.weekday);

  int countOn(DateTime day) => completions[dayKey(day)] ?? 0;

  bool isDoneOn(DateTime day) => countOn(day) >= target;

  bool isSkippedOn(DateTime day) =>
      !isDoneOn(day) && skips.contains(dayKey(day));

  /// 0..1 fraction of the daily target reached.
  double progressOn(DateTime day) => (countOn(day) / target).clamp(0.0, 1.0);

  void setCount(DateTime day, int count) {
    final k = dayKey(day);
    if (count <= 0) {
      completions.remove(k);
    } else {
      completions[k] = count;
      skips.remove(k);
    }
  }

  /// Marks [day] as skipped (clearing any partial count) or un-skips it.
  void setSkipped(DateTime day, bool skipped) {
    final k = dayKey(day);
    if (skipped) {
      skips.add(k);
      completions.remove(k);
    } else {
      skips.remove(k);
    }
  }

  // ---- Streaks ----

  /// Builds the timeline of streak units (days, or weeks for weekly goals)
  /// from the first day up to [end].
  List<_Unit> _units(DateTime end, StreakRules rules) {
    final start = dateOnly(firstDay);
    final units = <_Unit>[];
    if (end.isBefore(start)) return units;
    if (!isWeekly) {
      for (var d = start; !d.isAfter(end); d = addDays(d, 1)) {
        if (!isScheduledOn(d)) continue;
        final _Status s;
        if (isDoneOn(d)) {
          s = _Status.done;
        } else if (isSkippedOn(d) || isSameDay(d, end)) {
          // Skipped days are neutral; an unfinished today is still pending.
          s = _Status.neutral;
        } else {
          s = _Status.missed;
        }
        units.add(_Unit(s, _monthKey(d), dayKey(d)));
      }
      return units;
    }
    for (
      var ws = startOfWeek(start, mondayFirst: rules.mondayFirst);
      !ws.isAfter(end);
      ws = addDays(ws, 7)
    ) {
      final we = addDays(ws, 6);
      var available = 0, done = 0;
      for (var i = 0; i < 7; i++) {
        final d = addDays(ws, i);
        if (d.isBefore(start)) continue;
        if (isDoneOn(d) && !d.isAfter(end)) {
          done++;
          available++;
        } else if (!skips.contains(dayKey(d))) {
          available++;
        }
      }
      final required = min(weeklyTarget, available);
      final _Status s;
      if (required <= 0) {
        s = _Status.neutral;
      } else if (done >= required) {
        s = _Status.done;
      } else if (!we.isBefore(end)) {
        s = _Status.neutral; // current week still in progress
      } else {
        s = _Status.missed;
      }
      units.add(_Unit(s, _monthKey(we.isAfter(end) ? end : we)));
    }
    return units;
  }

  /// Walks the whole history once. A run of missed units is forgiven only
  /// if there is a streak to protect and the freezes left in each affected
  /// month cover the whole gap; otherwise the streak resets.
  StreakResult streaks([
    DateTime? now,
    StreakRules rules = const StreakRules(),
  ]) {
    final end = dateOnly(now ?? DateTime.now());
    final units = _units(end, rules);
    final used = <int, int>{};
    final frozen = <String>{};
    var run = 0, best = 0, i = 0;
    while (i < units.length) {
      final u = units[i];
      if (u.status == _Status.done) {
        run++;
        if (run > best) best = run;
        i++;
        continue;
      }
      if (u.status == _Status.neutral) {
        i++;
        continue;
      }
      // Collect the gap: consecutive missed units (neutral ones in between
      // don't end the gap).
      final gap = <_Unit>[];
      var j = i;
      while (j < units.length && units[j].status != _Status.done) {
        if (units[j].status == _Status.missed) gap.add(units[j]);
        j++;
      }
      var fits = run > 0 && rules.freezesPerMonth > 0;
      if (fits) {
        final need = <int, int>{};
        for (final g in gap) {
          need[g.monthKey] = (need[g.monthKey] ?? 0) + 1;
        }
        fits = need.entries.every(
          (e) => (used[e.key] ?? 0) + e.value <= rules.freezesPerMonth,
        );
        if (fits) {
          need.forEach((k, v) => used[k] = (used[k] ?? 0) + v);
          for (final g in gap) {
            if (g.dayKey != null) frozen.add(g.dayKey!);
          }
        }
      }
      if (!fits) run = 0;
      i = j;
    }
    return StreakResult(run, best, frozen, used);
  }

  /// Current streak of consecutive scheduled days (or weeks) completed.
  /// An unfinished today (or this week) does not break the streak.
  int currentStreak([DateTime? now, StreakRules rules = const StreakRules()]) =>
      streaks(now, rules).current;

  int bestStreak([DateTime? now, StreakRules rules = const StreakRules()]) =>
      streaks(now, rules).best;

  /// Freezes still available in the month of [now].
  int freezesLeft([DateTime? now, StreakRules rules = const StreakRules()]) {
    if (rules.freezesPerMonth <= 0) return 0;
    final n = dateOnly(now ?? DateTime.now());
    final used = streaks(n, rules).freezesUsedByMonth[_monthKey(n)] ?? 0;
    return max(0, rules.freezesPerMonth - used);
  }

  /// Done days in the week containing [day].
  int doneInWeekOf(DateTime day, {bool mondayFirst = true}) {
    final ws = startOfWeek(day, mondayFirst: mondayFirst);
    var n = 0;
    for (var i = 0; i < 7; i++) {
      if (isDoneOn(addDays(ws, i))) n++;
    }
    return n;
  }

  /// The earliest of creation date and first logged completion.
  DateTime get firstDay {
    var first = dateOnly(createdAt);
    for (final k in completions.keys) {
      final d = parseDayKey(k);
      if (d != null && d.isBefore(first)) first = d;
    }
    return first;
  }

  int get totalCompletions =>
      completions.values.where((c) => c >= target).length;

  /// Completion rate over the last [n] days (scheduled, non-skipped days
  /// only, today excluded unless already done). Weekly goals compare done
  /// days with the pro-rated weekly target.
  double completionRate(int n, [DateTime? now]) {
    final today = dateOnly(now ?? DateTime.now());
    final start = dateOnly(firstDay);
    var scheduled = 0, done = 0;
    for (var i = 0; i < n; i++) {
      final d = addDays(today, -i);
      if (d.isBefore(start)) break;
      if (!isScheduledOn(d) || isSkippedOn(d)) continue;
      if (i == 0 && !isDoneOn(d)) continue;
      scheduled++;
      if (isDoneOn(d)) done++;
    }
    if (scheduled == 0) return 0;
    if (isWeekly) {
      final expected = weeklyTarget * scheduled / 7;
      return expected <= 0 ? 0 : (done / expected).clamp(0.0, 1.0);
    }
    return done / scheduled;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'emoji': emoji,
    'color': colorIndex,
    'target': target,
    'unit': unit,
    'days': days.toList()..sort(),
    'perWeek': weeklyTarget,
    'reminder': reminderMinutes,
    'archived': archived,
    'order': order,
    'createdAt': dayKey(createdAt),
    'nbase': notificationBase,
    'completions': completions,
    'skips': skips.toList()..sort(),
  };

  factory Habit.fromJson(Map<String, dynamic> j) => Habit(
    id: j['id'] as String,
    name: j['name'] as String? ?? 'Habit',
    emoji: j['emoji'] as String? ?? '✅',
    colorIndex: (j['color'] as num?)?.toInt() ?? 0,
    target: ((j['target'] as num?)?.toInt() ?? 1).clamp(1, 999),
    unit: j['unit'] as String? ?? '',
    days: ((j['days'] as List?) ?? const [])
        .map((e) => (e as num).toInt())
        .where((d) => d >= 1 && d <= 7)
        .toSet(),
    weeklyTarget: ((j['perWeek'] as num?)?.toInt() ?? 0).clamp(0, 7),
    reminderMinutes: (j['reminder'] as num?)?.toInt(),
    archived: j['archived'] as bool? ?? false,
    order: (j['order'] as num?)?.toInt() ?? 0,
    createdAt:
        parseDayKey(j['createdAt'] as String? ?? '') ??
        dateOnly(DateTime.now()),
    notificationBase: (j['nbase'] as num?)?.toInt() ?? 1,
    completions: ((j['completions'] as Map?) ?? const {}).map(
      (k, v) => MapEntry(k as String, (v as num).toInt()),
    ),
    skips: ((j['skips'] as List?) ?? const [])
        .whereType<String>()
        .where((k) => parseDayKey(k) != null)
        .toSet(),
  );
}
