import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../data/habit_store.dart';
import '../models/habit.dart';
import '../services/pro_service.dart';
import '../services/reminders.dart';
import '../util/dates.dart';
import 'paywall_screen.dart';
import 'theme.dart';
import '../services/sounds.dart';

const habitEmojis = [
  '✅', '💧', '🏃', '🧘', '📚', '✍️', '🥗', '😴', '💪', '🚶', '🧠', '🎯', //
  '🪥', '💊', '🌅', '📵', '🚭', '🍎', '🎸', '🎨', '💰', '🙏', '🧹', '🌿', //
  '☕', '🚴', '🏊', '📝', '🗣️', '❤️', '⏰', '🧴',
];

class EditHabitScreen extends StatefulWidget {
  const EditHabitScreen({super.key, this.habit, this.preset});

  final Habit? habit;

  /// Optional (name, emoji) to pre-fill a new habit.
  final (String, String)? preset;

  @override
  State<EditHabitScreen> createState() => _EditHabitScreenState();
}

class _EditHabitScreenState extends State<EditHabitScreen> {
  late final TextEditingController _name;
  late final TextEditingController _unit;
  late String _emoji;
  late int _color;
  late int _target;
  late Set<int> _days;

  /// 0 = specific weekdays ([_days]); otherwise "N times per week".
  late int _perWeek;
  bool get _weekly => _perWeek > 0;
  int? _reminder;

  bool get _editing => widget.habit != null;

  @override
  void initState() {
    super.initState();
    final h = widget.habit;
    _name = TextEditingController(text: h?.name ?? widget.preset?.$1 ?? '');
    _unit = TextEditingController(text: h?.unit ?? '');
    _emoji = h?.emoji ?? widget.preset?.$2 ?? '✅';
    _color =
        h?.colorIndex ??
        (context.read<HabitStore>().allHabits.length %
            AppConfig.freeColorCount);
    _target = h?.target ?? 1;
    _days = {...?h?.days};
    _perWeek = h?.weeklyTarget ?? 0;
    _reminder = h?.reminderMinutes;
  }

  @override
  void dispose() {
    _name.dispose();
    _unit.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Give your habit a name')));
      return;
    }
    final store = context.read<HabitStore>();
    // Every weekday selected is the same as "every day".
    final days = _weekly || _days.length == 7 ? <int>{} : _days;
    Habit h;
    if (_editing) {
      h = widget.habit!
        ..name = name
        ..emoji = _emoji
        ..colorIndex = _color
        ..target = _target
        ..unit = _target > 1 ? _unit.text.trim() : ''
        ..days = days
        ..weeklyTarget = _perWeek
        ..reminderMinutes = _reminder;
      store.updateHabit(h);
    } else {
      h = store.createHabit(
        name: name,
        emoji: _emoji,
        colorIndex: _color,
        target: _target,
        unit: _target > 1 ? _unit.text.trim() : '',
        days: days,
        weeklyTarget: _perWeek,
        reminderMinutes: _reminder,
      );
      Sounds.instance.play(Sfx.add);
    }
    await Reminders.instance.scheduleFor(h);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _pickReminder() async {
    final initial = _reminder ?? 20 * 60;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial ~/ 60, minute: initial % 60),
    );
    if (t == null) return;
    await Reminders.instance.requestPermission();
    setState(() => _reminder = t.hour * 60 + t.minute);
  }

  @override
  Widget build(BuildContext context) {
    final isPro = context.watch<ProService>().isPro;
    final color = habitColor(_color);
    final scheme = Theme.of(context).colorScheme;
    final label = TextStyle(
      fontWeight: FontWeight.w700,
      color: scheme.onSurface.withValues(alpha: 0.6),
      fontSize: 13,
    );

    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit habit' : 'New habit')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(_emoji, style: const TextStyle(fontSize: 28)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _name,
                    autofocus: !_editing && widget.preset == null,
                    textCapitalization: TextCapitalization.sentences,
                    maxLength: 40,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'e.g. Read 10 pages',
                      counterText: '',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text('ICON', style: label),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final e in habitEmojis)
                  GestureDetector(
                    onTap: () => setState(() => _emoji = e),
                    child: Container(
                      width: 42,
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: e == _emoji
                            ? color.withValues(alpha: 0.22)
                            : Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: e == _emoji ? color : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Text(e, style: const TextStyle(fontSize: 20)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Text('COLOR', style: label),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (var i = 0; i < habitColors.length; i++)
                  GestureDetector(
                    onTap: () async {
                      if (i >= AppConfig.freeColorCount && !isPro) {
                        await showPaywall(
                          context,
                          reason: 'Unlock all 16 colors with Pro.',
                        );
                        if (!context.mounted ||
                            !context.read<ProService>().isPro) {
                          return;
                        }
                      }
                      setState(() => _color = i);
                    },
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: habitColors[i],
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: i == _color
                              ? scheme.onSurface
                              : Colors.transparent,
                          width: 3,
                        ),
                      ),
                      child: i >= AppConfig.freeColorCount && !isPro
                          ? const Icon(
                              Icons.lock_rounded,
                              size: 15,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Text('DAILY GOAL', style: label),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _target > 1
                          ? () => setState(() => _target--)
                          : null,
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    Expanded(
                      child: Text(
                        _target == 1 ? 'Once a day' : '$_target times a day',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _target < 99
                          ? () => setState(() => _target++)
                          : null,
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
              ),
            ),
            if (_target > 1) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _unit,
                maxLength: 16,
                decoration: const InputDecoration(
                  hintText: 'Unit (optional), e.g. glasses',
                  counterText: '',
                ),
              ),
            ],
            const SizedBox(height: 24),
            Text('FREQUENCY', style: label),
            const SizedBox(height: 10),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor: color.withValues(alpha: 0.22),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              segments: const [
                ButtonSegment(value: false, label: Text('Specific days')),
                ButtonSegment(value: true, label: Text('Times per week')),
              ],
              selected: {_weekly},
              onSelectionChanged: (v) =>
                  setState(() => _perWeek = v.first ? 3 : 0),
            ),
            const SizedBox(height: 12),
            if (!_weekly) ...[
              Row(
                children: List.generate(7, (i) {
                  final wd = i + 1;
                  final on = _days.isEmpty || _days.contains(wd);
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: GestureDetector(
                        onTap: () => setState(() {
                          if (_days.isEmpty) {
                            _days = {1, 2, 3, 4, 5, 6, 7}..remove(wd);
                          } else if (_days.contains(wd)) {
                            if (_days.length > 1) _days.remove(wd);
                          } else {
                            _days.add(wd);
                          }
                          if (_days.length == 7) _days = {};
                        }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          height: 42,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: on ? color : Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            weekdayLetter[i],
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: on ? Colors.white : scheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 6),
              Text(
                _days.isEmpty
                    ? 'Every day'
                    : _days.length == 5 &&
                          !_days.contains(6) &&
                          !_days.contains(7)
                    ? 'Weekdays'
                    : (_days.toList()..sort())
                          .map((d) => weekdayShort[d - 1])
                          .join(', '),
                style: TextStyle(
                  color: scheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ] else ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: _perWeek > 1
                            ? () => setState(() => _perWeek--)
                            : null,
                        icon: const Icon(Icons.remove_rounded),
                      ),
                      Expanded(
                        child: Text(
                          _perWeek == 1
                              ? 'Once a week'
                              : '$_perWeek times a week',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _perWeek < 6
                            ? () => setState(() => _perWeek++)
                            : null,
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Any days you like. Your streak counts weeks that hit the goal.',
                style: TextStyle(
                  color: scheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ],
            const SizedBox(height: 24),
            Text('REMINDER', style: label),
            const SizedBox(height: 10),
            Card(
              child: ListTile(
                leading: const Icon(Icons.notifications_rounded),
                title: Text(
                  _reminder == null ? 'No reminder' : formatMinutes(_reminder!),
                ),
                onTap: _pickReminder,
                trailing: Switch(
                  value: _reminder != null,
                  onChanged: (v) {
                    if (v) {
                      _pickReminder();
                    } else {
                      setState(() => _reminder = null);
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(backgroundColor: color),
              child: Text(_editing ? 'Save changes' : 'Create habit'),
            ),
          ],
        ),
      ),
    );
  }
}
