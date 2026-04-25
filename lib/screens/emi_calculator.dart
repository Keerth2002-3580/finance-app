import 'package:flutter/material.dart';
import 'dart:math';
import '../utils/theme.dart';
import 'package:google_fonts/google_fonts.dart';

class EMICalculatorScreen extends StatefulWidget {
  const EMICalculatorScreen({super.key});
  @override
  State<EMICalculatorScreen> createState() => _EMICalculatorScreenState();
}

class _EMICalculatorScreenState extends State<EMICalculatorScreen> {
  double _loanAmount = 100000;
  double _interestRate = 10;
  double _tenureMonths = 24;

  double get _emi {
    final r = _interestRate / 12 / 100;
    final n = _tenureMonths;
    if (r == 0) return _loanAmount / n;
    return (_loanAmount * r * pow(1 + r, n)) / (pow(1 + r, n) - 1);
  }

  double get _totalPayable => _emi * _tenureMonths;
  double get _totalInterest => _totalPayable - _loanAmount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('EMI Calculator'), backgroundColor: AppTheme.lightBg),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Result card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.primaryColor, AppTheme.secondaryColor],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Column(
                children: [
                  const Text('Monthly EMI', style: TextStyle(color: Colors.white70, fontSize: 14)),
                  const SizedBox(height: 8),
                  Text(
                    '₹${_emi.toStringAsFixed(0)}',
                    style: GoogleFonts.outfit(color: Colors.white, fontSize: 42, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _infoBox('Principal', '₹${_loanAmount.toStringAsFixed(0)}'),
                      _infoBox('Interest', '₹${_totalInterest.toStringAsFixed(0)}'),
                      _infoBox('Total', '₹${_totalPayable.toStringAsFixed(0)}'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            _sliderCard('Loan Amount', _loanAmount, 10000, 5000000, '₹', (v) => setState(() => _loanAmount = v)),
            const SizedBox(height: 16),
            _sliderCard('Interest Rate (% p.a)', _interestRate, 1, 30, '%', (v) => setState(() => _interestRate = v)),
            const SizedBox(height: 16),
            _sliderCard('Tenure (Months)', _tenureMonths, 1, 360, ' mo', (v) => setState(() => _tenureMonths = v)),
          ],
        ),
      ),
    );
  }

  Widget _infoBox(String label, String value) => Column(
    children: [
      Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
      Text(label, style: const TextStyle(color: Colors.white60, fontSize: 11)),
    ],
  );

  Widget _sliderCard(String label, double value, double min, double max, String suffix, ValueChanged<double> onChanged) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: TextStyle(fontWeight: FontWeight.w600, color: theme.colorScheme.onSurface.withOpacity(0.7))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(color: AppTheme.surfaceLight, borderRadius: BorderRadius.circular(8), border: Border.all(color: AppTheme.borderColor)),
                child: Text('${value.toStringAsFixed(0)}$suffix', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
              ),
            ],
          ),
          Slider(value: value, min: min, max: max, activeColor: AppTheme.primaryColor, inactiveColor: AppTheme.borderColor, onChanged: onChanged),
        ],
      ),
    );
  }
}
