import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../config.dart';
import '../data/habit_store.dart';
import '../services/pro_service.dart';
import '../services/reminders.dart';
import 'paywall_screen.dart';
import 'streak_rules.dart';
import 'theme.dart';
import '../services/sounds.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _export(BuildContext context) async {
    final store = context.read<HabitStore>();
    final dir = await getTemporaryDirectory();
    final name =
        'streakmap-backup-${DateFormat('yyyy-MM-dd').format(DateTime.now())}.json';
    final f = File('${dir.path}/$name');
    await f.writeAsString(store.exportJson());
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(f.path, mimeType: 'application/json')],
        subject: 'Streakmap backup',
      ),
    );
  }

  Future<void> _import(BuildContext context) async {
    final store = context.read<HabitStore>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore from backup?'),
        content: const Text(
          'This replaces all habits on this device with the ones in the backup file.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Choose file'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final files = await FilePicker.pickFiles(type: FileType.any);
      if (files.isEmpty) return;
      final text = await files.first.xFile.readAsString();
      final n = await store.importJson(text);
      await Reminders.instance.rescheduleAll(store.activeHabits);
      messenger.showSnackBar(SnackBar(content: Text('Restored $n habits')));
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            e is FormatException ? e.message : 'Could not read that file.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<HabitStore>();
    final pro = context.watch<ProService>();
    final scheme = Theme.of(context).colorScheme;
    final isIOS = Theme.of(context).platform == TargetPlatform.iOS;

    Widget header(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
      child: Text(
        t,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface.withValues(alpha: 0.55),
        ),
      ),
    );

    Widget group(List<Widget> children) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(children: children),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Card(
              color: pro.isPro ? null : scheme.primary,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                leading: Text(
                  pro.isPro ? '💎' : '🚀',
                  style: const TextStyle(fontSize: 26),
                ),
                title: Text(
                  pro.isPro ? 'You\'re Pro' : 'Upgrade to Pro',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: pro.isPro ? null : scheme.onPrimary,
                  ),
                ),
                subtitle: Text(
                  pro.isPro
                      ? 'Thank you for supporting an indie app!'
                      : 'Unlimited habits, stats, colors & more',
                  style: TextStyle(
                    color: pro.isPro
                        ? null
                        : scheme.onPrimary.withValues(alpha: 0.85),
                  ),
                ),
                onTap: pro.isPro ? null : () => showPaywall(context),
              ),
            ),
          ),
          header('PURCHASES'),
          group([
            ListTile(
              leading: const Icon(Icons.restore_rounded),
              title: const Text('Restore purchases'),
              onTap: () async {
                final messenger = ScaffoldMessenger.of(context);
                try {
                  final ok = await pro.restore();
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        ok
                            ? 'Pro restored 🎉'
                            : 'No active Pro purchase found.',
                      ),
                    ),
                  );
                } catch (e) {
                  messenger.showSnackBar(SnackBar(content: Text('$e')));
                }
              },
            ),
            if (pro.isPro && !ProService.ownerBuild)
              ListTile(
                leading: const Icon(Icons.credit_card_rounded),
                title: const Text('Manage subscription'),
                onTap: () => openUrl(
                  isIOS
                      ? 'https://apps.apple.com/account/subscriptions'
                      : 'https://play.google.com/store/account/subscriptions',
                ),
              ),
            if (kDebugMode)
              SwitchListTile(
                secondary: const Icon(Icons.bug_report_rounded),
                title: const Text('Debug: Pro unlocked'),
                value: pro.isPro,
                onChanged: (_) => pro.toggleDebugPro(),
              ),
          ]),
          header('APPEARANCE'),
          group([
            ListTile(
              leading: const Icon(Icons.dark_mode_rounded),
              title: const Text('Theme'),
              trailing: DropdownButton<AppThemeMode>(
                value: store.themeMode,
                underline: const SizedBox.shrink(),
                onChanged: (m) => store.setThemeMode(m!),
                items: const [
                  DropdownMenuItem(
                    value: AppThemeMode.system,
                    child: Text('System'),
                  ),
                  DropdownMenuItem(
                    value: AppThemeMode.light,
                    child: Text('Light'),
                  ),
                  DropdownMenuItem(
                    value: AppThemeMode.dark,
                    child: Text('Dark'),
                  ),
                ],
              ),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.volume_up_rounded),
              title: const Text('Sound effects'),
              value: store.soundsOn,
              onChanged: (v) {
                store.setSoundsOn(v);
                Sounds.instance.enabled = v;
                if (v) Sounds.instance.play(Sfx.complete);
              },
            ),
            SwitchListTile(
              secondary: const Icon(Icons.calendar_view_week_rounded),
              title: const Text('Week starts on Monday'),
              value: store.weekStartsMonday,
              onChanged: store.setWeekStartsMonday,
            ),
          ]),
          header('HABITS'),
          group([
            ListTile(
              leading: const Icon(Icons.inventory_2_rounded),
              title: const Text('Archived habits'),
              trailing: Text('${store.archivedHabits.length}'),
              onTap: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const ArchivedScreen())),
            ),
          ]),
          header('YOUR DATA'),
          group([
            ListTile(
              leading: const Icon(Icons.upload_rounded),
              title: const Text('Export backup'),
              subtitle: const Text('Save a file you can restore later'),
              onTap: () => _export(context),
            ),
            ListTile(
              leading: const Icon(Icons.download_rounded),
              title: const Text('Restore from backup'),
              onTap: () => _import(context),
            ),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Text(
              'Your habits are stored only on this device. We have no servers and no accounts. Export a backup before changing phones.',
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
          ),
          header('ABOUT'),
          group([
            ListTile(
              leading: const Icon(Icons.privacy_tip_rounded),
              title: const Text('Privacy policy'),
              onTap: () => openUrl(AppConfig.privacyUrl),
            ),
            ListTile(
              leading: const Icon(Icons.description_rounded),
              title: const Text('Terms of use'),
              onTap: () => openUrl(AppConfig.termsUrl),
            ),
            ListTile(
              leading: const Icon(Icons.mail_rounded),
              title: const Text('Contact support'),
              onTap: () => openUrl(
                'mailto:${AppConfig.supportEmail}?subject=Streakmap%20feedback',
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

class ArchivedScreen extends StatelessWidget {
  const ArchivedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<HabitStore>();
    final list = store.archivedHabits;
    return Scaffold(
      appBar: AppBar(title: const Text('Archived')),
      body: list.isEmpty
          ? const Center(child: Text('No archived habits'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final h in list)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: habitColor(h.colorIndex)
                              .withValues(alpha: 0.2),
                          child: Text(h.emoji),
                        ),
                        title: Text(h.name),
                        subtitle: Text(
                          'Best streak ${h.bestStreak(null, streakRulesOf(context))} ${h.streakUnit}s',
                        ),
                        trailing: TextButton(
                          onPressed: () async {
                            final pro = context.read<ProService>();
                            if (!pro.isPro &&
                                store.activeHabits.length >=
                                    AppConfig.freeHabitLimit) {
                              await showPaywall(context);
                              if (!pro.isPro) return;
                            }
                            store.setArchived(h, false);
                            await Reminders.instance.scheduleFor(h);
                          },
                          child: const Text('Restore'),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
