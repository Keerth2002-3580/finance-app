import 'package:flutter/material.dart';
import 'utils/theme.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/wallet_provider.dart';
import 'screens/login_screen.dart';
import 'screens/main_screen.dart';
import 'screens/staff_dashboard.dart';
import 'screens/admin_dashboard.dart';
import 'screens/branch_manager_dashboard.dart';
import 'screens/assistant_manager_dashboard.dart';
import 'screens/regional_manager_dashboard.dart';
import 'screens/zonal_manager_dashboard.dart';
import 'screens/general_manager_dashboard.dart';
import 'screens/auth/force_password_change_screen.dart';

import 'app_config.dart';

void main() {
  startApp();
}

void startApp() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => WalletProvider()),
      ],
      child: const FinanceApp(),
    ),
  );
}

class FinanceApp extends StatelessWidget {
  const FinanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    
    return MaterialApp(
      title: AppConfig.appName,
      theme: auth.isDarkMode ? AppTheme.darkTheme : AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: auth.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        return Scaffold(
          backgroundColor: const Color(0xFFF0FDF4),
          body: Center(
            child: Container(
              width: double.infinity,
              height: double.infinity,
              constraints: const BoxConstraints(maxWidth: 480),
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 40, offset: const Offset(0, 10))
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: child,
              ),
            ),
          ),
        );
      },
      home: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          if (!auth.isAuthenticated) return const LoginScreen();
          
          if (auth.mustChangePassword) {
            return const ForcePasswordChangeScreen();
          }

          String role = auth.userRole?.trim().toUpperCase() ?? 'CUSTOMER';
          final userId = auth.userId?.toUpperCase() ?? '';

          debugPrint('--- NAVIGATION DEBUG ---');
          debugPrint('User ID: $userId');
          debugPrint('Role: $role');
          debugPrint('App Mode: ${AppConfig.type}');
          debugPrint('------------------------');

          // Support for ID prefix based role override (as requested)
          if (userId.startsWith('AM-')) role = 'ASSISTANT_BRANCH_MANAGER';
          else if (userId.startsWith('BM-')) role = 'BRANCH_MANAGER';
          else if (userId.startsWith('RM-')) role = 'REGIONAL_MANAGER';
          else if (userId.startsWith('ZM-')) role = 'ZONAL_MANAGER';
          else if (userId.startsWith('GM-')) role = 'GENERAL_MANAGER';
          else if (userId.startsWith('S-')) role = 'STAFF';

          // --- App Role Filtering ---
          
          // 1. Customer App: Only allow CUSTOMER role
          if (AppConfig.isCustomer) {
             if (role != 'CUSTOMER') {
               _handleWrongApp(context, auth, "This is the Investor App. Please use the Staff App.");
               return const LoginScreen();
             }
             return const MainScreen();
          }

          // 2. Staff App: Allow STAFF, BRANCH_MANAGER, ASSISTANT_BRANCH_MANAGER, REGIONAL_MANAGER, ZONAL_MANAGER, GENERAL_MANAGER
          if (AppConfig.isStaff) {
             if (role == 'CUSTOMER' || role == 'ADMIN') {
               _handleWrongApp(context, auth, "This is the Staff App. Customers and Admins cannot login here.");
               return const LoginScreen();
             }
             
             if (role == 'STAFF' || role == 'OFFICER' || role == 'STAFF_MEMBER' || userId.startsWith('S-')) {
               return const StaffDashboard();
             }
             if (role == 'BRANCH_MANAGER' || role == 'MANAGER' || userId.startsWith('BM-')) {
               return const BranchManagerDashboard();
             }
             if (role == 'ASSISTANT_BRANCH_MANAGER' || role == 'ABM' || userId.startsWith('AM-')) {
               return const AssistantManagerDashboard();
             }
             if (role == 'REGIONAL_MANAGER' || role == 'RM' || userId.startsWith('RM-')) {
               return const RegionalManagerDashboard();
             }
             if (role == 'ZONAL_MANAGER' || role == 'ZM' || userId.startsWith('ZM-')) {
               return const ZonalManagerDashboard();
             }
             if (role == 'GENERAL_MANAGER' || role == 'GM' || userId.startsWith('GM-')) {
               return const GeneralManagerDashboard();
             }
          }

          // 3. Admin App: Only allow ADMIN
          if (AppConfig.isAdmin) {
             if (role != 'ADMIN') {
               _handleWrongApp(context, auth, "This is the Admin Panel. Unauthorized access blocked.");
               return const LoginScreen();
             }
             return const AdminDashboard();
          }
           
          return const MainScreen();
        },
      ),
    );
  }

  void _handleWrongApp(BuildContext context, AuthProvider auth, String message) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      auth.logout();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    });
  }
}
