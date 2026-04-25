import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../providers/wallet_provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/theme.dart';
import 'package:intl/intl.dart';

class EarningsDetailScreen extends StatelessWidget {
  const EarningsDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final wallet = Provider.of<WalletProvider>(context);
    final transactions = wallet.transactions;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text('My Earnings (Comm + Salary)', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: AppTheme.textPrimary,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildBalanceSummary(wallet.balance),
            const SizedBox(height: 20),
            _buildTransactionList(transactions),
          ],
        ),
      ),
    );
  }

  Widget _buildBalanceSummary(double balance) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Column(
        children: [
          Text('Available to Withdraw', style: GoogleFonts.outfit(color: Colors.grey, fontSize: 14)),
          const SizedBox(height: 8),
          Text('LKR ${AppTheme.formatCurrency(balance)}', 
            style: GoogleFonts.outfit(fontSize: 32, fontWeight: FontWeight.w900, color: AppTheme.primaryColor)),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _summaryItem('This Month', 'LKR 45,250', Icons.trending_up, Colors.green),
              _summaryItem('Last Month', 'LKR 38,000', Icons.history, Colors.blue),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryItem(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 11)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
      ],
    );
  }

  Widget _buildTransactionList(List<dynamic> txs) {
    if (txs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40.0),
          child: Column(
            children: [
              Icon(Icons.history_rounded, size: 64, color: Colors.grey.shade300),
              const SizedBox(height: 16),
              Text('No earnings history yet', style: TextStyle(color: Colors.grey.shade500)),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Activity Log', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: txs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final tx = txs[index];
              final isComm = tx['type'] == 'COMMISSION';
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: (isComm ? Colors.green : Colors.blue).withOpacity(0.1), shape: BoxShape.circle),
                      child: Icon(isComm ? Icons.add_chart_rounded : Icons.payments_rounded, color: isComm ? Colors.green : Colors.blue, size: 24),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tx['description'] ?? (isComm ? 'Commission Received' : 'Salary Payout'), style: const TextStyle(fontWeight: FontWeight.bold)),
                          Text(tx['date'] != null ? DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.parse(tx['date'])) : 'Recently', style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
                        ],
                      ),
                    ),
                    Text('+ LKR ${AppTheme.formatCurrency(double.tryParse(tx['amount'].toString()) ?? 0.0)}', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.green)),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }
}

class ForecastDetailScreen extends StatelessWidget {
  final Map<String, dynamic>? stats;
  const ForecastDetailScreen({super.key, this.stats});

  @override
  Widget build(BuildContext context) {
    final forecastAmount = double.tryParse(stats?['pendingCommissionForecast'].toString() ?? '0') ?? 0.0;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: Text('Commission Forecast', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: AppTheme.textPrimary,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildForecastHeader(forecastAmount),
            const SizedBox(height: 24),
            _buildForecastBreakdown(),
          ],
        ),
      ),
    );
  }

  Widget _buildForecastHeader(double total) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [Color(0xFF0F172A), Color(0xFF1E293B)]),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(40)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), shape: BoxShape.circle),
            child: const Icon(Icons.auto_graph_rounded, color: Colors.cyanAccent, size: 32),
          ),
          const SizedBox(height: 16),
          Text('ESTIMATED UPCOMING', style: GoogleFonts.outfit(color: Colors.white54, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 2)),
          const SizedBox(height: 8),
          Text('LKR ${AppTheme.formatCurrency(total)}', style: GoogleFonts.outfit(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          Text('Calculated based on pending customer investments', style: TextStyle(color: Colors.white38, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildForecastBreakdown() {
    // Dummy breakdown data for now
    final breakdowns = [
      {'title': 'Direct Commission', 'amount': 'LKR 12,500', 'status': 'Verifying', 'date': 'Due 30 Mar'},
      {'title': 'Performance Bonus', 'amount': 'LKR 5,000', 'status': 'Pending', 'date': 'Due 05 Apr'},
      {'title': 'Referral Override', 'amount': 'LKR 2,400', 'status': 'Awaiting Action', 'date': 'Due 05 Apr'},
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Forecast Breakdown', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          ...breakdowns.map((item) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(item['title']!, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    Text(item['amount']!, style: GoogleFonts.outfit(fontWeight: FontWeight.w900, color: AppTheme.primaryColor)),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.access_time_filled_rounded, size: 14, color: Colors.orange),
                        const SizedBox(width: 6),
                        Text(item['status']!, style: const TextStyle(color: Colors.orange, fontSize: 12, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    Text(item['date']!, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                  ],
                ),
              ],
            ),
          )).toList(),
          const SizedBox(height: 40),
          _buildInfoNote(),
        ],
      ),
    );
  }

  Widget _buildInfoNote() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.cyanAccent.withOpacity(0.05), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.cyanAccent.withOpacity(0.2))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded, size: 18, color: Colors.cyan),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Forecasts are estimates and subject to final audit by the treasury department upon investment approval.',
              style: TextStyle(color: Colors.blueGrey.shade700, fontSize: 12, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
