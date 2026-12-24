import 'package:flutter/material.dart';
import '../app_state.dart';
import '../cloud_service.dart';
import '../widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _scripts = [
    'Latin (English, French, Spanish, German...)',
    'Chinese',
    'Devanagari (Hindi)',
    'Japanese',
    'Korean',
  ];

  static Future<void> _accountTap(BuildContext context, String? email) async {
    if (!cloudReady) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Cloud backup is not set up on this build.')));
      return;
    }
    if (email == null) {
      Navigator.pushNamed(context, '/login');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
            'Your history stays safe in the cloud. It will be removed from this device and come back when you sign in again.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Sign out')),
        ],
      ),
    );
    if (ok == true) await appState.signOutAccount();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListenableBuilder(
        listenable: appState,
        builder: (_, __) => ListView(padding: const EdgeInsets.all(16), children: [
          // Premium card (UI only)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: appGradient,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [
                Icon(Icons.workspace_premium, color: Colors.white),
                SizedBox(width: 8),
                Text('Go Premium',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
              ]),
              const SizedBox(height: 8),
              const Text(
                '• No ads\n• Offline translation\n• Unlimited scans\n• Cloud backup of history',
                style: TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: Colors.white, foregroundColor: cs.primary),
                onPressed: () => showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Premium'),
                    content: const Text('Premium plans are coming soon.'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('OK'))
                    ],
                  ),
                ),
                child: const Text('Upgrade'),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(children: [
          StreamBuilder<String?>(
            stream: AuthService.emailStream,
            initialData: AuthService.email,
            builder: (context, snap) {
              final email = snap.data;
              return ListTile(
                leading: const Icon(Icons.cloud_sync),
                title: Text(email ?? 'Sign in for cloud backup'),
                subtitle: Text(email == null
                    ? 'Sync your history across devices'
                    : 'Cloud backup is on - tap to sign out'),
                onTap: () => _accountTap(context, email),
              );
            },
          ),
          SwitchListTile(
            title: const Text('Dark mode'),
            secondary: const Icon(Icons.dark_mode),
            value: appState.darkMode,
            onChanged: appState.setDark,
          ),
          SwitchListTile(
            title: const Text('Save translations to history'),
            secondary: const Icon(Icons.history),
            value: appState.autoSave,
            onChanged: appState.setAutoSave,
          ),
          ListTile(
            leading: const Icon(Icons.text_fields),
            title: const Text('OCR script'),
            subtitle: DropdownButton<int>(
              isExpanded: true,
              value: appState.ocrScript,
              items: [
                for (int i = 0; i < _scripts.length; i++)
                  DropdownMenuItem(value: i, child: Text(_scripts[i])),
              ],
              onChanged: (v) => appState.setOcrScript(v ?? 0),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: const Text('Clear history'),
            onTap: () {
              appState.clearHistory();
              ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('History cleared')));
            },
          ),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('About'),
            subtitle: Text('Text Scanner & Translator v1.0.0'),
          ),
            ]),
          ),
        ]),
      ),
    );
  }
}
