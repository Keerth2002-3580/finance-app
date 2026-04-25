import 'package:flutter/material.dart';
import '../utils/theme.dart';
import 'package:google_fonts/google_fonts.dart';

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onDone;
  const OnboardingScreen({super.key, required this.onDone});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _Page {
  final String title, subtitle;
  final IconData icon;
  final Color color;
  const _Page({required this.title, required this.subtitle, required this.icon, required this.color});
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _ctrl = PageController();
  int _page = 0;

  static const _pages = [
    _Page(title: 'Grow Your Wealth', subtitle: 'Invest in high-return plans tailored to your goals. Let your money work for you.', icon: Icons.trending_up_rounded, color: AppTheme.primaryColor),
    _Page(title: 'Track Everything', subtitle: 'Monitor your investments, profits, and transactions in real-time — all in one place.', icon: Icons.pie_chart_rounded, color: Colors.indigo),
    _Page(title: 'Safe & Secure', subtitle: 'Bank-grade encryption, biometric login, and PIN protection keep your funds safe.', icon: Icons.shield_rounded, color: Colors.green),
    _Page(title: 'Smart Auto-Invest', subtitle: 'Set it and forget it. Auto-Invest ensures you never miss a monthly investment.', icon: Icons.autorenew_rounded, color: Colors.orange),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.topRight,
              child: TextButton(onPressed: widget.onDone, child: const Text('Skip', style: TextStyle(color: AppTheme.textSecondaryLight, fontWeight: FontWeight.w600))),
            ),
            Expanded(
              child: PageView.builder(
                controller: _ctrl,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) {
                  final p = _pages[i];
                  return Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 160, height: 160,
                          decoration: BoxDecoration(
                            color: p.color.withOpacity(0.1),
                            shape: BoxShape.circle,
                            border: Border.all(color: p.color.withOpacity(0.2), width: 2),
                          ),
                          child: Icon(p.icon, size: 80, color: p.color),
                        ),
                        const SizedBox(height: 48),
                        Text(p.title, style: GoogleFonts.outfit(fontSize: 30, fontWeight: FontWeight.w900, color: AppTheme.textPrimaryLight), textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        Text(p.subtitle, style: const TextStyle(fontSize: 16, color: AppTheme.textSecondaryLight, height: 1.6), textAlign: TextAlign.center),
                      ],
                    ),
                  );
                },
              ),
            ),
            // Dots
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_pages.length, (i) => AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: _page == i ? 24 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _page == i ? AppTheme.primaryColor : AppTheme.borderColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              )),
            ),
            const SizedBox(height: 40),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (_page < _pages.length - 1) {
                      _ctrl.nextPage(duration: const Duration(milliseconds: 400), curve: Curves.easeInOut);
                    } else {
                      widget.onDone();
                    }
                  },
                  style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 18)),
                  child: Text(_page < _pages.length - 1 ? 'Next' : 'Get Started', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
