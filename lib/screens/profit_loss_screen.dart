import 'package:flutter/material.dart';
import '../utils/theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';

class ProfitLossScreen extends StatelessWidget {
  const ProfitLossScreen({super.key});

  static const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  static const earnings = [3200.0, 4100.0, 3800.0, 5200.0, 4800.0, 6000.0, 5500.0, 7200.0, 6800.0, 8100.0, 7500.0, 9200.0];

  @override
  Widget build(BuildContext context) {
    final totalEarned = earnings.reduce((a, b) => a + b);
    final bestMonth = earnings.reduce((a, b) => a > b ? a : b);
    return Scaffold(
      appBar: AppBar(title: const Text('Profit & Loss'), backgroundColor: AppTheme.lightBg),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: _summaryCard('Total Earned', '₹${totalEarned.toStringAsFixed(0)}', Icons.trending_up_rounded, AppTheme.primaryColor)),
              const SizedBox(width: 12),
              Expanded(child: _summaryCard('Best Month', '₹${bestMonth.toStringAsFixed(0)}', Icons.emoji_events_rounded, Colors.amber)),
            ]),
            const SizedBox(height: 28),
            Text('Monthly Earnings', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.textPrimaryLight)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: AppTheme.borderColor)),
              height: 280,
              child: BarChart(BarChartData(
                barTouchData: BarTouchData(enabled: true),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (v, _) => Text(months[v.toInt()], style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w600)))),
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barGroups: earnings.asMap().entries.map((e) => BarChartGroupData(
                  x: e.key,
                  barRods: [BarChartRodData(
                    toY: e.value,
                    color: e.value == bestMonth ? AppTheme.accentColor : AppTheme.primaryColor,
                    width: 16,
                    borderRadius: BorderRadius.circular(6),
                  )],
                )).toList(),
              )),
            ),
            const SizedBox(height: 24),
            Text('Monthly Breakdown', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.textPrimaryLight)),
            const SizedBox(height: 12),
            ...earnings.asMap().entries.map((e) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.borderColor)),
              child: Row(children: [
                Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: AppTheme.surfaceLight, borderRadius: BorderRadius.circular(8)), child: Text(months[e.key], style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor))),
                const SizedBox(width: 12),
                Expanded(child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(value: e.value / bestMonth, color: AppTheme.primaryColor, backgroundColor: AppTheme.borderColor, minHeight: 8),
                )),
                const SizedBox(width: 12),
                Text('₹${e.value.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              ]),
            )),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard(String label, String value, IconData icon, Color color) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.borderColor)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: color, size: 28),
      const SizedBox(height: 10),
      Text(value, style: GoogleFonts.outfit(fontWeight: FontWeight.w900, fontSize: 20, color: AppTheme.textPrimaryLight)),
      Text(label, style: const TextStyle(color: AppTheme.textSecondaryLight, fontSize: 12)),
    ]),
  );
}
