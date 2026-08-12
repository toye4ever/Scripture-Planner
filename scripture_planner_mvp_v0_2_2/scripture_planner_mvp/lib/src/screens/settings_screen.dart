import 'package:flutter/material.dart';

import '../controllers/app_controller.dart';
import '../models/reading_plan.dart';
import '../services/scripture_service.dart';
import '../widgets/page_header.dart';
import '../widgets/responsive_content.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({required this.controller, super.key});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ResponsiveContent(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const PageHeader(
            title: 'Settings',
            subtitle:
                'Manage installed Bible versions, device voices, reminders, and future synchronization.',
          ),
          const SizedBox(height: 24),
          Text('Bible versions', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          for (final translation in BibleTranslation.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _VersionTile(
                translation: translation,
                installed: controller.isTranslationInstalled(translation),
                onInstall: () => _install(context, translation),
              ),
            ),
          const SizedBox(height: 16),
          const _SettingTile(
            icon: Icons.record_voice_over,
            title: 'Voice and playback',
            subtitle:
                'The reader lists the English voices installed by Android or Windows. Voice packs are managed in device settings, separately from Bible versions.',
          ),
          const SizedBox(height: 12),
          const _SettingTile(
            icon: Icons.notifications_outlined,
            title: 'Reminders',
            subtitle:
                'Each plan stores a reminder time. Native scheduled notifications remain a later milestone.',
          ),
          const SizedBox(height: 12),
          const _SettingTile(
            icon: Icons.sync,
            title: 'Cross-device sync',
            subtitle:
                'The MVP is local-first. Optional Supabase account sync will be added after the core planner is stable.',
          ),
        ],
      ),
    );
  }

  Future<void> _install(
    BuildContext context,
    BibleTranslation translation,
  ) async {
    if (translation == BibleTranslation.nlt &&
        !NltScriptureService.isConfigured) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('NLT setup required'),
          content: const Text(
            'NLT cannot be bundled as a public offline download. Configure the protected NLT API using docs/NLT_SETUP.md, then enable it here.',
          ),
          actions: <Widget>[
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(content: Text('Installing ${translation.shortLabel}...')),
    );
    try {
      await controller.installTranslation(translation);
      messenger.showSnackBar(
        SnackBar(content: Text('${translation.shortLabel} is ready.')),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Installation failed: $error')),
      );
    }
  }
}

class _VersionTile extends StatelessWidget {
  const _VersionTile({
    required this.translation,
    required this.installed,
    required this.onInstall,
  });

  final BibleTranslation translation;
  final bool installed;
  final VoidCallback onInstall;

  @override
  Widget build(BuildContext context) {
    final subtitle = switch (translation) {
      BibleTranslation.kjv => installed
          ? 'Installed for offline reading.'
          : 'Public-domain offline package from eBible.org.',
      BibleTranslation.nlt => installed
          ? 'Enabled through the protected online NLT service.'
          : 'Requires licensed API access; full offline installation is not bundled.',
    };

    return Card(
      child: ListTile(
        leading: const Icon(Icons.menu_book_outlined),
        title: Text('${translation.label} (${translation.shortLabel})'),
        subtitle: Text(subtitle),
        trailing: installed
            ? const Icon(Icons.download_done)
            : IconButton(
                tooltip: 'Install ${translation.shortLabel}',
                onPressed: onInstall,
                icon: const Icon(Icons.download_outlined),
              ),
      ),
    );
  }
}

class _SettingTile extends StatelessWidget {
  const _SettingTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
      ),
    );
  }
}
