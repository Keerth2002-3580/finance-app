import 'package:flutter/material.dart';
import '../utils/theme.dart';
import 'package:google_fonts/google_fonts.dart';

class TaxReportScreen extends StatelessWidget {
  const TaxReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final rows = [
      {'month': 'April 2024', 'interest': '₹3,200', 'tds': '₹320'},
      {'month': 'May 2024', 'interest': '₹3,200', 'tds': '₹320'},
      {'month': 'June 2024', 'interest': '₹3,200', 'tds': '₹320'},
      {'month': 'July 2024', 'interest': '₹3,200', 'tds': '₹320'},
      {'month': 'August 2024', 'interest': '₹3,200', 'tds': '₹320'},
      {'month': 'September 2024', 'interest': '₹4,800', 'tds': '₹480'},
      {'month': 'October 2024', 'interest': '₹4,800', 'tds': '₹480'},
      {'month': 'November 2024', 'interest': '₹4,800', 'tds': '₹480'},
      {'month': 'December 2024', 'interest': '₹4,800', 'tds': '₹480'},
      {'month': 'January 2025', 'interest': '₹6,000', 'tds': '₹600'},
      {'month': 'February 2025', 'interest': '₹6,000', 'tds': '₹600'},
      {'month': 'March 2025', 'interest': '₹6,000', 'tds': '₹600'},
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tax Report (FY 2024-25)'),
        backgroundColor: AppTheme.lightBg,
        actions: [
          TextButton.icon(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Downloading PDF...'), behavior: SnackBarBehavior.floating, backgroundColor: AppTheme.primaryColor)),
            icon: const Icon(Icons.download_rounded, color: AppTheme.primaryColor),
            label: const Text('PDF', style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Summary cards
            Row(children: [
              Expanded(child: _card('Total Interest', '₹52,200', AppTheme.primaryColor, Icons.account_balance)),
              const SizedBox(width: 12),
              Expanded(child: _card('TDS Deducted', '₹5,220', Colors.orange, Icons.receipt_long)),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _card('Net Receivable', '₹46,980', Colors.green, Icons.price_check)),
              const SizedBox(width: 12),
              Expanded(child: _card('TDS Rate', '10%', Colors.indigo, Icons.percent)),
            ]),
            const SizedBox(height: 28),

            Text('Monthly Interest Statement', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.textPrimaryLight)),
            const SizedBox(height: 14),

            // Table
            Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.borderColor)),
              child: Column(
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(color: AppTheme.surfaceLight, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                    child: const Row(children: [
                      Expanded(flex: 3, child: Text('Month', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textPrimaryLight))),
                      Expanded(flex: 2, child: Text('Interest', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textPrimaryLight), textAlign: TextAlign.center)),
                      Expanded(flex: 2, child: Text('TDS (10%)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textPrimaryLight), textAlign: TextAlign.right)),
                    ]),
                  ),
                  ...rows.asMap().entries.map((e) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: e.key.isEven ? Colors.white : AppTheme.surfaceLight,
                      borderRadius: e.key == rows.length - 1 ? const BorderRadius.vertical(bottom: Radius.circular(20)) : BorderRadius.zero,
                    ),
                    child: Row(children: [
                      Expanded(flex: 3, child: Text(e.value['month']!, style: const TextStyle(fontSize: 13))),
                      Expanded(flex: 2, child: Text(e.value['interest']!, style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.primaryColor, fontSize: 13), textAlign: TextAlign.center)),
                      Expanded(flex: 2, child: Text(e.value['tds']!, style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.orange, fontSize: 13), textAlign: TextAlign.right)),
                    ]),
                  )),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppTheme.primaryColor.withOpacity(0.05), borderRadius: BorderRadius.circular(14), border: Border.all(color: AppTheme.primaryColor.withOpacity(0.2))),
              child: const Row(children: [
                Icon(Icons.info_outline, color: AppTheme.primaryColor, size: 18),
                SizedBox(width: 10),
                Expanded(child: Text('TDS is deducted as per Section 194A of the Income Tax Act. Form 26AS will reflect deducted TDS.', style: TextStyle(fontSize: 12, color: AppTheme.primaryColor))),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(String label, String value, Color color, IconData icon) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.borderColor)),
    child: Row(children: [
      Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: color, size: 20)),
      const SizedBox(width: 10),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: color)),
        Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondaryLight)),
      ]),
    ]),
  );
}
