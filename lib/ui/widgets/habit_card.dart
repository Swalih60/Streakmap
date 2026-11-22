import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/habit.dart';
import '../streak_rules.dart';
import '../theme.dart';
import 'heatmap.dart';

class HabitCard extends StatelessWidget {
  const HabitCard({
    super.key,
    required this.habit,
    required this.day,
    required this.onCheck,
    required this.onOpen,
    this.mondayFirst = true,
  });

  final Habit habit;
  final DateTime day;
  final VoidCallback onCheck;
  final VoidCallback onOpen;
  final bool mondayFirst;

  @override
  Widget build(BuildContext context) {
    final color = habitColor(habit.colorIndex);
    final scheduled = habit.isScheduledOn(day);
    final skipped = habit.isSkippedOn(day);
    final streaks = habit.streaks(null, streakRulesOf(context));
    final streak = streaks.current;
    final count = habit.countOn(day);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.55);

    final subtitle = <String>[
      if (streak > 0) '🔥 $streak ${habit.streakUnit}${streak == 1 ? '' : 's'}',
      if (habit.isWeekly)
        '${habit.doneInWeekOf(day, mondayFirst: mondayFirst)}/${habit.weeklyTarget} this week',
      if (habit.target > 1 && !skipped)
        '$count/${habit.target}${habit.unit.isEmpty ? '' : ' ${habit.unit}'}',
      if (skipped) 'Skipped',
      if (!scheduled) 'Rest day',
    ].join('  ·  ');

    return Opacity(
      opacity: scheduled && !skipped ? 1 : 0.6,
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        habit.emoji,
                        style: const TextStyle(fontSize: 22),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            habit.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (subtitle.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              style: TextStyle(fontSize: 13, color: muted),
                            ),
                          ],
                        ],
                      ),
                    ),
                    CheckButton(
                      color: color,
                      progress: habit.progressOn(day),
                      label: habit.target > 1 ? '$count' : null,
                      onTap: () {
                        final wasDone = habit.isDoneOn(day);
                        onCheck();
                        if (!wasDone && habit.isDoneOn(day)) {
                          HapticFeedback.mediumImpact();
                        } else {
                          HapticFeedback.selectionClick();
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Heatmap(
                  habit: habit,
                  mondayFirst: mondayFirst,
                  frozenDays: streaks.frozenDays,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Round check button with a progress ring for counted habits.
///
/// Presses squash it to 0.92 and spring back; a tap that completes the
/// target pops it past full size and fires a small particle burst.
class CheckButton extends StatefulWidget {
  const CheckButton({
    super.key,
    required this.color,
    required this.progress,
    required this.onTap,
    this.label,
    this.size = 46,
  });

  final Color color;
  final double progress;
  final VoidCallback onTap;
  final String? label;
  final double size;

  @override
  State<CheckButton> createState() => _CheckButtonState();
}

class _CheckButtonState extends State<CheckButton>
    with TickerProviderStateMixin {
  static const _spring = SpringDescription(
    mass: 1,
    stiffness: 400,
    damping: 22,
  );

  late final AnimationController _scale = AnimationController.unbounded(
    vsync: this,
    value: 1,
  );
  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 480),
  );
  bool _tapped = false;

  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void _springTo(double target, {double velocity = 0}) {
    if (_reduceMotion) {
      _scale.value = target;
      return;
    }
    _scale.animateWith(
      SpringSimulation(_spring, _scale.value, target, velocity),
    );
  }

  @override
  void didUpdateWidget(CheckButton old) {
    super.didUpdateWidget(old);
    // Celebrate only when *this* button's tap completed the target, not
    // when the selected day changes to one that is already done.
    if (_tapped && old.progress < 1 && widget.progress >= 1 && !_reduceMotion) {
      _springTo(1, velocity: 6);
      _burst.forward(from: 0);
    }
    _tapped = false;
  }

  @override
  void dispose() {
    _scale.dispose();
    _burst.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color;
    final size = widget.size;
    final done = widget.progress >= 1;
    return Semantics(
      button: true,
      label: done ? 'Completed. Tap to undo' : 'Mark as done',
      child: GestureDetector(
        onTapDown: (_) {
          if (!_reduceMotion) {
            _scale.animateTo(
              0.92,
              duration: const Duration(milliseconds: 80),
              curve: Curves.easeOut,
            );
          }
        },
        onTapCancel: () => _springTo(1),
        onTapUp: (_) => _springTo(1),
        onTap: () {
          _tapped = true;
          widget.onTap();
        },
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Positioned(
              left: -28,
              top: -28,
              right: -28,
              bottom: -28,
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _burst,
                  builder: (context, _) => _burst.isAnimating
                      ? CustomPaint(
                          painter: _BurstPainter(
                            t: _burst.value,
                            color: color,
                            radius: size / 2,
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _scale,
              builder: (context, child) =>
                  Transform.scale(scale: _scale.value, child: child),
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: widget.progress),
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                builder: (context, p, _) => SizedBox(
                  width: size,
                  height: size,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: size,
                        height: size,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: done ? color : color.withValues(alpha: 0.12),
                          boxShadow: done
                              ? [
                                  BoxShadow(
                                    color: color.withValues(alpha: 0.35),
                                    blurRadius: 18,
                                    spreadRadius: -4,
                                  ),
                                ]
                              : const [],
                        ),
                      ),
                      if (!done && p > 0)
                        SizedBox(
                          width: size - 4,
                          height: size - 4,
                          child: CircularProgressIndicator(
                            value: p,
                            strokeWidth: 3.5,
                            color: color,
                            backgroundColor: Colors.transparent,
                          ),
                        ),
                      if (done)
                        const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 26,
                        )
                      else if (widget.label != null)
                        Text(
                          widget.label!,
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        )
                      else
                        Icon(
                          Icons.check_rounded,
                          color: color.withValues(alpha: 0.7),
                          size: 24,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 10 dots flying out from the button's edge, shrinking and fading.
class _BurstPainter extends CustomPainter {
  _BurstPainter({required this.t, required this.color, required this.radius});
  final double t;
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final e = Curves.easeOutCubic.transform(t);
    final paint = Paint();
    const n = 10;
    for (var i = 0; i < n; i++) {
      final a = (i / n) * 2 * math.pi + 0.3;
      // Alternate long and short rays so it doesn't look like a clock face.
      final reach = (i.isEven ? 24.0 : 16.0) * e;
      final p = c + Offset(math.cos(a), math.sin(a)) * (radius + 2 + reach);
      final r = (i.isEven ? 3.0 : 2.2) * (1 - t * 0.7);
      paint.color = (i % 3 == 0 ? Colors.white : color).withValues(
        alpha: (1 - t).clamp(0.0, 1.0),
      );
      canvas.drawCircle(p, r, paint);
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.t != t || old.color != color;
}
