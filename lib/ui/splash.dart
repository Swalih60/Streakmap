import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Animated intro shown once per launch, right after the native splash.
/// The heatmap grid from the app icon builds itself in a diagonal wave,
/// the brightest cells glow, the name slides up, then everything zooms
/// toward the viewer and fades into the app underneath.
class SplashGate extends StatefulWidget {
  const SplashGate({super.key, required this.child});
  final Widget child;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2100),
  );
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) {
        setState(() => _done = true);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        setState(() => _done = true);
      } else {
        _c.forward();
        Future.delayed(
          const Duration(milliseconds: 620),
          () => HapticFeedback.lightImpact(),
        );
      }
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (!_done)
          AnimatedBuilder(
            animation: _c,
            builder: (context, _) => _SplashFrame(t: _c.value),
          ),
      ],
    );
  }
}

const _bg = Color(0xFF0E0F11);
const _empty = Color(0xFF2A2E34);
const _green = Color(0xFF22C55E);

/// Same staircase pattern as the app icon (0 = empty … 4 = full).
const _levels = [
  [0, 1, 0, 2, 3],
  [1, 0, 2, 3, 4],
  [0, 2, 3, 4, 4],
  [2, 1, 4, 4, 4],
  [3, 4, 4, 4, 4],
];

double _iv(double t, double a, double b, [Curve c = Curves.linear]) =>
    c.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

class _SplashFrame extends StatelessWidget {
  const _SplashFrame({required this.t});
  final double t; // 0..1 over 2.1 s

  @override
  Widget build(BuildContext context) {
    final exit = _iv(t, 0.80, 1.0, Curves.easeInCubic);
    final textIn = _iv(t, 0.42, 0.62, Curves.easeOutCubic);
    final glow = math.sin(_iv(t, 0.38, 0.78) * math.pi);
    final size = MediaQuery.sizeOf(context);
    final gridSize = math.min(size.width * 0.42, 190.0);

    return Opacity(
      opacity: 1 - exit,
      child: ColoredBox(
        color: _bg,
        child: Transform.scale(
          scale: 1 + exit * 0.35,
          child: Stack(
            children: [
              Center(
                child: SizedBox.square(
                  dimension: gridSize,
                  child: CustomPaint(
                    painter: _GridPainter(t: t, glow: glow),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: size.height / 2 + gridSize / 2 + 34,
                child: Opacity(
                  opacity: textIn,
                  child: Transform.translate(
                    offset: Offset(0, 18 * (1 - textIn)),
                    child: Column(
                      children: [
                        Text(
                          'Streakmap',
                          style: TextStyle(
                            fontFamily: 'SpaceGrotesk',
                            fontSize: 34,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: -0.5 + 3 * (1 - textIn),
                            decoration: TextDecoration.none,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Opacity(
                          opacity: _iv(t, 0.52, 0.70),
                          child: const Text(
                            'Build habits. Watch the grid fill.',
                            style: TextStyle(
                              fontFamily: 'SpaceGrotesk',
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF8C9199),
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  _GridPainter({required this.t, required this.glow});
  final double t;
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    const n = 5;
    final gap = size.width * 0.055;
    final cell = (size.width - gap * (n - 1)) / n;
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        // Diagonal wave from bottom-left, matching how a streak "grows".
        final order = (c + (n - 1 - r)) / (2 * (n - 1));
        final start = 0.04 + order * 0.30;
        final pop = _iv(t, start, start + 0.16, Curves.easeOutBack);
        if (pop <= 0) continue;
        final level = _levels[r][c];
        final fillIn = _iv(t, start + 0.08, start + 0.22, Curves.easeOut);
        final target = level == 0
            ? _empty
            : Color.lerp(
                _empty,
                _green,
                const <double>[0, .35, .55, .78, 1.0][level],
              )!;
        final color = Color.lerp(_empty, target, fillIn)!;
        final cx = c * (cell + gap) + cell / 2;
        final cy = r * (cell + gap) + cell / 2;
        final s = cell * pop;
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy), width: s, height: s),
          Radius.circular(s * 0.28),
        );
        if (level == 4 && glow > 0) {
          canvas.drawRRect(
            rect.inflate(cell * 0.12 * glow),
            Paint()
              ..color = _green.withValues(alpha: 0.45 * glow)
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, cell * 0.35),
          );
        }
        canvas.drawRRect(rect, Paint()..color = color);
      }
    }
  }

  @override
  bool shouldRepaint(_GridPainter o) => o.t != t || o.glow != glow;
}
