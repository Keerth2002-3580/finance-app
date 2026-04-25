import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final lang = auth.languageCode;

    return Scaffold(
      appBar: AppBar(title: Text(AppTheme.t(lang, 'settings'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _sectionTitle('Preferences'),
          SwitchListTile(
            title: Text(AppTheme.t(lang, 'dark_mode')),
            secondary: const Icon(Icons.dark_mode_rounded),
            value: auth.isDarkMode,
            onChanged: (v) => auth.toggleDarkMode(v),
          ),
          SwitchListTile(
            title: Text(AppTheme.t(lang, 'push_notif')),
            secondary: const Icon(Icons.notifications_active_rounded),
            value: auth.isPushEnabled,
            onChanged: (v) => auth.togglePush(v),
          ),
          SwitchListTile(
            title: const Text('Auto-Withdrawal'),
            subtitle: const Text('Transfer profit to bank monthly', style: TextStyle(fontSize: 11)),
            secondary: const Icon(Icons.account_balance_rounded),
            value: auth.isAutoWithdrawalEnabled,
            onChanged: (v) => auth.toggleAutoWithdrawal(v),
          ),
          const Divider(),
          ListTile(
            title: Text(AppTheme.t(lang, 'language')),
            leading: const Icon(Icons.language_rounded),
            trailing: _languageDropdown(auth),
          ),
          const Divider(),
          _sectionTitle('Security'),
          ListTile(
            title: const Text('Change Password'),
            leading: const Icon(Icons.lock_outline_rounded),
            onTap: () => _showChangePasswordDialog(context, auth),
          ),
          ListTile(
            title: const Text('Two-Factor Authentication'),
            leading: const Icon(Icons.verified_user_outlined),
            trailing: const Text('Disabled', style: TextStyle(color: Colors.grey)),
            onTap: () {},
          ),
          SwitchListTile(
            title: const Text('Biometric Login'),
            subtitle: const Text('Unlock app with Fingerprint/Face ID', style: TextStyle(fontSize: 11)),
            secondary: const Icon(Icons.fingerprint_rounded),
            value: auth.isBiometricEnabled,
            onChanged: (v) => auth.toggleBiometric(v),
          ),
          const Divider(),
          _sectionTitle('Legal'),
          ListTile(
            title: Text(AppTheme.t(lang, 'privacy_policy')),
            leading: const Icon(Icons.privacy_tip_outlined),
            trailing: const Icon(Icons.open_in_new, size: 16),
            onTap: () {},
          ),
          ListTile(
            title: Text(AppTheme.t(lang, 'terms_of_service')),
            leading: const Icon(Icons.description_outlined),
            trailing: const Icon(Icons.open_in_new, size: 16),
            onTap: () {},
          ),
        ],
      ),
    );
  }

  void _showChangePasswordDialog(BuildContext context, AuthProvider auth) {
    final currentController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: currentController,
              decoration: const InputDecoration(labelText: 'Current Password'),
              obscureText: true,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: newController,
              decoration: const InputDecoration(labelText: 'New Password'),
              obscureText: true,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: confirmController,
              decoration: const InputDecoration(labelText: 'Confirm New Password'),
              obscureText: true,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (newController.text != confirmController.text) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Passwords do not match'), backgroundColor: Colors.red));
                return;
              }
              if (newController.text.length < 6) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password must be at least 6 characters'), backgroundColor: Colors.red));
                return;
              }

              final error = await auth.changePassword(currentController.text, newController.text);
              if (context.mounted) {
                if (error == null) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password changed successfully'), backgroundColor: Colors.green));
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
                }
              }
            },
            child: const Text('Change'),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor, fontSize: 13, letterSpacing: 1)),
    );
  }

  Widget _languageDropdown(AuthProvider auth) {
    return DropdownButton<String>(
      value: auth.languageCode,
      underline: const SizedBox(),
      items: const [
        DropdownMenuItem(value: 'en', child: Text('English')),
        DropdownMenuItem(value: 'ta', child: Text('Tamil')),
        DropdownMenuItem(value: 'si', child: Text('Sinhala')),
      ],
      onChanged: (v) {
        if (v != null) auth.setLanguage(v);
      },
    );
  }
}
