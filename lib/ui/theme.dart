import 'package:material_ui/material_ui.dart';

/// Habit colours. The first [AppConfig.freeColorCount] are free.
const habitColors = <Color>[
  Color(0xFF22C55E), // green
  Color(0xFF3B82F6), // blue
  Color(0xFFF97316), // orange
  Color(0xFFEC4899), // pink
  Color(0xFF8B5CF6), // violet
  Color(0xFFEAB308), // yellow
  Color(0xFF14B8A6), // teal
  Color(0xFFEF4444), // red
  Color(0xFF06B6D4), // cyan
  Color(0xFFA855F7), // purple
  Color(0xFF84CC16), // lime
  Color(0xFFF43F5E), // rose
  Color(0xFF0EA5E9), // sky
  Color(0xFFD97706), // amber
  Color(0xFF6366F1), // indigo
  Color(0xFF78716C), // stone
];

Color habitColor(int i) => habitColors[i.clamp(0, habitColors.length - 1)];

const brand = Color(0xFF22C55E);

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: brand,
    brightness: b,
    surface: dark ? const Color(0xFF0E0F11) : const Color(0xFFF7F6F3),
  );
  final card = dark ? const Color(0xFF17191C) : Colors.white;
  return ThemeData(
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: ZoomFadeTransitions(),
        TargetPlatform.iOS: ZoomFadeTransitions(),
      },
    ),
    fontFamily: 'SpaceGrotesk',
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    cardColor: card,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'SpaceGrotesk',
        fontSize: 22,
        fontWeight: FontWeight.w800,
        color: scheme.onSurface,
        letterSpacing: -0.4,
      ),
    ),
    cardTheme: CardThemeData(
      color: card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: dark ? const Color(0xFF24272B) : const Color(0xFFE9E7E2),
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: card,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    ),
  );
}

/// Empty-cell colour for heatmaps.
Color emptyCell(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF24272B)
    : const Color(0xFFECEAE5);

/// Icy blue used for days forgiven by a streak freeze.
const freezeColor = Color(0xFF7DD3FC);

/// Discrete heatmap intensity (GitHub style): 3 partial steps plus "done".
/// Returns 0 for nothing logged, 1..3 for partial progress, 4 for done.
int heatLevel(double progress) {
  if (progress <= 0) return 0;
  if (progress >= 1) return 4;
  if (progress < 1 / 3) return 1;
  if (progress < 2 / 3) return 2;
  return 3;
}

/// Cell fill for a heat level, blending from the empty cell to [color].
Color heatColor(int level, Color empty, Color color) => switch (level) {
  0 => empty,
  1 => Color.lerp(empty, color, 0.3)!,
  2 => Color.lerp(empty, color, 0.5)!,
  3 => Color.lerp(empty, color, 0.72)!,
  _ => color,
};

/// Premium page transition: the new screen fades in while scaling up from
/// 94%, and the screen underneath gently recedes. Same on Android and iOS.
class ZoomFadeTransitions extends PageTransitionsBuilder {
  const ZoomFadeTransitions();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 380);

  @override
  Widget buildTransitions<R>(
    PageRoute<R> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final inCurve = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final outCurve = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeOutCubic,
    );
    return FadeTransition(
      opacity: Tween<double>(begin: 1, end: 0.6).animate(outCurve),
      child: ScaleTransition(
        scale: Tween<double>(begin: 1, end: 0.96).animate(outCurve),
        child: FadeTransition(
          opacity: inCurve,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1).animate(inCurve),
            child: child,
          ),
        ),
      ),
    );
  }
}
