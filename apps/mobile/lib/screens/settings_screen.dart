import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        Text(
          'Settings',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Camera Settings'),
                subtitle: const Text('Resolution, flash, focus'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  // Navigate to camera settings
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.cloud_upload),
                title: const Text('Upload Settings'),
                subtitle: const Text('Auto-upload, compression'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  // Navigate to upload settings
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.storage),
                title: const Text('Storage'),
                subtitle: const Text('Clear cache, manage storage'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  // Navigate to storage settings
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.info),
                title: const Text('About'),
                subtitle: const Text('Version 1.0.0'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  showAboutDialog(
                    context: context,
                    applicationName: 'Smart Capture',
                    applicationVersion: '1.0.0',
                    applicationLegalese: ' 2024 Smart Capture Platform',
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
