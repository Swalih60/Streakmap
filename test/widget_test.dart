import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:habitgrid/data/habit_store.dart';
import 'package:habitgrid/models/habit.dart';
import 'package:habitgrid/services/pro_service.dart';
import 'package:habitgrid/ui/widgets/habit_card.dart';
import 'package:habitgrid/ui/widgets/milestone_celebration.dart';
import 'package:habitgrid/util/dates.dart';

Habit _habit({
  Set<int>? days,
  int target = 1,
  int perWeek = 0,
  DateTime? created,
}) => Habit(
  id: 'h',
  name: 'Test',
  emoji: '✅',
  colorIndex: 0,
  target: target,
  days: days,
  weeklyTarget: perWeek,
  notificationBase: 1,
  createdAt: created ?? DateTime(2026, 1, 1),
);

void main() {
  final now = DateTime(2026, 11, 21); // a Saturday

  test('streak counts back from yesterday when today is not done', () {
    final h = _habit();
    for (var i = 1; i <= 5; i++) {
      h.setCount(addDays(now, -i), 1);
    }
    expect(h.currentStreak(now), 5);
    h.setCount(now, 1);
    expect(h.currentStreak(now), 6);
  });

  test('a missed day breaks the streak; best streak remembers', () {
    final h = _habit();
    for (var i = 10; i >= 6; i--) {
      h.setCount(addDays(now, -i), 1);
    }
    h.setCount(addDays(now, -1), 1);
    expect(h.currentStreak(now), 1);
    expect(h.bestStreak(now), 5);
  });

  test('rest days do not break weekday-only streaks', () {
    final h = _habit(days: {1, 2, 3, 4, 5});
    // Mon 16 .. Fri 20 Nov 2026 done; Sat 21 is a rest day.
    for (var d = 16; d <= 20; d++) {
      h.setCount(DateTime(2026, 11, d), 1);
    }
    expect(h.currentStreak(now), 5);
  });

  test('counted habits need the full target', () {
    final h = _habit(target: 8);
    h.setCount(now, 7);
    expect(h.isDoneOn(now), isFalse);
    expect(h.progressOn(now), closeTo(7 / 8, 1e-9));
    h.setCount(now, 8);
    expect(h.isDoneOn(now), isTrue);
  });

  test('json round trip keeps everything', () {
    final h = _habit(days: {1, 3}, target: 3)..reminderMinutes = 1230;
    h.setCount(now, 2);
    final back = Habit.fromJson(h.toJson());
    expect(back.days, {1, 3});
    expect(back.target, 3);
    expect(back.reminderMinutes, 1230);
    expect(back.countOn(now), 2);
  });

  test('store saves, reloads and imports backups', () async {
    final dir = await Directory.systemTemp.createTemp('hg');
    final file = File('${dir.path}/data.json');
    final store = HabitStore(fileOverride: file);
    await store.load();
    final h = store.createHabit(name: 'Read', emoji: '📚', colorIndex: 1);
    store.tap(h, now);
    store.completeOnboarding();
    await store.save();

    final again = HabitStore(fileOverride: file);
    await again.load();
    expect(again.onboarded, isTrue);
    expect(again.activeHabits.single.name, 'Read');
    expect(again.activeHabits.single.isDoneOn(now), isTrue);

    final backup = again.exportJson();
    final fresh = HabitStore(fileOverride: File('${dir.path}/other.json'));
    await fresh.load();
    expect(await fresh.importJson(backup), 1);
    expect(() => fresh.importJson('{"app":"x"}'), throwsFormatException);
    await dir.delete(recursive: true);
  });

  group('skip days', () {
    test('a skipped day keeps the streak but does not count', () {
      final h = _habit();
      for (var i = 1; i <= 6; i++) {
        if (i == 3) continue;
        h.setCount(addDays(now, -i), 1);
      }
      h.setSkipped(addDays(now, -3), true);
      expect(h.currentStreak(now), 5);
      expect(h.isDoneOn(addDays(now, -3)), isFalse);
      expect(h.totalCompletions, 5);
      // The rate leaves the skipped day out: 5 of 5 over the last 6 days.
      expect(h.completionRate(7, now), 1.0);
    });

    test('skipping clears a partial count and checking in clears a skip', () {
      final h = _habit(target: 4);
      h.setCount(now, 2);
      h.setSkipped(now, true);
      expect(h.countOn(now), 0);
      expect(h.isSkippedOn(now), isTrue);
      h.setCount(now, 1);
      expect(h.isSkippedOn(now), isFalse);
      expect(h.skips, isEmpty);
    });

    test('skips survive JSON and old JSON without skips still loads', () {
      final h = _habit()..setSkipped(now, true);
      final back = Habit.fromJson(h.toJson());
      expect(back.isSkippedOn(now), isTrue);
      final legacy = h.toJson()
        ..remove('skips')
        ..remove('perWeek');
      final old = Habit.fromJson(legacy);
      expect(old.skips, isEmpty);
      expect(old.weeklyTarget, 0);
    });
  });

  group('streak freezes', () {
    const pro = StreakRules(freezesPerMonth: proFreezesPerMonth);

    test('Pro freezes forgive a missed day; free users lose the streak', () {
      final h = _habit(created: DateTime(2026, 11, 1));
      for (var i = 1; i <= 8; i++) {
        if (i == 4) continue; // missed 17 Nov
        h.setCount(addDays(now, -i), 1);
      }
      expect(h.currentStreak(now), 3);
      expect(h.currentStreak(now, pro), 7);
      final r = h.streaks(now, pro);
      expect(r.frozenDays, {dayKey(addDays(now, -4))});
      expect(h.freezesLeft(now, pro), 1);
    });

    test('a gap longer than the freezes left breaks the streak', () {
      final h = _habit(created: DateTime(2026, 11, 1));
      for (var i = 1; i <= 10; i++) {
        if (i >= 4 && i <= 6) continue; // 3 missed days in a row
        h.setCount(addDays(now, -i), 1);
      }
      expect(h.currentStreak(now, pro), 3);
      expect(h.streaks(now, pro).frozenDays, isEmpty);
      expect(h.freezesLeft(now, pro), 2);
    });

    test('only 2 freezes per month; they reset next month', () {
      final h = _habit(created: DateTime(2026, 10, 20));
      // Every day from 20 Oct to 20 Nov except 3 single misses in Nov.
      final missed = {
        DateTime(2026, 11, 5),
        DateTime(2026, 11, 10),
        DateTime(2026, 11, 15),
      };
      for (var d = DateTime(2026, 10, 20); d.isBefore(now); d = addDays(d, 1)) {
        if (missed.any((m) => isSameDay(m, d))) continue;
        h.setCount(d, 1);
      }
      // Third miss (15 Nov) breaks it: streak is 16..20 Nov.
      expect(h.currentStreak(now, pro), 5);
      expect(h.freezesLeft(now, pro), 0);
      // Misses on 30 Oct and 5 Nov sit in different months: both forgiven.
      final h2 = _habit(created: DateTime(2026, 10, 20));
      for (var d = DateTime(2026, 10, 20); d.isBefore(now); d = addDays(d, 1)) {
        if (isSameDay(d, DateTime(2026, 10, 30)) ||
            isSameDay(d, DateTime(2026, 11, 5))) {
          continue;
        }
        h2.setCount(d, 1);
      }
      expect(h2.currentStreak(now, pro), 30);
      expect(h2.bestStreak(now, pro), 30);
    });

    test('freezes do nothing without a streak to protect', () {
      final h = _habit(created: DateTime(2026, 11, 18));
      h.setCount(now, 1);
      expect(h.currentStreak(now, pro), 1);
      expect(h.freezesLeft(now, pro), 2);
    });
  });

  group('N times per week', () {
    const rules = StreakRules(); // Monday-first weeks

    test('week streak counts weeks that hit the goal', () {
      final h = _habit(perWeek: 3, created: DateTime(2026, 10, 26));
      // Week of 26 Oct: 3 done. 2 Nov: 4 done. 9 Nov: 2 done (miss).
      // 16 Nov: 3 done. 16-22 Nov is the current week.
      for (final d in [26, 28, 30]) {
        h.setCount(DateTime(2026, 10, d), 1);
      }
      for (final d in [2, 3, 4, 5]) {
        h.setCount(DateTime(2026, 11, d), 1);
      }
      for (final d in [10, 12]) {
        h.setCount(DateTime(2026, 11, d), 1);
      }
      for (final d in [16, 18, 20]) {
        h.setCount(DateTime(2026, 11, d), 1);
      }
      expect(h.isScheduledOn(now), isTrue);
      expect(h.currentStreak(now, rules), 1);
      expect(h.bestStreak(now, rules), 2);
      expect(h.doneInWeekOf(now), 3);
    });

    test('an unfinished current week does not break the streak', () {
      final h = _habit(perWeek: 2, created: DateTime(2026, 11, 2));
      for (final d in [2, 4, 9, 11]) {
        h.setCount(DateTime(2026, 11, d), 1);
      }
      h.setCount(DateTime(2026, 11, 17), 1); // 1 of 2 this week so far
      expect(h.currentStreak(now, rules), 2);
    });

    test('skips shrink the week goal; freezes cover a missed week', () {
      final h = _habit(perWeek: 5, created: DateTime(2026, 11, 2));
      for (var d = 2; d <= 6; d++) {
        h.setCount(DateTime(2026, 11, d), 1);
      }
      // Week of 9 Nov: 2 done, 5 skipped -> goal shrinks to 2: met.
      h.setCount(DateTime(2026, 11, 9), 1);
      h.setCount(DateTime(2026, 11, 10), 1);
      for (var d = 11; d <= 15; d++) {
        h.setSkipped(DateTime(2026, 11, d), true);
      }
      expect(h.currentStreak(now, rules), 2);
      // Week of 16 Nov is current and empty; then look from next Tuesday:
      // the 16 Nov week was missed.
      final later = DateTime(2026, 11, 24);
      expect(h.currentStreak(later, rules), 0);
      expect(
        h.currentStreak(
          later,
          const StreakRules(freezesPerMonth: proFreezesPerMonth),
        ),
        2,
      );
    });

    test('Sunday-first weeks use the user setting', () {
      final h = _habit(perWeek: 2, created: DateTime(2026, 11, 1));
      // Sun 15 + Sat 21 are in the same Sunday-first week.
      h.setCount(DateTime(2026, 11, 15), 1);
      h.setCount(DateTime(2026, 11, 21), 1);
      expect(h.currentStreak(now, const StreakRules(mondayFirst: false)), 1);
      expect(h.currentStreak(now, rules), 0);
    });

    test('weekly goal round-trips through JSON', () {
      final h = _habit(perWeek: 4);
      expect(Habit.fromJson(h.toJson()).weeklyTarget, 4);
    });
  });

  test(
    'paywallSeen persists and defaults to true for onboarded users',
    () async {
      final dir = await Directory.systemTemp.createTemp('hg');
      final file = File('${dir.path}/data.json');
      final store = HabitStore(fileOverride: file);
      await store.load();
      expect(store.paywallSeen, isFalse);
      store.markPaywallSeen();
      await store.save();
      final again = HabitStore(fileOverride: file);
      await again.load();
      expect(again.paywallSeen, isTrue);

      await file.writeAsString(
        '{"app":"habitgrid","settings":{"onboarded":true},"habits":[]}',
      );
      final legacy = HabitStore(fileOverride: file);
      await legacy.load();
      expect(legacy.paywallSeen, isTrue);
      await dir.delete(recursive: true);
    },
  );

  testWidgets('card check-in animates and milestone sheet renders', (
    tester,
  ) async {
    final store = HabitStore(
      fileOverride: File('${Directory.systemTemp.path}/hg_widget.json'),
    );
    final today = DateTime.now();
    final h = _habit(target: 2, created: addDays(today, -30));
    for (var i = 1; i <= 6; i++) {
      h.setCount(addDays(today, -i), 2);
    }
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: store),
          ChangeNotifierProvider.value(value: ProService()),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => HabitCard(
                habit: h,
                day: today,
                onCheck: () =>
                    setState(() => h.setCount(today, h.countOn(today) + 1)),
                onOpen: () {},
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('🔥 6 days  ·  0/2'), findsOneWidget);
    await tester.tap(find.byType(CheckButton));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byType(CheckButton));
    await tester.pump(const Duration(milliseconds: 200));
    expect(h.isDoneOn(today), isTrue);
    expect(find.text('🔥 7 days  ·  2/2'), findsOneWidget);
    await tester.pumpAndSettle();

    final ctx = tester.element(find.byType(HabitCard));
    showMilestoneCelebration(ctx, habit: h, streak: 7);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('7'), findsOneWidget);
    await tester.tap(find.text('Keep going'));
    await tester.pumpAndSettle();
    expect(find.text('Keep going'), findsNothing);
  });
}
