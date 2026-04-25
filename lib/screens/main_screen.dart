import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/theme.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/wallet_provider.dart';
import 'customer_dashboard.dart';
import 'portfolio/portfolio_screen.dart';
import 'invest/invest_screen.dart';
import 'transactions/transactions_screen.dart';
import 'profile/profile_screen.dart';
import 'settings/settings_screen.dart';
import 'notifications/notifications_screen.dart';
import 'support/support_screen.dart';
import 'kyc/kyc_screen.dart';
import 'emi_calculator.dart';
import 'referral/referral_screen.dart';
import 'auto_invest_screen.dart';
import 'withdrawal_screen.dart';
import 'profit_loss_screen.dart';
import 'tax_report_screen.dart';
import 'pin_lock_screen.dart';
import 'onboarding_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  static _MainScreenState? of(BuildContext context) => context.findAncestorStateOfType<_MainScreenState>();

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  void switchTab(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void _onItemTapped(int index) {
    switchTab(index);
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      CustomerDashboard(),
      PortfolioScreen(),
      InvestScreen(),
      TransactionsScreen(),
      ProfileScreen(),
    ];

    return Scaffold(
      drawer: AppDrawer(onTabChanged: _onItemTapped),
      body: IndexedStack(
        index: _selectedIndex,
        children: screens,
      ),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  Widget _buildBottomNavBar() {
    final List<Map<String, dynamic>> items = [
      {'icon': Icons.grid_view_outlined, 'selectedIcon': Icons.grid_view_rounded, 'label': 'Home'},
      {'icon': Icons.pie_chart_outline_rounded, 'selectedIcon': Icons.pie_chart_rounded, 'label': 'Portfolio'},
      {'icon': Icons.rocket_launch_outlined, 'selectedIcon': Icons.rocket_launch_rounded, 'label': 'Invest'},
      {'icon': Icons.receipt_long_outlined, 'selectedIcon': Icons.receipt_long_rounded, 'label': 'History'},
      {'icon': Icons.person_outline_rounded, 'selectedIcon': Icons.person_rounded, 'label': 'Profile'},
    ];

    return Container(
      height: 75,
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(items.length, (index) {
          final isSelected = _selectedIndex == index;
          return Expanded(
            child: InkWell(
              onTap: () => _onItemTapped(index),
              borderRadius: BorderRadius.circular(28),
              highlightColor: Colors.transparent,
              splashColor: AppTheme.primaryColor.withOpacity(0.05),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isSelected ? items[index]['selectedIcon'] : items[index]['icon'],
                    color: isSelected ? AppTheme.primaryColor : const Color(0xFF94A3B8),
                    size: 24,
                  ),
                  const SizedBox(height: 5),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: isSelected ? 4 : 0,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor,
                      shape: BoxShape.circle,
                      boxShadow: [
                        if (isSelected) BoxShadow(
                          color: AppTheme.primaryColor.withOpacity(0.5),
                          blurRadius: 4,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    items[index]['label'],
                    style: GoogleFonts.outfit(
                      fontSize: 10,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                      color: isSelected ? AppTheme.primaryColor : const Color(0xFF94A3B8),
                      letterSpacing: 0.1,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class AppDrawer extends StatelessWidget {
  final Function(int) onTabChanged;
  const AppDrawer({super.key, required this.onTabChanged});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final theme = Theme.of(context);
    
    void go(Widget screen) { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_) => screen)); }

    return Drawer(
      backgroundColor: theme.scaffoldBackgroundColor,
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            decoration: BoxDecoration(color: theme.colorScheme.surface, border: Border(bottom: BorderSide(color: const Color(0xFFE5E7EB)))),
            currentAccountPicture: CircleAvatar(
              backgroundColor: theme.colorScheme.primary,
              child: Text(auth.userName?.substring(0, 1).toUpperCase() ?? 'U', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
            ),
            accountName: Text(auth.userName ?? 'User', style: TextStyle(fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface)),
            accountEmail: Text(auth.userEmail ?? '', style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.6))),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                // Main Navigation
                _sectionLabel('Navigation'),
                _drawerItem(context, theme, Icons.dashboard_rounded, 'Dashboard', () { Navigator.pop(context); onTabChanged(0); }),
                _drawerItem(context, theme, Icons.pie_chart_rounded, 'My Portfolio', () { Navigator.pop(context); onTabChanged(1); }),
                _drawerItem(context, theme, Icons.rocket_launch_rounded, 'Investment Plans', () { Navigator.pop(context); onTabChanged(2); }),
                _drawerItem(context, theme, Icons.receipt_long_rounded, 'Transactions', () { Navigator.pop(context); onTabChanged(3); }),

          const Divider(color: Color(0xFFE5E7EB), height: 24),
                _sectionLabel('Finance Tools'),
                _drawerItem(context, theme, Icons.calculate_rounded, 'EMI Calculator', () => go(EMICalculatorScreen())),
                // _drawerItem(context, theme, Icons.savings_rounded, 'Goal Savings', () => go(GoalSavingsScreen())), // Removed
                _drawerItem(context, theme, Icons.autorenew_rounded, 'Auto-Invest', () => go(AutoInvestScreen())),
                _drawerItem(context, theme, Icons.account_balance_rounded, 'Withdraw Funds', () => go(WithdrawalScreen())),

          const Divider(color: Color(0xFFE5E7EB), height: 24),
                _sectionLabel('Reports'),
                _drawerItem(context, theme, Icons.bar_chart_rounded, 'Profit & Loss', () => go(ProfitLossScreen())),
                _drawerItem(context, theme, Icons.receipt_rounded, 'Tax Report', () => go(TaxReportScreen())),

          const Divider(color: Color(0xFFE5E7EB), height: 24),
                _sectionLabel('More'),
                _drawerItem(context, theme, Icons.card_giftcard_rounded, 'Refer and Earn', () => go(ReferralScreen())),
                _drawerItem(context, theme, Icons.notifications_none_rounded, 'Notifications', () => go(const NotificationsScreen())),
                _drawerItem(context, theme, Icons.lock_rounded, 'PIN Lock Test', () => go(PinLockScreen(onUnlocked: () { Navigator.pop(context); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: const Text('✅ PIN Correct!'), backgroundColor: const Color(0xFF16A34A), behavior: SnackBarBehavior.floating)); }))),
                _drawerItem(context, theme, Icons.slideshow_rounded, 'View Onboarding', () => go(OnboardingScreen(onDone: () => Navigator.pop(context)))),
                _drawerItem(context, theme, Icons.help_outline_rounded, 'Help / Support', () => go(const SupportScreen())),
                _drawerItem(context, theme, Icons.settings_outlined, 'Settings', () => go(SettingsScreen())),
              ],
            ),
          ),
          const Divider(color: Color(0xFFE5E7EB), height: 1),
          _drawerItem(context, theme, Icons.logout_rounded, 'Logout', () { auth.logout(); }, color: Colors.redAccent),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _sectionLabel(String label) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
    child: Text(label.toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF6B7280), letterSpacing: 1.2)),
  );

  Widget _drawerItem(BuildContext context, ThemeData theme, IconData icon, String title, VoidCallback onTap, {Color? color}) {
    return ListTile(
      leading: Icon(icon, color: color ?? const Color(0xFF16A34A), size: 22),
      title: Text(title, style: TextStyle(color: color ?? theme.colorScheme.onSurface, fontWeight: FontWeight.w500)),
      onTap: onTap,
      dense: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    );
  }
}
