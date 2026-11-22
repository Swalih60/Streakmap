import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../data/habit_store.dart';
import '../services/reminders.dart';
import 'theme.dart';

const _starters = <(String, String, int)>[
  // (name, emoji, daily target)
  ('Drink water', '💧', 8),
  ('Read 10 pages', '📚', 1),
  ('Exercise', '💪', 1),
  ('Meditate', '🧘', 1),
  ('Walk 10k steps', '🚶', 1),
  ('Sleep before 11', '😴', 1),
  ('No phone in bed', '📵', 1),
  ('Journal', '✍️', 1),
  ('Eat a fruit', '🍎', 1),
  ('Learn something', '🧠', 1),
];

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pager = PageController();
  int _page = 0;
  final Set<int> _picked = {0, 1};

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  void _next() => _pager.nextPage(
    duration: const Duration(milliseconds: 320),
    curve: Curves.easeOutCubic,
  );

  Future<void> _finish() async {
    final store = context.read<HabitStore>();
    var color = 0;
    for (final i in _picked.toList()..sort()) {
      final s = _starters[i];
      store.createHabit(
        name: s.$1,
        emoji: s.$2,
        colorIndex: color++ % AppConfig.freeColorCount,
        target: s.$3,
        unit: s.$3 > 1 ? 'glasses' : '',
      );
    }
    await Reminders.instance.requestPermission();
    if (!mounted) return;
    // The soft paywall now appears after the first completed check-in
    // (home_screen.dart), once the user has something to protect.
    store.completeOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurface.withValues(alpha: 0.6);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pager,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (p) => setState(() => _page = p),
                children: [
                  _Page(
                    art: const _HeroGrid(),
                    title: 'Small habits.\nBig grid.',
                    body: 'Check in once a day and watch your progress fill up, square by square.',
                  ),
                  _Page(
                    art: const Text('🔒', style: TextStyle(fontSize: 84)),
                    title: 'Private by design',
                    body: 'No account, no ads, no tracking. Your habits never leave your phone.',
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 40, 24, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pick up to 3 to start',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.6,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'You can change these anytime.',
                          style: TextStyle(color: muted),
                        ),
                        const SizedBox(height: 20),
                        Wrap(
                          spacing: 8,
                          runSpacing: 10,
                          children: [
                            for (var i = 0; i < _starters.length; i++)
                              FilterChip(
                                label: Text(
                                  '${_starters[i].$2}  ${_starters[i].$1}',
                                ),
                                selected: _picked.contains(i),
                                showCheckmark: false,
                                selectedColor: brand.withValues(alpha: 0.25),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 10,
                                ),
                                onSelected: (v) => setState(() {
                                  if (v &&
                                      _picked.length <
                                          AppConfig.freeHabitLimit) {
                                    _picked.add(i);
                                  } else {
                                    _picked.remove(i);
                                  }
                                }),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      3,
                      (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.all(4),
                        width: i == _page ? 22 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i == _page ? brand : emptyCell(context),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _page < 2 ? _next : _finish,
                    child: Text(_page < 2 ? 'Continue' : 'Start building'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({required this.art, required this.title, required this.body});
  final Widget art;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 28),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        art,
        const SizedBox(height: 40),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 34,
            height: 1.1,
            fontWeight: FontWeight.w900,
            letterSpacing: -1,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          body,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            height: 1.4,
            color: Theme.of(context).colorScheme.onSurface
                .withValues(alpha: 0.6),
          ),
        ),
      ],
    ),
  );
}

/// Animated grid that fills in like weeks of check-ins.
class _HeroGrid extends StatefulWidget {
  const _HeroGrid();

  @override
  State<_HeroGrid> createState() => _HeroGridState();
}

class _HeroGridState extends State<_HeroGrid>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const cols = 12, rows = 7;
    final empty = emptyCell(context);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(cols, (c) {
          return Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Column(
              children: List.generate(rows, (r) {
                final i = c * rows + r;
                final on = (i * 37) % 10 > 2; // pseudo-random but stable
                final shown = _c.value * cols * rows > i;
                return Container(
                  width: 18,
                  height: 18,
                  margin: const EdgeInsets.only(bottom: 4),
                  decoration: BoxDecoration(
                    color: on && shown
                        ? brand.withValues(alpha: 0.45 + 0.55 * (c / cols))
                        : empty,
                    borderRadius: BorderRadius.circular(5),
                  ),
                );
              }),
            ),
          );
        }),
      ),
    );
  }
}
