import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../data/habit_store.dart';
import '../models/habit.dart';
import '../services/pro_service.dart';
import '../util/dates.dart';
import 'edit_habit_screen.dart';
import 'habit_detail_screen.dart';
import 'paywall_screen.dart';
import 'settings_screen.dart';
import 'stats_screen.dart';
import 'streak_rules.dart';
import 'widgets/habit_card.dart';
import 'widgets/milestone_celebration.dart';
import '../services/sounds.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  DateTime _day = dateOnly(DateTime.now());

  /// Milestones already celebrated this session ("id:streak:day"), so an
  /// undo + redo doesn't replay the confetti.
  final _celebrated = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Roll over to the new day if the app was left open past midnight.
    if (state == AppLifecycleState.resumed) setState(() {});
  }

  Future<void> _addHabit() async {
    final store = context.read<HabitStore>();
    final pro = context.read<ProService>();
    if (!pro.isPro && store.activeHabits.length >= AppConfig.freeHabitLimit) {
      final unlocked = await showPaywall(
        context,
        reason:
            'The free plan includes ${AppConfig.freeHabitLimit} habits. Go Pro for unlimited habits.',
      );
      if (!unlocked || !mounted) return;
    }
    if (!mounted) return;
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const EditHabitScreen()));
  }

  /// Check-in from a card. Celebrates streak milestones and, after the very
  /// first completed check-in, shows the soft paywall once.
  Future<void> _check(Habit h) async {
    final store = context.read<HabitStore>();
    final pro = context.read<ProService>();
    final rules = streakRulesOf(context, listen: false);
    final day = _day;
    final wasDone = h.isDoneOn(day);
    final before = h.currentStreak(null, rules);
    store.tap(h, day);
    final nowDone = h.isDoneOn(day);
    Sounds.instance.play(
      nowDone && !wasDone
          ? Sfx.complete
          : (wasDone && !nowDone ? Sfx.uncheck : Sfx.tap),
    );
    if (wasDone || !nowDone) return;

    final after = h.currentStreak(null, rules);
    final key = '${h.id}:$after:${dayKey(dateOnly(DateTime.now()))}';
    if (after > before &&
        streakMilestones.contains(after) &&
        _celebrated.add(key)) {
      // Let the check button's burst play first.
      await Future<void>.delayed(const Duration(milliseconds: 420));
      if (!mounted) return;
      Sounds.instance.play(Sfx.allDone);
      await showMilestoneCelebration(context, habit: h, streak: after);
    }

    if (!store.paywallSeen) {
      store.markPaywallSeen();
      if (pro.isPro) return;
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (!mounted) return;
      await showPaywall(
        context,
        reason: 'First check-in done. Protect your streak with 2 automatic freezes a month, plus unlimited habits.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<HabitStore>();
    final today = dateOnly(DateTime.now());
    if (_day.isAfter(today)) _day = today;
    final habits = store.activeHabits;
    final isToday = isSameDay(_day, today);
    final scheduled = habits
        .where((h) => h.isScheduledOn(_day) && !h.isSkippedOn(_day))
        // A weekly goal already met doesn't need today too.
        .where(
          (h) =>
              !h.isWeekly ||
              h.isDoneOn(_day) ||
              h.doneInWeekOf(_day, mondayFirst: store.weekStartsMonday) <
                  h.weeklyTarget,
        )
        .toList();
    final done = scheduled.where((h) => h.isDoneOn(_day)).length;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isToday ? 'Today' : DateFormat('EEEE').format(_day)),
            Text(
              DateFormat('d MMMM').format(_day),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Theme.of(context).colorScheme.onSurface
                    .withValues(alpha: 0.55),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Stats',
            icon: const Icon(Icons.insights_rounded),
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const StatsScreen())),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_rounded),
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addHabit,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'New habit',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: !store.loaded
          ? const SizedBox.shrink()
          : Column(
              children: [
                _DayStrip(
                  selected: _day,
                  onSelect: (d) => setState(() => _day = d),
                  completion: store.dayCompletion,
                ),
                if (scheduled.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                    child: _ProgressBar(done: done, total: scheduled.length),
                  ),
                Expanded(
                  child: habits.isEmpty
                      ? _EmptyState(onAdd: _addHabit)
                      : ReorderableListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                          buildDefaultDragHandles: false,
                          itemCount: habits.length,
                          onReorderItem: store.reorder,
                          proxyDecorator: (child, _, _) =>
                              Material(color: Colors.transparent, child: child),
                          itemBuilder: (context, i) {
                            final h = habits[i];
                            return ReorderableDelayedDragStartListener(
                              key: ValueKey(h.id),
                              index: i,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: HabitCard(
                                  habit: h,
                                  day: _day,
                                  mondayFirst: store.weekStartsMonday,
                                  onCheck: () => _check(h),
                                  onOpen: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          HabitDetailScreen(habitId: h.id),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}

class _DayStrip extends StatelessWidget {
  const _DayStrip({
    required this.selected,
    required this.onSelect,
    required this.completion,
  });

  final DateTime selected;
  final ValueChanged<DateTime> onSelect;
  final double? Function(DateTime) completion;

  @override
  Widget build(BuildContext context) {
    final today = dateOnly(DateTime.now());
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 76,
      child: Row(
        children: List.generate(7, (i) {
          final d = addDays(today, i - 6);
          final sel = isSameDay(d, selected);
          final c = completion(d);
          return Expanded(
            child: GestureDetector(
              onTap: () => onSelect(d),
              behavior: HitTestBehavior.opaque,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    DateFormat('E').format(d).substring(0, 1),
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                  const SizedBox(height: 6),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: sel ? scheme.onSurface : Colors.transparent,
                      border: Border.all(
                        color: c == null
                            ? Colors.transparent
                            : c >= 1
                            ? scheme.primary
                            : scheme.primary.withValues(alpha: 0.2 + 0.6 * c),
                        width: 2.5,
                      ),
                    ),
                    child: Text(
                      '${d.day}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: sel ? scheme.surface : scheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.done, required this.total});
  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final all = done == total;
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: total == 0 ? 0 : done / total),
              duration: const Duration(milliseconds: 300),
              builder: (_, v, _) => LinearProgressIndicator(
                value: v,
                minHeight: 8,
                backgroundColor: scheme.onSurface.withValues(alpha: 0.08),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          all ? 'All done 🎉' : '$done of $total',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🌱', style: TextStyle(fontSize: 56)),
            const SizedBox(height: 12),
            const Text(
              'Start with one small habit',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'Check it off every day and watch your grid fill up.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface
                    .withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create a habit'),
            ),
          ],
        ),
      ),
    );
  }
}
