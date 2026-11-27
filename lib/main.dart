import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'config.dart';
import 'data/habit_store.dart';
import 'services/pro_service.dart';
import 'services/reminders.dart';
import 'ui/edit_habit_screen.dart';
import 'ui/habit_detail_screen.dart';
import 'ui/home_screen.dart';
import 'ui/onboarding_screen.dart';
import 'ui/splash.dart';
import 'ui/stats_screen.dart';
import 'ui/theme.dart';
import 'services/sounds.dart';

/// Store-screenshot helper: `--dart-define=SHOT=detail|stats|edit` opens that
/// screen directly. Never set for store or personal builds.
const _shot = String.fromEnvironment('SHOT');

Widget _home(HabitStore s) {
  final first = s.activeHabits.isEmpty ? null : s.activeHabits.last;
  switch (_shot) {
    case 'detail' when first != null:
      return HabitDetailScreen(habitId: first.id);
    case 'stats':
      return const StatsScreen();
    case 'edit' when first != null:
      return EditHabitScreen(habit: first);
  }
  return s.onboarded ? const HomeScreen() : const OnboardingScreen();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = HabitStore();
  final pro = ProService();
  await store.load();
  await Reminders.instance.init();
  Sounds.instance.enabled = store.soundsOn;
  Sounds.instance.init(); // preload in the background
  // Don't block first frame on the network; Pro status arrives via listener.
  pro.init();
  runApp(HabitgridApp(store: store, pro: pro));
}

class HabitgridApp extends StatelessWidget {
  const HabitgridApp({super.key, required this.store, required this.pro});
  final HabitStore store;
  final ProService pro;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: store),
        ChangeNotifierProvider.value(value: pro),
      ],
      child: Consumer<HabitStore>(
        builder: (context, s, _) => MaterialApp(
          title: AppConfig.appName,
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: switch (s.themeMode) {
            AppThemeMode.system => ThemeMode.system,
            AppThemeMode.light => ThemeMode.light,
            AppThemeMode.dark => ThemeMode.dark,
          },
          home: _shot.isEmpty ? SplashGate(child: _home(s)) : _home(s),
        ),
      ),
    );
  }
}
