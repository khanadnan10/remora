import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

/// Play Store-ready About, Privacy Policy, Microphone Disclosure, and
/// Open Source Licenses screen.
class AboutPrivacyScreen extends StatelessWidget {
  const AboutPrivacyScreen({super.key});

  static const String appVersion = '1.0.0';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('About & Privacy'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(CupertinoIcons.tv, size: 32),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Remora', style: textTheme.titleLarge),
                          const SizedBox(height: 2),
                          Text(
                            'Version $appVersion • Local Wi-Fi TV Remote',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            const _Section(
              title: 'Privacy Policy',
              body:
                  'Remora operates exclusively on your local Wi-Fi network. It does not require an account and does not collect, store, or transmit personal data, viewing history, analytics, or telemetry to any external server.\n\n'
                  'Pairing credentials and device nicknames are stored locally on your device using Android Keystore-backed storage and are deleted when you select Forget device.',
            ),
            const SizedBox(height: 16),
            const _Section(
              title: 'Microphone Usage',
              body:
                  'Microphone permission (RECORD_AUDIO) is optional and requested only when you tap the Assistant button. Audio is streamed directly over your local Wi-Fi connection to your paired TV for voice search and is never saved to disk or sent to any cloud service.',
            ),
            const SizedBox(height: 16),
            const _Section(
              title: 'Supported Devices & Limitations',
              body:
                  'Remora is Wi-Fi only (no IR blaster or Bluetooth). It supports compatible Android TV and Google TV devices exposing Android TV Remote Protocol v2 on your local network. Individual buttons and app shortcuts depend on what your TV firmware supports.',
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () => showLicensePage(
                context: context,
                applicationName: 'Remora',
                applicationVersion: appVersion,
              ),
              icon: const Icon(CupertinoIcons.doc_text),
              label: const Text('Open Source Licenses'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.body,
  });

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Text(
          body,
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}
