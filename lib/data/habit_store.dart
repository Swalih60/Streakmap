import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/habit.dart';
import '../util/dates.dart';

enum AppThemeMode { system, light, dark }

/// Holds all app data and persists it to a local JSON file.
/// Nothing ever leaves the device unless the user exports a backup.
class HabitStore extends ChangeNotifier {
  HabitStore({this.fileOverride});

  /// For tests: write to this file instead of the documents directory.
  final File? fileOverride;

  static const schemaVersion = 1;

  final List<Habit> _habits = [];
  bool onboarded = false;
  AppThemeMode themeMode = AppThemeMode.system;
  bool weekStartsMonday = true;
  bool soundsOn = true;

  /// True once the soft paywall has been shown (after the first check-in).
  bool paywallSeen = false;
  bool loaded = false;
  int _nextNotificationBase = 1;

  List<Habit> get allHabits => List.unmodifiable(_habits);

  List<Habit> get activeHabits =>
      _habits.where((h) => !h.archived).toList()
        ..sort((a, b) => a.order.compareTo(b.order));

  List<Habit> get archivedHabits => _habits.where((h) => h.archived).toList();

  Habit? byId(String id) {
    for (final h in _habits) {
      if (h.id == id) return h;
    }
    return null;
  }

  Future<File> _file() async {
    if (fileOverride != null) return fileOverride!;
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/habitgrid.json');
  }

  Future<void> load() async {
    try {
      final f = await _file();
      if (await f.exists()) {
        _applyJson(jsonDecode(await f.readAsString()) as Map<String, dynamic>);
      } else {
        // Fall back to the last good copy if the main file went missing.
        final bak = File('${f.path}.bak');
        if (await bak.exists()) {
          _applyJson(
            jsonDecode(await bak.readAsString()) as Map<String, dynamic>,
          );
        }
      }
    } catch (e) {
      debugPrint('HabitStore load failed: $e');
    }
    loaded = true;
    notifyListeners();
  }

  void _applyJson(Map<String, dynamic> j) {
    _habits
      ..clear()
      ..addAll(
        ((j['habits'] as List?) ?? const []).map(
          (e) => Habit.fromJson(Map<String, dynamic>.from(e as Map)),
        ),
      );
    final s = Map<String, dynamic>.from((j['settings'] as Map?) ?? const {});
    onboarded = s['onboarded'] as bool? ?? onboarded;
    themeMode = AppThemeMode.values.firstWhere(
      (m) => m.name == s['theme'],
      orElse: () => AppThemeMode.system,
    );
    weekStartsMonday = s['mondayFirst'] as bool? ?? true;
    soundsOn = s['sounds'] as bool? ?? true;
    // Users who onboarded before this setting existed saw the paywall at the
    // end of onboarding already.
    paywallSeen = s['paywallSeen'] as bool? ?? onboarded;
    _nextNotificationBase =
        _habits.fold<int>(0, (m, h) => max(m, h.notificationBase)) + 1;
  }

  Map<String, dynamic> toJson() => {
    'app': 'habitgrid',
    'version': schemaVersion,
    'exportedAt': DateTime.now().toIso8601String(),
    'settings': {
      'onboarded': onboarded,
      'theme': themeMode.name,
      'mondayFirst': weekStartsMonday,
      'sounds': soundsOn,
      'paywallSeen': paywallSeen,
    },
    'habits': _habits.map((h) => h.toJson()).toList(),
  };

  Future<void>? _pendingSave;
  bool _dirty = false;

  /// Atomic save: write temp file, keep previous as .bak, then rename.
  Future<void> save() async {
    _dirty = true;
    if (_pendingSave != null) return _pendingSave;
    _pendingSave = () async {
      while (_dirty) {
        _dirty = false;
        try {
          final f = await _file();
          final tmp = File('${f.path}.tmp');
          await tmp.writeAsString(jsonEncode(toJson()), flush: true);
          if (await f.exists()) await f.copy('${f.path}.bak');
          await tmp.rename(f.path);
        } catch (e) {
          debugPrint('HabitStore save failed: $e');
        }
      }
    }();
    await _pendingSave;
    _pendingSave = null;
  }

  void _changed() {
    notifyListeners();
    save();
  }

  // ---- Habits ----

  Habit createHabit({
    required String name,
    required String emoji,
    required int colorIndex,
    int target = 1,
    String unit = '',
    Set<int>? days,
    int weeklyTarget = 0,
    int? reminderMinutes,
  }) {
    final h = Habit(
      id: '${DateTime.now().microsecondsSinceEpoch}${Random().nextInt(9999)}',
      name: name,
      emoji: emoji,
      colorIndex: colorIndex,
      target: target,
      unit: unit,
      days: days,
      weeklyTarget: weeklyTarget,
      reminderMinutes: reminderMinutes,
      createdAt: dateOnly(DateTime.now()),
      notificationBase: _nextNotificationBase++,
      order: _habits.isEmpty ? 0 : _habits.map((h) => h.order).reduce(max) + 1,
    );
    _habits.add(h);
    _changed();
    return h;
  }

  void updateHabit(Habit h) => _changed();

  void deleteHabit(Habit h) {
    _habits.removeWhere((x) => x.id == h.id);
    _changed();
  }

  void setArchived(Habit h, bool archived) {
    h.archived = archived;
    _changed();
  }

  /// [newIndex] is already adjusted for the removed item (onReorderItem).
  void reorder(int oldIndex, int newIndex) {
    final list = activeHabits;
    final moved = list.removeAt(oldIndex);
    list.insert(newIndex, moved);
    for (var i = 0; i < list.length; i++) {
      list[i].order = i;
    }
    _changed();
  }

  /// Tap on a habit: simple habits toggle, counted habits step up and wrap
  /// back to zero after the target is reached.
  void tap(Habit h, DateTime day) {
    final c = h.countOn(day);
    if (h.target == 1) {
      h.setCount(day, c >= 1 ? 0 : 1);
    } else {
      h.setCount(day, c >= h.target ? 0 : c + 1);
    }
    _changed();
  }

  void setCount(Habit h, DateTime day, int count) {
    h.setCount(day, count);
    _changed();
  }

  void setSkipped(Habit h, DateTime day, bool skipped) {
    h.setSkipped(day, skipped);
    _changed();
  }

  // ---- Settings ----

  void completeOnboarding() {
    onboarded = true;
    _changed();
  }

  void markPaywallSeen() {
    if (paywallSeen) return;
    paywallSeen = true;
    _changed();
  }

  void setThemeMode(AppThemeMode m) {
    themeMode = m;
    _changed();
  }

  void setSoundsOn(bool v) {
    soundsOn = v;
    _changed();
  }

  void setWeekStartsMonday(bool v) {
    weekStartsMonday = v;
    _changed();
  }

  // ---- Backup ----

  String exportJson() => const JsonEncoder.withIndent(' ').convert(toJson());

  /// Replaces all data with a backup. Throws [FormatException] if invalid.
  Future<int> importJson(String text) async {
    final decoded = jsonDecode(text);
    if (decoded is! Map || decoded['app'] != 'habitgrid') {
      throw const FormatException('This file is not a Streakmap backup.');
    }
    final wasOnboarded = onboarded;
    final sawPaywall = paywallSeen;
    _applyJson(Map<String, dynamic>.from(decoded));
    onboarded = wasOnboarded || onboarded;
    paywallSeen = sawPaywall || paywallSeen;
    _changed();
    return _habits.length;
  }

  // ---- Aggregate stats ----

  /// Fraction of scheduled habit-days completed on [day] (null if none).
  double? dayCompletion(DateTime day) {
    var scheduled = 0, done = 0;
    for (final h in activeHabits) {
      if (day.isBefore(dateOnly(h.firstDay))) continue;
      if (!h.isScheduledOn(day) || h.isSkippedOn(day)) continue;
      scheduled++;
      if (h.isDoneOn(day)) done++;
    }
    return scheduled == 0 ? null : done / scheduled;
  }
}
