import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/theme.dart';
import '../kyc/kyc_screen.dart';
import '../settings/settings_screen.dart';
import '../notifications/notifications_screen.dart';
import 'package:google_fonts/google_fonts.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AuthProvider>(context, listen: false).fetchProfile();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        title: const Text('My Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_rounded, color: AppTheme.primaryColor),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen())),
            tooltip: 'Edit Profile',
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              _buildUserInfo(context, auth, theme),
              const SizedBox(height: 24),
              _buildInfoCards(auth, theme),
              if (auth.userRole == 'STAFF' || auth.userRole == 'BRANCH_MANAGER' || auth.userRole == 'ASSISTANT_BRANCH_MANAGER') ...[
                const SizedBox(height: 24),
                _buildProfessionalStats(auth, theme),
              ],
              const SizedBox(height: 24),
              _buildKYCStatus(context, theme),
              const SizedBox(height: 24),
              _buildAccountSettings(context, theme, auth),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }


  Widget _buildUserInfo(BuildContext context, AuthProvider auth, ThemeData theme) {
    return Column(
      children: [
        GestureDetector(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen())),
          child: Stack(
            children: [
              Container(
                width: 104, height: 104,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.primaryColor.withOpacity(0.3), width: 3),
                ),
                child: ClipOval(
                  child: auth.profileImagePath != null
                      ? Image.file(File(auth.profileImagePath!), fit: BoxFit.cover, width: 104, height: 104)
                      : Container(
                          color: AppTheme.primaryColor.withOpacity(0.1),
                          child: Center(
                            child: Text(
                              (auth.userName != null && auth.userName!.isNotEmpty) 
                                ? auth.userName![0].toUpperCase() 
                                : 'U',
                              style: const TextStyle(fontSize: 42, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                            ),
                          ),
                        ),
                ),
              ),
              Positioned(
                bottom: 0, right: 0,
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: const BoxDecoration(color: AppTheme.primaryColor, shape: BoxShape.circle),
                  child: const Icon(Icons.edit, size: 14, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(auth.userName ?? 'Investor', style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface)),
        const SizedBox(height: 4),
        Text(auth.userEmail ?? 'investor@example.com', style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.5), fontSize: 14)),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(color: AppTheme.primaryColor.withOpacity(0.1), borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.primaryColor.withOpacity(0.2))),
          child: Text('ID: ${auth.userId ?? 'N/A'}', style: const TextStyle(fontSize: 12, color: AppTheme.primaryColor, fontWeight: FontWeight.bold)),
        ),
        if (auth.createdAt != null) ...[
          const SizedBox(height: 8),
          Text('Joined ${auth.createdAt!.day}/${auth.createdAt!.month}/${auth.createdAt!.year}', style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.4), fontSize: 11)),
        ],
        const SizedBox(height: 10),
        TextButton.icon(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen())),
          icon: const Icon(Icons.edit_rounded, size: 14, color: AppTheme.primaryColor),
          label: const Text('Edit Profile', style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.w600, fontSize: 13)),
        ),
      ],
    );
  }

  Widget _buildInfoCards(AuthProvider auth, ThemeData theme) {
    return Row(
      children: [
        Expanded(child: _infoCard('Branch', auth.branchCode ?? 'NG01', Icons.location_on_rounded, AppTheme.primaryColor)),
        const SizedBox(width: 12),
        Expanded(child: _infoCard('Role', auth.userRole ?? 'Customer', Icons.badge_rounded, Colors.indigo)),
        const SizedBox(width: 12),
        Expanded(child: _infoCard('KYC', 'Pending', Icons.verified_rounded, AppTheme.warningColor)),
      ],
    );
  }

  Widget _infoCard(String label, String value, IconData icon, Color color) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.borderColor)),
    child: Column(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 6),
        Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: color)),
        Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondaryLight)),
      ],
    ),
  );

  Widget _buildProfessionalStats(AuthProvider auth, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.primaryColor.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Professional Summary', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.primaryColor)),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _miniStat('Sales Code', auth.branchCode ?? 'NG01', Colors.blue),
              _miniStat('Auth Level', auth.userRole ?? 'STAFF', Colors.orange),
              _miniStat('Status', 'ACTIVE', Colors.green),
            ],
          ),
          const Divider(height: 32),
          Text('Your professional performance data is synced with the branch headquarters in realtime.', style: TextStyle(fontSize: 10, color: theme.colorScheme.onSurface.withOpacity(0.4), fontStyle: FontStyle.italic)),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String value, Color color) {
    return Column(
      children: [
         Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: color)),
         const SizedBox(height: 4),
         Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondaryLight)),
      ],
    );
  }

  Widget _buildKYCStatus(BuildContext context, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.borderColor)),
      child: Row(
        children: [
          Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: AppTheme.warningColor.withOpacity(0.1), shape: BoxShape.circle), child: Icon(Icons.verified_user, color: AppTheme.warningColor)),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('KYC Verification', style: TextStyle(fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface)),
            Text('Incomplete — Tap to complete', style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.4), fontSize: 12)),
          ])),
          ElevatedButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const KYCScreen())),
            style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), minimumSize: Size.zero),
            child: const Text('Verify', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountSettings(BuildContext context, ThemeData theme, AuthProvider auth) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Account Settings', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textPrimaryLight)),
        const SizedBox(height: 12),
        _settingItem(context, theme, Icons.person_outline_rounded, 'Edit Profile', 'Name, Email, Phone, Address', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen()))),
        _settingItem(context, theme, Icons.account_balance_rounded, 'Linked Bank Account', (auth.bankName != null && auth.accountNumber != null && auth.accountNumber!.length >= 4) ? '${auth.bankName} **** ${auth.accountNumber!.substring(auth.accountNumber!.length - 4)}' : 'No Bank Linked', onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bank settings coming soon!'), behavior: SnackBarBehavior.floating))),
        _settingItem(context, theme, Icons.security_rounded, 'Security & Privacy', 'Password, Biometrics', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()))),
        _settingItem(context, theme, Icons.notifications_none_rounded, 'Notification Settings', 'Email, Push', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()))),
        _settingItem(context, theme, Icons.card_giftcard_rounded, 'Referral Program', 'Invite friends & earn', onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Referral Program coming soon!'), behavior: SnackBarBehavior.floating))),
        _settingItem(context, theme, Icons.logout_rounded, 'Logout', 'Sign out of your account', color: AppTheme.errorColor, onTap: () => Provider.of<AuthProvider>(context, listen: false).logout()),
      ],
    );
  }

  Widget _settingItem(BuildContext context, ThemeData theme, IconData icon, String title, String subtitle, {Color? color, VoidCallback? onTap}) {
    return ListTile(
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: (color ?? AppTheme.primaryColor).withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: color ?? AppTheme.primaryColor, size: 22),
      ),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.w600, color: color ?? theme.colorScheme.onSurface)),
      subtitle: Text(subtitle, style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withOpacity(0.4))),
      trailing: Icon(Icons.chevron_right, size: 20, color: theme.colorScheme.onSurface.withOpacity(0.2)),
    );
  }
}
