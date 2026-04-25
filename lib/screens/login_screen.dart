import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'auth/registration_screen.dart';
import 'auth/guidelines_screen.dart';
import '../providers/auth_provider.dart';
import 'branch_manager_dashboard.dart';
import 'assistant_manager_dashboard.dart';
import '../utils/theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:local_auth/local_auth.dart';
import '../app_config.dart';
import 'dart:math' as math;

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _userIdController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _rememberMe = false;
  final LocalAuthentication _auth = LocalAuthentication();

  void _login() async {
    final userId = _userIdController.text.trim();
    final password = _passwordController.text.trim();

    if (userId.isEmpty || password.isEmpty) {
      _showErrorSnackBar('Please enter both User ID and Password.');
      return;
    }

    setState(() => _isLoading = true);
    final error = await Provider.of<AuthProvider>(context, listen: false).login(userId, password);
    
    if (mounted) {
      setState(() => _isLoading = false);
      if (error != null) {
        _showErrorSnackBar(error);
      }
    }
  }

  Future<void> _biometricLogin() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    
    if (!authProvider.isBiometricEnabled) {
      _showErrorSnackBar('Biometric login is not enabled in settings.');
      return;
    }

    try {
      final bool canAuthenticateWithBiometrics = await _auth.canCheckBiometrics;
      final bool canAuthenticate = canAuthenticateWithBiometrics || await _auth.isDeviceSupported();

      if (!canAuthenticate) {
        _showErrorSnackBar('Biometric authentication is not supported on this device.');
        return;
      }

      final bool didAuthenticate = await _auth.authenticate(
        localizedReason: 'Please authenticate to login to NF Plantation',
        options: const AuthenticationOptions(stickyAuth: true, biometricOnly: true),
      );

      if (didAuthenticate) {
        setState(() => _isLoading = true);
        final error = await authProvider.loginWithBiometric(); 
        
        if (mounted) {
          setState(() => _isLoading = false);
          if (error != null) _showErrorSnackBar(error);
        }
      }
    } catch (e) {
      _showErrorSnackBar('Biometric authentication failed: $e');
    }
  }

  void _showSnackBar(String message, {bool isSuccess = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(isSuccess ? Icons.check_circle_outline : Icons.error_outline, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(message, style: const TextStyle(fontWeight: FontWeight.w500))),
          ],
        ),
        backgroundColor: isSuccess ? AppTheme.successColor : Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.only(
          bottom: MediaQuery.of(context).size.height * 0.05,
          left: 20,
          right: 20,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(message, style: const TextStyle(fontWeight: FontWeight.w500))),
          ],
        ),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        action: SnackBarAction(
          label: 'RETRY',
          textColor: Colors.white,
          onPressed: _login,
        ),
      ),
    );
  }

  void _showSignUp() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const GuidelinesScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FDF9),
      body: Stack(
        children: [
          // Background Gradient
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFE2F0E5), Color(0xFFF9FDF9)],
                stops: [0.0, 0.5],
              ),
            ),
          ),
          
          // Decorative Subtle Leaves Simulation in background
          Positioned(
            top: -20,
            left: -40,
            child: Transform.rotate(
              angle: -math.pi / 4,
              child: Opacity(
                opacity: 0.03,
                child: Icon(Icons.eco, size: 300, color: Colors.green.shade900),
              ),
            ),
          ),
          Positioned(
            bottom: 50,
            right: -60,
            child: Transform.rotate(
              angle: math.pi / 6,
              child: Opacity(
                opacity: 0.02,
                child: Icon(Icons.eco, size: 250, color: Colors.green.shade900),
              ),
            ),
          ),
          Positioned(
            top: MediaQuery.of(context).size.height * 0.3,
            right: -30,
            child: Transform.rotate(
              angle: math.pi / 3,
              child: Opacity(
                opacity: 0.02,
                child: Icon(Icons.eco, size: 150, color: Colors.green.shade900),
              ),
            ),
          ),
          Positioned(
            bottom: MediaQuery.of(context).size.height * 0.2,
            left: -20,
            child: Transform.rotate(
              angle: -math.pi / 6,
              child: Opacity(
                opacity: 0.02,
                child: Icon(Icons.eco, size: 180, color: Colors.green.shade900),
              ),
            ),
          ),

          // Main Content Area
          SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 20),
                    // Logo Without white background
                    Center(
                      child: Image.asset(
                        'assets/images/logo_transparent.png',
                        height: 90,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'NF Plantation',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF42804E)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Your trusted partner for investments in Sri Lanka',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(color: Colors.grey.shade600, fontSize: 13),
                    ),
                    const SizedBox(height: 36),
                    
                    // Login Card
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.only(top: 28.0, left: 24.0, right: 24.0, bottom: 24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Account ID
                          _buildInputLabel('Account ID'),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _userIdController,
                            style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w500, color: const Color(0xFF1F2937)),
                            decoration: InputDecoration(
                              hintText: 'Enter your Account ID',
                              hintStyle: GoogleFonts.outfit(color: Colors.grey.shade500, fontSize: 14),
                              filled: true,
                              fillColor: const Color(0xFFF3F5F3),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide.none,
                              ),
                              prefixIcon: const Icon(Icons.badge_outlined, color: Color(0xFF5CB85C), size: 22),
                              contentPadding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                          ),
                          const SizedBox(height: 20),
                          
                          // Password
                          _buildInputLabel('Password'),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w500, color: const Color(0xFF1F2937)),
                            decoration: InputDecoration(
                              hintText: 'Enter your Password',
                              hintStyle: GoogleFonts.outfit(color: Colors.grey.shade500, fontSize: 14),
                              filled: true,
                              fillColor: const Color(0xFFF3F5F3),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide.none,
                              ),
                              prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFF5CB85C), size: 22),
                              suffixIcon: IconButton(
                                icon: Icon(_obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20, color: Colors.grey.shade500),
                                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                              ),
                              contentPadding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                          ),
                          const SizedBox(height: 16),
                          
                          // Remember me & Forgot Password
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  SizedBox(
                                    height: 24,
                                    width: 24,
                                    child: Checkbox(
                                      value: _rememberMe,
                                      onChanged: (val) => setState(() => _rememberMe = val!),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                      activeColor: const Color(0xFF5CB85C),
                                      side: BorderSide(color: Colors.grey.shade300, width: 1.5),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text("Remember me", style: GoogleFonts.outfit(color: Colors.grey.shade600, fontSize: 13, fontWeight: FontWeight.w500)),
                                ],
                              ),
                              TextButton(
                                onPressed: () {},
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(50, 30),
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text('Forgot Password?', style: GoogleFonts.outfit(color: const Color(0xFF4CAE4F), fontSize: 13, fontWeight: FontWeight.w600)),
                              ),
                            ],
                          ),
                          
                          const SizedBox(height: 28),
                          
                          // Login Button
                          Container(
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF57A65A), Color(0xFF458F49)], // Muted, softer green
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                              borderRadius: BorderRadius.circular(30),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF458F49).withOpacity(0.25),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _login,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                              ),
                              child: _isLoading 
                                ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                                : Text('Login to Dashboard', style: GoogleFonts.outfit(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
                            ),
                          ),
                          
                          const SizedBox(height: 16),
                          
                          // Biometrics Button
                          OutlinedButton.icon(
                            onPressed: _biometricLogin,
                            icon: const Icon(Icons.fingerprint_rounded, color: Color(0xFF458F49)),
                            label: Text('Login with Biometrics', style: GoogleFonts.outfit(color: const Color(0xFF458F49), fontSize: 15, fontWeight: FontWeight.w600)),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side: const BorderSide(color: Color(0xFF458F49), width: 1.0),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                              backgroundColor: Colors.white,
                            ),
                          ),
                          
                          const SizedBox(height: 28),
                          
                          // New Customer?
                          if (AppConfig.isCustomer)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text("New customer? ", style: GoogleFonts.outfit(color: Colors.grey.shade600, fontSize: 13, fontWeight: FontWeight.w500)),
                                GestureDetector(
                                  onTap: _showSignUp,
                                  child: Text('Create Account', style: GoogleFonts.outfit(color: const Color(0xFF388E3C), fontSize: 13, fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 40),
                    
                    Text(
                      '© 2024 NF Plantation. All rights reserved.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(color: Colors.grey.shade500, fontSize: 12),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputLabel(String label) {
    return Text(
      label,
      style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w700, color: const Color(0xFF111827)),
    );
  }
}

