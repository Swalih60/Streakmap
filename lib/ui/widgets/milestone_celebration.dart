import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/habit.dart';
import '../theme.dart';

/// Celebrates a streak milestone (see [streakMilestones]) with confetti and
/// a big springy number. Dismiss by tapping the button or the scrim.
Future<void> showMilestoneCelebration(
  BuildContext context, {
  required Habit habit,
  required int streak,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss',
    barrierColor: Colors.black.withValues(alpha: 0.62),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (context, _, _) =>
        _MilestoneView(habit: habit, streak: streak),
    transitionBuilder: (context, anim, _, child) {
      final a = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: a,
        child: ScaleTransition(
          scale: Tween(begin: 0.94, end: 1.0).animate(a),
          child: child,
        ),
      );
    },
  );
}

String _message(int streak, String unit, String name) {
  final n = name.trim();
  if (unit == 'week') {
    return switch (streak) {
      7 => '7 weeks of $n in a row. This is who you are now.',
      30 => '30 weeks straight. Most people never get here.',
      100 => '100 weeks. Almost two years of showing up.',
      _ => '$streak weeks of $n. Remarkable.',
    };
  }
  return switch (streak) {
    7 => 'A full week of $n. This is where habits start to stick.',
    30 => 'A month of $n without a break. It\'s part of your day now.',
    100 => 'Triple digits. 100 days of $n.',
    365 => 'A whole year of $n. Every single square.',
    _ => '$streak days of $n in a row.',
  };
}

class _MilestoneView extends StatefulWidget {
  const _MilestoneView({required this.habit, required this.streak});
  final Habit habit;
  final int streak;

  @override
  State<_MilestoneView> createState() => _MilestoneViewState();
}

class _MilestoneViewState extends State<_MilestoneView>
    with TickerProviderStateMixin {
  late final AnimationController _confetti = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  late final AnimationController _number = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
  );
  late final List<_Piece> _pieces;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    final color = habitColor(widget.habit.colorIndex);
    final palette = [
      color,
      brand,
      freezeColor,
      const Color(0xFFFF8A3D),
      const Color(0xFFFFC24B),
      Colors.white,
    ];
    final rnd = math.Random(widget.streak * 31 + widget.habit.id.hashCode);
    _pieces = List.generate(90, (i) {
      // Fire mostly upwards in a wide fan, then let gravity take over.
      final angle = -math.pi / 2 + (rnd.nextDouble() - 0.5) * math.pi * 0.95;
      final speed = 0.55 + rnd.nextDouble() * 0.75;
      return _Piece(
        vx: math.cos(angle) * speed * 0.8,
        vy: math.sin(angle) * speed,
        spin: (rnd.nextDouble() - 0.5) * 14,
        phase: rnd.nextDouble() * math.pi * 2,
        w: 5 + rnd.nextDouble() * 5,
        h: 3 + rnd.nextDouble() * 3,
        circle: i % 5 == 0,
        color: palette[i % palette.length],
      );
    });
    _haptics();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _number.value = 1;
    } else if (!_number.isAnimating && _number.value == 0) {
      _confetti.forward();
      _number.forward();
    }
  }

  Future<void> _haptics() async {
    HapticFeedback.heavyImpact();
    for (var i = 0; i < 3; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 80));
      if (!mounted) return;
      HapticFeedback.selectionClick();
    }
  }

  @override
  void dispose() {
    _confetti.dispose();
    _number.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final habit = widget.habit;
    final color = habitColor(habit.colorIndex);
    final scheme = Theme.of(context).colorScheme;
    final unit = habit.streakUnit;

    return Stack(
      children: [
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Material(
              color: Theme.of(context).cardColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
                side: BorderSide(color: color.withValues(alpha: 0.35)),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(habit.emoji, style: const TextStyle(fontSize: 34)),
                    const SizedBox(height: 4),
                    AnimatedBuilder(
                      animation: _number,
                      builder: (context, child) => Transform.scale(
                        scale: Curves.elasticOut.transform(_number.value),
                        child: child,
                      ),
                      child: ShaderMask(
                        shaderCallback: (r) => const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFFFFC24B), Color(0xFFFF8A3D)],
                        ).createShader(r),
                        child: Text(
                          '${widget.streak}',
                          style: const TextStyle(
                            fontSize: 84,
                            height: 1.05,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -3,
                            color: Colors.white,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                    Text(
                      '🔥 $unit streak',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _message(widget.streak, unit, habit.name),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.35,
                        color: scheme.onSurface.withValues(alpha: 0.65),
                      ),
                    ),
                    const SizedBox(height: 22),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: color),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Keep going'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (!_reduceMotion)
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _confetti,
                  builder: (context, _) => CustomPaint(
                    painter: _ConfettiPainter(_pieces, _confetti.value),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Piece {
  _Piece({
    required this.vx,
    required this.vy,
    required this.spin,
    required this.phase,
    required this.w,
    required this.h,
    required this.circle,
    required this.color,
  });

  /// Initial velocity in screen heights per second.
  final double vx, vy;
  final double spin, phase, w, h;
  final bool circle;
  final Color color;
}

/// Confetti fired from just above the card's centre. Positions are a pure
/// function of time, so the painter holds no state.
class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.pieces, this.t);
  final List<_Piece> pieces;
  final double t;

  static const _seconds = 2.4;
  static const _gravity = 1.5; // screen heights / s²
  static const _drag = 0.55;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final s = t * _seconds;
    final origin = Offset(size.width / 2, size.height * 0.36);
    final opacity = t < 0.72 ? 1.0 : (1 - (t - 0.72) / 0.28);
    // Velocity decays with drag; integrate analytically.
    final travel = (1 - math.exp(-_drag * s * 3)) / (_drag * 3);
    final paint = Paint();
    for (final p in pieces) {
      final x =
          origin.dx +
          p.vx * size.height * travel +
          math.sin(s * 5 + p.phase) * 10 * t;
      final y =
          origin.dy +
          p.vy * size.height * travel +
          0.5 * _gravity * size.height * s * s * 0.35;
      paint.color = p.color.withValues(alpha: opacity.clamp(0.0, 1.0));
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.phase + p.spin * s);
      if (p.circle) {
        canvas.drawCircle(Offset.zero, p.h * 0.7, paint);
      } else {
        // Fake 3D flutter by squashing the width over time.
        final flutter = math.cos(s * 8 + p.phase).abs() * 0.7 + 0.3;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.w * flutter,
              height: p.h,
            ),
            const Radius.circular(1.2),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
