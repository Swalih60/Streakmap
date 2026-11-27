import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/habit_store.dart';
import '../services/pro_service.dart';
import '../util/dates.dart';
import 'paywall_screen.dart';
import 'streak_rules.dart';
import 'theme.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<HabitStore>();
    final isPro = context.watch<ProService>().isPro;
    final habits = store.activeHabits;
    final today = dateOnly(DateTime.now());
    final scheme = Theme.of(context).colorScheme;

    // Last 7 days overall completion (free).
    double avg(int n) {
      var sum = 0.0, cnt = 0;
      for (var i = 0; i < n; i++) {
        final d = addDays(today, -i);
        final c = store.dayCompletion(d);
        if (c == null) continue;
        if (i == 0 && c < 1) continue; // today still in progress
        sum += c;
        cnt++;
      }
      return cnt == 0 ? 0 : sum / cnt;
    }

    final rules = streakRulesOf(context);
    final bestStreak = habits.isEmpty
        ? 0
        : habits
              .map((h) => h.bestStreak(null, rules))
              .reduce((a, b) => a > b ? a : b);
    final totalDone = habits.fold<int>(0, (s, h) => s + h.totalCompletions);

    // Pro: weekday breakdown over last 12 weeks.
    final weekday = List<double>.filled(7, 0);
    final weekdayN = List<int>.filled(7, 0);
    for (var i = 1; i <= 84; i++) {
      final d = addDays(today, -i);
      final c = store.dayCompletion(d);
      if (c == null) continue;
      weekday[d.weekday - 1] += c;
      weekdayN[d.weekday - 1]++;
    }
    final weekdayRate = List.generate(
      7,
      (i) => weekdayN[i] == 0 ? 0.0 : weekday[i] / weekdayN[i],
    );

    final last30 = List.generate(30, (i) {
      final d = addDays(today, i - 29);
      return store.dayCompletion(d) ?? 0.0;
    });

    final ranked = [...habits]
      ..sort((a, b) => b.completionRate(30).compareTo(a.completionRate(30)));

    final proSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Section(
          title: 'Last 30 days',
          child: last30.every((v) => v == 0)
              ? const _EmptyHint()
              : _Bars(values: last30, height: 110, color: scheme.primary),
        ),
        const SizedBox(height: 12),
        _Section(
          title: 'Your strongest days',
          child: Column(
            children: [
              weekdayRate.every((v) => v == 0)
                  ? const _EmptyHint()
                  : _Bars(
                      values: weekdayRate,
                      height: 90,
                      color: scheme.primary,
                    ),
              if (!weekdayRate.every((v) => v == 0)) ...[
                const SizedBox(height: 6),
                Row(
                  children: weekdayShort
                      .map(
                        (d) => Expanded(
                          child: Center(
                            child: Text(
                              d,
                              style: TextStyle(
                                fontSize: 11,
                                color: scheme.onSurface.withValues(alpha: 0.55),
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        _Section(
          title: 'Habit ranking · 30 days',
          child: Column(
            children: [
              if (ranked.isEmpty) const Text('No habits yet'),
              for (final h in ranked)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Text(h.emoji, style: const TextStyle(fontSize: 18)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              h.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: h.completionRate(30),
                                minHeight: 6,
                                color: habitColor(h.colorIndex),
                                backgroundColor: emptyCell(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${(h.completionRate(30) * 100).round()}%',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Stats')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Row(
            children: [
              _Tile(value: '${(avg(7) * 100).round()}%', label: 'Last 7 days'),
              const SizedBox(width: 10),
              _Tile(value: '$bestStreak', label: 'Best streak'),
              const SizedBox(width: 10),
              _Tile(value: '$totalDone', label: 'Days done'),
            ],
          ),
          const SizedBox(height: 12),
          if (isPro)
            proSection
          else
            GestureDetector(
              onTap: () => showPaywall(
                context,
                reason: 'See trends, best days and habit rankings with Pro.',
              ),
              child: Stack(
                children: [
                  ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                    child: IgnorePointer(child: proSection),
                  ),
                  Positioned.fill(
                    child: Center(
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 16,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.lock_rounded),
                              const SizedBox(height: 6),
                              const Text(
                                'Advanced stats are Pro',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Tap to unlock',
                                style: TextStyle(color: scheme.primary),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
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

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    ),
  );
}

class _Bars extends StatelessWidget {
  const _Bars({
    required this.values,
    required this.height,
    required this.color,
  });
  final List<double> values;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: values
            .map(
              (v) => Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Container(
                    height: 4 + (height - 4) * v.clamp(0.0, 1.0),
                    decoration: BoxDecoration(
                      color: v > 0 ? color : emptyCell(context),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

/// Shown instead of an empty chart before there is any history.
class _EmptyHint extends StatelessWidget {
  const _EmptyHint();

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurface
        .withValues(alpha: 0.55);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Row(
        children: [
          const Text('🌱', style: TextStyle(fontSize: 26)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Check in for a few days and your trends will grow here.',
              style: TextStyle(color: muted, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}
