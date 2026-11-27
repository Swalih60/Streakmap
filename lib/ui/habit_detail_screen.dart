import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/habit_store.dart';
import '../models/habit.dart';
import '../services/pro_service.dart';
import '../services/reminders.dart';
import '../util/dates.dart';
import 'edit_habit_screen.dart';
import 'paywall_screen.dart';
import 'streak_rules.dart';
import 'theme.dart';
import 'widgets/heatmap.dart';
import '../services/sounds.dart';

class HabitDetailScreen extends StatefulWidget {
  const HabitDetailScreen({super.key, required this.habitId});
  final String habitId;

  @override
  State<HabitDetailScreen> createState() => _HabitDetailScreenState();
}

class _HabitDetailScreenState extends State<HabitDetailScreen> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  /// Day sheet from the heatmap or calendar: log, skip or clear a day.
  Future<void> _editDay(Habit h, DateTime day) async {
    final store = context.read<HabitStore>();
    final color = habitColor(h.colorIndex);
    final canSkip = h.isScheduledOn(day);
    var value = h.countOn(day);
    var skipped = h.isSkippedOn(day);
    // Simple habits apply a choice immediately; counted ones use Save.
    final result = await showModalBottomSheet<(int, bool)>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) {
          final muted = Theme.of(ctx).colorScheme.onSurface
              .withValues(alpha: 0.6);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    DateFormat('EEEE, d MMMM').format(day),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (h.target == 1) ...[
                    _DayOption(
                      icon: Icons.check_rounded,
                      label: 'Done',
                      color: color,
                      selected: value >= 1,
                      onTap: () => Navigator.pop(ctx, (1, false)),
                    ),
                    if (canSkip)
                      _DayOption(
                        icon: Icons.remove_rounded,
                        label: 'Skip this day',
                        detail: "Rest day: doesn't count, doesn't break your streak",
                        color: muted,
                        selected: skipped,
                        onTap: () => Navigator.pop(ctx, (0, true)),
                      ),
                    _DayOption(
                      icon: Icons.close_rounded,
                      label: 'Not done',
                      color: muted,
                      selected: value == 0 && !skipped,
                      onTap: () => Navigator.pop(ctx, (0, false)),
                    ),
                  ] else ...[
                    Opacity(
                      opacity: skipped ? 0.4 : 1,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton.filledTonal(
                            onPressed: value > 0 && !skipped
                                ? () => set(() => value--)
                                : null,
                            icon: const Icon(Icons.remove_rounded),
                          ),
                          SizedBox(
                            width: 120,
                            child: Text(
                              '$value / ${h.target}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton.filledTonal(
                            onPressed: skipped
                                ? null
                                : () => set(() => value++),
                            icon: const Icon(Icons.add_rounded),
                          ),
                        ],
                      ),
                    ),
                    if (canSkip) ...[
                      const SizedBox(height: 12),
                      _DayOption(
                        icon: Icons.remove_rounded,
                        label: 'Skip this day',
                        detail: "Rest day: doesn't count, doesn't break your streak",
                        color: muted,
                        selected: skipped,
                        onTap: () => set(() {
                          skipped = !skipped;
                          if (skipped) value = 0;
                        }),
                      ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, (value, skipped)),
                      child: const Text('Save'),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
    if (result == null) return;
    final (count, skip) = result;
    if (skip) {
      store.setSkipped(h, day, true);
    } else {
      if (h.skips.contains(dayKey(day))) store.setSkipped(h, day, false);
      store.setCount(h, day, count);
    }
  }

  Future<void> _menu(String action, Habit h) async {
    final store = context.read<HabitStore>();
    final nav = Navigator.of(context);
    switch (action) {
      case 'edit':
        nav.push(MaterialPageRoute(builder: (_) => EditHabitScreen(habit: h)));
      case 'archive':
        if (!context.read<ProService>().isPro) {
          await showPaywall(
            context,
            reason: 'Archive habits to keep their history with Pro.',
          );
          if (!mounted || !context.read<ProService>().isPro) return;
        }
        store.setArchived(h, true);
        await Reminders.instance.cancelFor(h);
        nav.pop();
      case 'delete':
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('Delete "${h.name}"?'),
            content: const Text(
              'This permanently removes the habit and all of its history.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text(
                  'Delete',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
        );
        if (ok == true) {
          await Reminders.instance.cancelFor(h);
          store.deleteHabit(h);
          Sounds.instance.play(Sfx.delete);
          nav.pop();
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<HabitStore>();
    final h = store.byId(widget.habitId);
    if (h == null) return const Scaffold();
    final color = habitColor(h.colorIndex);
    final scheme = Theme.of(context).colorScheme;
    final rules = streakRulesOf(context);
    final streaks = h.streaks(null, rules);
    final unit = h.isWeekly ? ' (weeks)' : '';
    final isPro = context.watch<ProService>().isPro;

    return Scaffold(
      appBar: AppBar(
        title: Text('${h.emoji}  ${h.name}', overflow: TextOverflow.ellipsis),
        actions: [
          PopupMenuButton<String>(
            onSelected: (a) => _menu(a, h),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(value: 'archive', child: Text('Archive')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Row(
            children: [
              _Stat(
                label: 'Current streak$unit',
                value: '${streaks.current}',
                icon: '🔥',
              ),
              const SizedBox(width: 10),
              _Stat(
                label: 'Best streak$unit',
                value: '${streaks.best}',
                icon: '🏆',
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _Stat(
                label: 'Last 30 days',
                value: '${(h.completionRate(30) * 100).round()}%',
                icon: '📈',
              ),
              const SizedBox(width: 10),
              _Stat(
                label: 'Total days done',
                value: '${h.totalCompletions}',
                icon: '✅',
              ),
            ],
          ),
          const SizedBox(height: 10),
          _FreezeTile(
            isPro: isPro,
            left: h.freezesLeft(null, rules),
            onUpgrade: () => showPaywall(
              context,
              reason: 'Miss a day without losing your streak: Pro forgives up to 2 missed days a month, automatically.',
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Last 6 months',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    reverse: true,
                    child: Heatmap(
                      habit: h,
                      weeks: 26,
                      cell: 13,
                      mondayFirst: store.weekStartsMonday,
                      frozenDays: streaks.frozenDays,
                      onTapDay: (d) => _editDay(h, d),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => setState(
                          () =>
                              _month = DateTime(_month.year, _month.month - 1),
                        ),
                        icon: const Icon(Icons.chevron_left_rounded),
                      ),
                      Expanded(
                        child: Text(
                          DateFormat('MMMM yyyy').format(_month),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed:
                            !_month.isBefore(
                              DateTime(
                                DateTime.now().year,
                                DateTime.now().month,
                              ),
                            )
                            ? null
                            : () => setState(
                                () => _month = DateTime(
                                  _month.year,
                                  _month.month + 1,
                                ),
                              ),
                        icon: const Icon(Icons.chevron_right_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  _MonthGrid(
                    month: _month,
                    habit: h,
                    color: color,
                    mondayFirst: store.weekStartsMonday,
                    frozenDays: streaks.frozenDays,
                    onTap: (d) => _editDay(h, d),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap a day to log or skip it',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final String icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(icon, style: const TextStyle(fontSize: 18)),
              const SizedBox(height: 6),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  color: Theme.of(context).colorScheme.onSurface
                      .withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.habit,
    required this.color,
    required this.mondayFirst,
    required this.frozenDays,
    required this.onTap,
  });

  final DateTime month;
  final Habit habit;
  final Color color;
  final bool mondayFirst;
  final Set<String> frozenDays;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    final today = dateOnly(DateTime.now());
    final first = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final lead = mondayFirst ? first.weekday - 1 : first.weekday % 7;
    final letters = mondayFirst
        ? weekdayLetter
        : [weekdayLetter[6], ...weekdayLetter.take(6)];
    final scheme = Theme.of(context).colorScheme;
    final cells = lead + daysInMonth;
    final rows = (cells / 7).ceil();

    return Column(
      children: [
        Row(
          children: letters
              .map(
                (l) => Expanded(
                  child: Center(
                    child: Text(
                      l,
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurface.withValues(alpha: 0.45),
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 6),
        for (var r = 0; r < rows; r++)
          Row(
            children: List.generate(7, (c) {
              final idx = r * 7 + c - lead + 1;
              if (idx < 1 || idx > daysInMonth) {
                return const Expanded(child: SizedBox(height: 42));
              }
              final d = DateTime(month.year, month.month, idx);
              final future = d.isAfter(today);
              final level = future ? 0 : heatLevel(habit.progressOn(d));
              final skipped = !future && habit.isSkippedOn(d);
              final frozen = level == 0 && frozenDays.contains(dayKey(d));
              return Expanded(
                child: GestureDetector(
                  onTap: future ? null : () => onTap(d),
                  child: Container(
                    height: 38,
                    margin: const EdgeInsets.all(2),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: level == 4
                          ? color
                          : level > 0
                          ? color.withValues(
                              alpha: const [0.0, 0.2, 0.34, 0.5][level],
                            )
                          : frozen
                          ? freezeColor.withValues(alpha: 0.22)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      border: isSameDay(d, today)
                          ? Border.all(color: color, width: 1.6)
                          : null,
                      boxShadow: isSameDay(d, today)
                          ? [
                              BoxShadow(
                                color: color.withValues(
                                  alpha: level == 4 ? 0.45 : 0.22,
                                ),
                                blurRadius: 12,
                                spreadRadius: -3,
                              ),
                            ]
                          : null,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$idx',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: level == 4
                                ? Colors.white
                                : future
                                ? scheme.onSurface.withValues(alpha: 0.25)
                                : habit.isScheduledOn(d) && !skipped
                                ? scheme.onSurface
                                : scheme.onSurface.withValues(alpha: 0.4),
                          ),
                        ),
                        if (skipped || frozen)
                          Container(
                            margin: const EdgeInsets.only(top: 2),
                            width: 10,
                            height: 2,
                            decoration: BoxDecoration(
                              color: frozen
                                  ? freezeColor
                                  : scheme.onSurface.withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(1),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
      ],
    );
  }
}

class _DayOption extends StatelessWidget {
  const _DayOption({
    required this.icon,
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
    this.detail,
  });

  final IconData icon;
  final String label;
  final String? detail;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected
            ? scheme.onSurface.withValues(alpha: 0.08)
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected
                ? scheme.onSurface.withValues(alpha: 0.35)
                : emptyCell(context),
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(icon, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      if (detail != null)
                        Text(
                          detail!,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: scheme.onSurface.withValues(alpha: 0.55),
                          ),
                        ),
                    ],
                  ),
                ),
                if (selected)
                  Icon(
                    Icons.radio_button_checked_rounded,
                    size: 20,
                    color: scheme.onSurface,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shows freezes left this month (Pro) or a quiet upsell (free).
class _FreezeTile extends StatelessWidget {
  const _FreezeTile({
    required this.isPro,
    required this.left,
    required this.onUpgrade,
  });
  final bool isPro;
  final int left;
  final VoidCallback onUpgrade;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurface
        .withValues(alpha: 0.6);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: isPro ? null : onUpgrade,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              const Text('❄️', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isPro
                          ? '$left of $proFreezesPerMonth streak freezes left'
                          : 'Streak freezes',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      isPro
                          ? 'Used automatically on a missed day. Resets monthly.'
                          : 'Pro forgives 2 missed days a month automatically.',
                      style: TextStyle(fontSize: 12.5, color: muted),
                    ),
                  ],
                ),
              ),
              if (isPro)
                Row(
                  children: List.generate(
                    proFreezesPerMonth,
                    (i) => Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.only(left: 4),
                      decoration: BoxDecoration(
                        color: i < left ? freezeColor : emptyCell(context),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                )
              else
                Icon(Icons.lock_rounded, size: 18, color: muted),
            ],
          ),
        ),
      ),
    );
  }
}
