import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/habit_store.dart';
import '../models/habit.dart';
import '../services/pro_service.dart';

/// Streak rules for the current user: Pro gets automatic monthly freezes,
/// and weekly goals follow the user's week-start setting.
StreakRules streakRulesOf(BuildContext context, {bool listen = true}) {
  final isPro = Provider.of<ProService>(context, listen: listen).isPro;
  final mondayFirst = Provider.of<HabitStore>(
    context,
    listen: listen,
  ).weekStartsMonday;
  return StreakRules(
    freezesPerMonth: isPro ? proFreezesPerMonth : 0,
    mondayFirst: mondayFirst,
  );
}
