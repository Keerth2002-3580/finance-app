import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/wallet_provider.dart';
import '../../utils/theme.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';

class PortfolioScreen extends StatefulWidget {
  const PortfolioScreen({super.key});

  @override
  State<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends State<PortfolioScreen> {
  String selectedFilter = '1M';

  @override
  Widget build(BuildContext context) {
    final wallet = Provider.of<WalletProvider>(context);
    final theme = Theme.of(context);
    
    // Data Calculations
    final activeInvestments = wallet.investments.where((inv) => inv['status'] == 'ADMIN_APPROVED').toList();
    final pendingInvestments = wallet.investments.where((inv) => inv['status'] == 'PENDING' || inv['status'] == 'AWAITING_PROOF').toList();
    
    double totalInvested = activeInvestments.fold(0.0, (sum, inv) => sum + (double.tryParse(inv['amount'].toString()) ?? 0));
    double monthlyProfit = activeInvestments.fold(0.0, (sum, inv) {
      double amt = double.tryParse(inv['amount'].toString()) ?? 0;
      double roi = double.tryParse(inv['plan']['monthlyReturn'].toString()) ?? 0;
      return sum + (amt * roi / 100);
    });

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        title: Text('My Portfolio', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
      ),
      body: RefreshIndicator(
        onRefresh: () => wallet.refreshDashboardData(),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSummaryHeader(totalInvested, monthlyProfit, wallet.balance),
                const SizedBox(height: 32),
                
                _buildSectionHeader('Performance', theme),
                const SizedBox(height: 16),
                _buildFilters(theme),
                const SizedBox(height: 24),
                _buildLargeChart(),
                const SizedBox(height: 32),

                if (pendingInvestments.isNotEmpty) ...[
                  _buildSectionHeader('Pending Approvals ⏳', theme),
                  const SizedBox(height: 16),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: pendingInvestments.length,
                    itemBuilder: (context, index) => _buildInvestmentCard(pendingInvestments[index], theme, isPending: true),
                  ),
                  const SizedBox(height: 32),
                ],
                
                _buildSectionHeader('Active Investments ✅', theme),
                const SizedBox(height: 16),
                activeInvestments.isEmpty 
                  ? _buildEmptyState('No active investments yet.')
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: activeInvestments.length,
                      itemBuilder: (context, index) => _buildInvestmentCard(activeInvestments[index], theme),
                    ),
                
                const SizedBox(height: 32),
                _buildSectionHeader('Upcoming Profit Payments', theme),
                const SizedBox(height: 16),
                _buildProfitTimeline(activeInvestments, theme),
                
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, ThemeData theme) {
    return Text(title, style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface));
  }

  Widget _buildSummaryHeader(double totalInv, double monthlyProf, double walletBal) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppTheme.textPrimary,
            borderRadius: BorderRadius.circular(32),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Total Invested Balance', style: TextStyle(color: Colors.white70, fontSize: 14)),
              const SizedBox(height: 8),
              Text(AppTheme.formatCurrency(totalInv), style: GoogleFonts.outfit(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _summaryMini('Monthly Profit', AppTheme.formatCurrency(monthlyProf)),
                  _summaryMini('Wallet Balance', AppTheme.formatCurrency(walletBal)),
                ],
              )
            ],
          ),
        ),
      ],
    );
  }

  Widget _summaryMini(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 11)),
        Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
      ],
    );
  }

  Widget _buildFilters(ThemeData theme) {
    final filters = ['1W', '1M', '3M', '6M', '1Y', 'ALL'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((f) {
          bool isSelected = selectedFilter == f;
          return GestureDetector(
            onTap: () => setState(() => selectedFilter = f),
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.primaryColor : theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isSelected ? AppTheme.primaryColor : AppTheme.borderColor),
              ),
              child: Text(
                f,
                style: TextStyle(
                  color: isSelected ? Colors.white : theme.colorScheme.onSurface.withOpacity(0.4),
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  fontSize: 12,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildLargeChart() {
    return Container(
      height: 200,
      width: double.infinity,
      padding: const EdgeInsets.only(top: 20),
      child: LineChart(
        LineChartData(
          gridData: const FlGridData(show: false),
          titlesData: const FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              isCurved: true,
              color: AppTheme.primaryColor,
              barWidth: 4,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [AppTheme.primaryColor.withOpacity(0.2), AppTheme.primaryColor.withOpacity(0)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              spots: const [
                FlSpot(0, 10), FlSpot(1, 15), FlSpot(2, 13), FlSpot(3, 22), FlSpot(4, 20), FlSpot(5, 28), FlSpot(6, 35),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInvestmentCard(Map<String, dynamic> inv, ThemeData theme, {bool isPending = false}) {
    final plan = inv['plan'];
    final amount = double.tryParse(inv['amount'].toString()) ?? 0;
    final roi = double.tryParse(plan['monthlyReturn'].toString()) ?? 0;
    final monthly = amount * roi / 100;
    
    DateTime startDate = DateTime.now();
    if (inv['startDate'] != null) startDate = DateTime.parse(inv['startDate']);
    
    // Maturity Calculation
    int durationMonths = 12;
    if (plan['duration'] == 'TWO_YEARS') durationMonths = 24;
    if (plan['duration'] == 'THREE_YEARS') durationMonths = 36;
    
    final maturityDate = startDate.add(Duration(days: durationMonths * 30));
    final daysLeft = maturityDate.difference(DateTime.now()).inDays;
    final progress = (DateTime.now().difference(startDate).inDays / (durationMonths * 30)).clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isPending ? Colors.orange.withOpacity(0.3) : AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(plan['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text(AppTheme.formatCurrency(amount), style: TextStyle(color: isPending ? Colors.orange : AppTheme.primaryColor, fontWeight: FontWeight.w600)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: (isPending ? Colors.orange : Colors.green).withOpacity(0.1), 
                  borderRadius: BorderRadius.circular(10)
                ),
                child: Text(
                  isPending ? 'Processing' : '+$roi% p.m', 
                  style: TextStyle(color: isPending ? Colors.orange : Colors.green, fontSize: 12, fontWeight: FontWeight.bold)
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _infoMini('Monthly Profit', AppTheme.formatCurrency(monthly)),
              _infoMini(isPending ? 'Estimated Start' : 'Maturity Date', isPending ? 'Awaiting Approval' : DateFormat('dd MMM yyyy').format(maturityDate)),
            ],
          ),
          if (!isPending) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
                valueColor: const AlwaysStoppedAnimation(AppTheme.primaryColor),
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('$daysLeft days remaining', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                Text('${(progress * 100).toInt()}% completed', style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            )
          ] else ...[
            const SizedBox(height: 16),
            const Text('🚀 Your investment will start once admin verifies the payment.', style: TextStyle(fontSize: 11, color: Colors.orange, fontStyle: FontStyle.italic)),
          ]
        ],
      ),
    );
  }

  Widget _infoMini(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 11)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
      ],
    );
  }

  Widget _buildProfitTimeline(List<dynamic> activeInv, ThemeData theme) {
    if (activeInv.isEmpty) return _buildEmptyState('No upcoming payments.');
    
    // Simplified logic: next 15th of the month
    DateTime now = DateTime.now();
    DateTime nextPayment = DateTime(now.year, now.month, 15);
    if (now.day > 15) nextPayment = DateTime(now.year, now.month + 1, 15);

    double totalProf = activeInv.fold(0.0, (sum, inv) {
        double amt = double.tryParse(inv['amount'].toString()) ?? 0;
        double roi = double.tryParse(inv['plan']['monthlyReturn'].toString()) ?? 0;
        return sum + (amt * roi / 100);
    });

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withOpacity(0.03),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.primaryColor.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(color: AppTheme.primaryColor, shape: BoxShape.circle),
            child: const Icon(Icons.calendar_month_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Next Profit Credit', style: TextStyle(color: Colors.grey, fontSize: 12)),
                Text(DateFormat('MMMM 15, yyyy').format(nextPayment), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text('Estimated', style: TextStyle(color: Colors.grey, fontSize: 11)),
              Text(AppTheme.formatCurrency(totalProf), style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildEmptyState(String msg) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: [
            Icon(Icons.inventory_2_outlined, size: 48, color: Colors.grey.withOpacity(0.3)),
            const SizedBox(height: 12),
            Text(msg, style: TextStyle(color: Colors.grey.withOpacity(0.5))),
          ],
        ),
      ),
    );
  }
}
