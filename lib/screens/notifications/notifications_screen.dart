import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/theme.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final lang = auth.languageCode;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(AppTheme.t(lang, 'notifications'))),
      body: auth.isPushEnabled 
        ? Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.notifications_none_rounded, size: 64, color: theme.colorScheme.onSurface.withOpacity(0.1)),
                const SizedBox(height: 16),
                Text('Your notification center is empty', style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.3))),
              ],
            ),
          )
        : Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.notifications_off_rounded, size: 64, color: AppTheme.errorColor.withOpacity(0.2)),
                const SizedBox(height: 16),
                const Text('Notifications are disabled', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('Go to Settings to enable them', style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.4))),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Go Back'),
                )
              ],
            ),
          ),
    );
  }
}
