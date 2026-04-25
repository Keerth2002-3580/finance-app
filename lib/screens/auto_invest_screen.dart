import 'package:flutter/material.dart';
import '../utils/theme.dart';
import 'package:google_fonts/google_fonts.dart';

class AutoInvestScreen extends StatefulWidget {
  const AutoInvestScreen({super.key});
  @override
  State<AutoInvestScreen> createState() => _AutoInvestScreenState();
}

class _AutoInvestScreenState extends State<AutoInvestScreen> {
  bool _isEnabled = false;
  double _monthlyAmount = 5000;
  String _selectedPlan = 'ONE_YEAR';
  int _dayOfMonth = 5;

  final plans = {'ONE_YEAR': '1 Year (12% p.a)', 'TWO_YEARS': '2 Years (14% p.a)', 'THREE_YEARS': '3 Years (16% p.a)'};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Auto Invest'), backgroundColor: AppTheme.lightBg),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Toggle card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: _isEnabled ? AppTheme.primaryColor : Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: _isEnabled ? AppTheme.primaryColor : AppTheme.borderColor),
              ),
              child: Row(
                children: [
                  Icon(_isEnabled ? Icons.autorenew_rounded : Icons.pause_circle_outline, color: _isEnabled ? Colors.white : AppTheme.textSecondaryLight, size: 32),
                  const SizedBox(width: 16),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Auto-Invest', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: _isEnabled ? Colors.white : AppTheme.textPrimaryLight)),
                      Text(_isEnabled ? 'Active – Investing automatically' : 'Inactive – Tap to enable', style: TextStyle(color: _isEnabled ? Colors.white70 : AppTheme.textSecondaryLight, fontSize: 13)),
                    ],
                  )),
                  Switch(
                    value: _isEnabled,
                    activeColor: Colors.white,
                    activeTrackColor: AppTheme.secondaryColor,
                    onChanged: (v) => setState(() => _isEnabled = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Settings
            Text('Configuration', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.textPrimaryLight)),
            const SizedBox(height: 16),
            _settingCard('Monthly Investment Amount', child: Column(
              children: [
                Text('₹${_monthlyAmount.toStringAsFixed(0)}', style: GoogleFonts.outfit(fontSize: 30, fontWeight: FontWeight.w900, color: AppTheme.primaryColor)),
                Slider(value: _monthlyAmount, min: 500, max: 100000, activeColor: AppTheme.primaryColor, inactiveColor: AppTheme.borderColor, divisions: 199, onChanged: (v) => setState(() => _monthlyAmount = v)),
              ],
            )),
            const SizedBox(height: 16),
            _settingCard('Investment Plan', child: Column(
              children: plans.entries.map((e) => RadioListTile<String>(
                value: e.key,
                groupValue: _selectedPlan,
                title: Text(e.value, style: const TextStyle(fontWeight: FontWeight.w600)),
                activeColor: AppTheme.primaryColor,
                onChanged: (v) => setState(() => _selectedPlan = v!),
              )).toList(),
            )),
            const SizedBox(height: 16),
            _settingCard('Debit Day of Month', child: Wrap(
              spacing: 8, runSpacing: 8,
              children: List.generate(28, (i) => i + 1).map((d) => GestureDetector(
                onTap: () => setState(() => _dayOfMonth = d),
                child: Container(
                  width: 44, height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _dayOfMonth == d ? AppTheme.primaryColor : AppTheme.surfaceLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _dayOfMonth == d ? AppTheme.primaryColor : AppTheme.borderColor),
                  ),
                  child: Text('$d', style: TextStyle(fontWeight: FontWeight.bold, color: _dayOfMonth == d ? Colors.white : AppTheme.textPrimaryLight, fontSize: 12)),
                ),
              )).toList(),
            )),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  setState(() => _isEnabled = true);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Auto-Invest activated!'), backgroundColor: AppTheme.primaryColor, behavior: SnackBarBehavior.floating));
                },
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 18)),
                child: const Text('Save & Activate Auto-Invest', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _settingCard(String title, {required Widget child}) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.borderColor)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textSecondaryLight)),
      const SizedBox(height: 12),
      child,
    ]),
  );
}
