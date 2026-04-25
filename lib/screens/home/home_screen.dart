import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/wallet_provider.dart';
import '../../utils/theme.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:url_launcher/url_launcher.dart';
import '../kyc/kyc_screen.dart';
import 'package:google_fonts/google_fonts.dart';

class HomeScreen extends StatefulWidget {
  final Function(int)? onTabChanged;
  const HomeScreen({super.key, this.onTabChanged});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
    _animationController.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshData();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _refreshData() async {
    final wallet = Provider.of<WalletProvider>(context, listen: false);
    await Future.wait([
      wallet.fetchWalletData(),
      wallet.fetchTransactions(),
      wallet.fetchInvestmentPlans(),
      wallet.fetchMyInvestments(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final wallet = Provider.of<WalletProvider>(context);
    final theme = Theme.of(context);

    double totalInvested = wallet.investments.fold(0.0, (sum, inv) => sum + (double.tryParse(inv['amount'].toString()) ?? 0));
    double totalProfit = totalInvested * 0.12; 

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final url = Uri.parse('https://wa.me/919999999999'); 
          if (await canLaunchUrl(url)) {
            await launchUrl(url);
          }
        },
        backgroundColor: const Color(0xFF25D366),
        elevation: 0,
        highlightElevation: 0,
        child: const Icon(Icons.message, color: Colors.white),
      ),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            _buildAppBar(context, auth, theme),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildKYCCard(theme),
                    const SizedBox(height: 24),
                    ScaleTransition(
                      scale: CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
                      child: _buildBalanceSection(wallet, totalInvested, totalProfit),
                    ),
                    const SizedBox(height: 32),
                    _buildQuickActions(context, theme),
                    const SizedBox(height: 32),
                    _buildSectionHeader(theme, 'Portfolio Growth', () => widget.onTabChanged?.call(1)),
                    const SizedBox(height: 16),
                    _buildChartCard(theme),
                    const SizedBox(height: 32),
                    _buildSectionHeader(theme, 'Active Investments', () => widget.onTabChanged?.call(1)),
                    const SizedBox(height: 16),
                    _buildActiveInvestments(theme, wallet.investments),
                    const SizedBox(height: 32),
                    _buildSectionHeader(theme, 'Recent Activity', () => widget.onTabChanged?.call(3)),
                    const SizedBox(height: 16),
                    _buildRecentTransactions(theme, wallet.transactions),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context, AuthProvider auth, ThemeData theme) {
    return SliverAppBar(
      pinned: true,
      expandedHeight: 120,
      backgroundColor: theme.scaffoldBackgroundColor,
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Good Morning,', style: TextStyle(fontSize: 11, color: theme.colorScheme.onSurface.withOpacity(0.7))),
            Text(auth.userName ?? 'Investor', style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface)),
          ],
        ),
      ),
      actions: [
        IconButton(
          icon: Icon(Icons.notifications_outlined, color: theme.colorScheme.onSurface),
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No new notifications'), behavior: SnackBarBehavior.floating));
          },
        ),
        IconButton(
          icon: CircleAvatar(
            radius: 14,
            backgroundColor: AppTheme.primaryColor,
            child: Text(auth.userName?[0].toUpperCase() ?? 'U', style: const TextStyle(fontSize: 12, color: Colors.white)),
          ),
          onPressed: () => widget.onTabChanged?.call(4),
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildKYCCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.warningColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        children: [
          Icon(Icons.verified_user_outlined, color: AppTheme.warningColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('KYC Verification Pending', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: theme.colorScheme.onSurface)),
                Text('Complete it to unlock all limits', style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withOpacity(0.7))),
              ],
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const KYCScreen()));
            },
            child: Text('Verify Now', style: TextStyle(color: AppTheme.warningColor, fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }

  Widget _buildBalanceSection(WalletProvider wallet, double totalInvested, double totalProfit) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryColor, AppTheme.accentColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Total Balance', style: TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 8),
          Text(
            AppTheme.formatCurrency(wallet.balance),
            style: GoogleFonts.outfit(fontSize: 36, fontWeight: FontWeight.w900, color: Colors.white),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              _balanceStat('Invested', AppTheme.formatCurrency(totalInvested)),
              const SizedBox(width: 24),
              _balanceStat('Returns', '+${AppTheme.formatCurrency(totalProfit)}', color: AppTheme.secondaryColor),
            ],
          )
        ],
      ),
    );
  }

  Widget _balanceStat(String label, String value, {Color? color}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 12)),
        Text(value, style: TextStyle(color: color ?? Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
      ],
    );
  }

  Widget _buildQuickActions(BuildContext context, ThemeData theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _quickAction(theme, Icons.add_rounded, 'Add Cash', () => _showAddCash(context)),
        _quickAction(theme, Icons.arrow_upward_rounded, 'Withdraw', () => _showWithdraw(context)),
        _quickAction(theme, Icons.swap_horiz_rounded, 'Transfer', () => _showTransfer(context)),
        _quickAction(theme, Icons.rocket_launch_rounded, 'Invest', () => widget.onTabChanged?.call(2)),
      ],
    );
  }

  Widget _quickAction(ThemeData theme, IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: Icon(icon, color: AppTheme.primaryColor),
          ),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withOpacity(0.7))),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(ThemeData theme, String title, VoidCallback onSeeAll) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface)),
        TextButton(onPressed: onSeeAll, child: const Text('See All')),
      ],
    );
  }

  Widget _buildChartCard(ThemeData theme) {
    return Container(
      height: 200,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.borderColor),
      ),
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
                  colors: [AppTheme.primaryColor.withOpacity(0.3), AppTheme.primaryColor.withOpacity(0)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              spots: const [
                FlSpot(0, 3), FlSpot(2.6, 2), FlSpot(4.9, 5), FlSpot(6.8, 3.1), FlSpot(8, 4), FlSpot(9.5, 3), FlSpot(11, 4),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveInvestments(ThemeData theme, List investments) {
    if (investments.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        width: double.infinity,
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppTheme.borderColor),
        ),
        child: Column(
          children: [
            Icon(Icons.inventory_2_outlined, color: theme.colorScheme.onSurface.withOpacity(0.1), size: 48),
            const SizedBox(height: 16),
            Text('No active investments yet', style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.3))),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => widget.onTabChanged?.call(2),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              child: const Text('Start Investing'),
            )
          ],
        ),
      );
    }

    return SizedBox(
      height: 160,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: investments.length,
        separatorBuilder: (_, __) => const SizedBox(width: 16),
        itemBuilder: (context, index) {
          final inv = investments[index];
          return Container(
            width: 260,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(inv['plan']?['name'] ?? 'Growth Plan', style: TextStyle(fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface)),
                    Icon(Icons.trending_up, color: AppTheme.secondaryColor, size: 18),
                  ],
                ),
                const Spacer(),
                Text('Current Value', style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withOpacity(0.5))),
                Text(AppTheme.formatCurrency(double.parse(inv['amount'].toString())), style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface)),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: 0.6,
                    backgroundColor: theme.colorScheme.onSurface.withOpacity(0.05),
                    color: AppTheme.secondaryColor,
                    minHeight: 6,
                  ),
                )
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildRecentTransactions(ThemeData theme, List transactions) {
    if (transactions.isEmpty) return const SizedBox.shrink();

    final recent = transactions.take(3).toList();
    return Column(
      children: recent.map((tx) {
        final isAdd = tx['type'] == 'ADD_CASH';
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.borderColor),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: (isAdd ? AppTheme.secondaryColor : theme.colorScheme.onSurface).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(isAdd ? Icons.arrow_downward : Icons.arrow_upward, size: 18, color: isAdd ? AppTheme.secondaryColor : (theme.brightness == Brightness.dark ? Colors.white : Colors.black87)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tx['type'].toString().replaceAll('_', ' '), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: theme.colorScheme.onSurface)),
                    Text(DateFormat('MMM dd, yyyy').format(DateTime.parse(tx['createdAt'])), style: TextStyle(fontSize: 11, color: theme.colorScheme.onSurface.withOpacity(0.5))),
                  ],
                ),
              ),
              Text(
                '${isAdd ? '+' : '-'}${AppTheme.formatCurrency(double.parse(tx['amount'].toString()))}',
                style: TextStyle(fontWeight: FontWeight.bold, color: isAdd ? AppTheme.secondaryColor : theme.colorScheme.onSurface),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  void _showAddCash(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const _TransactionForm(title: 'Add Cash', action: 'Deposit'),
    );
  }

  void _showWithdraw(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const _TransactionForm(title: 'Withdraw Funds', action: 'Withdraw'),
    );
  }

  void _showTransfer(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const _TransactionForm(title: 'Transfer Money', action: 'Transfer', showRecipient: true),
    );
  }
}

class _TransactionForm extends StatefulWidget {
  final String title;
  final String action;
  final bool showRecipient;

  const _TransactionForm({required this.title, required this.action, this.showRecipient = false});

  @override
  State<_TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends State<_TransactionForm> {
  bool _isSubmitting = false;
  final _amountController = TextEditingController();
  final _recipientController = TextEditingController();

  void _handleSubmit() async {
    if (_amountController.text.isEmpty) return;
    
    setState(() => _isSubmitting = true);
    await Future.delayed(const Duration(seconds: 2));
    
    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${widget.action} request submitted successfully!'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppTheme.secondaryColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 32,
        top: 32, left: 24, right: 24,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: theme.colorScheme.onSurface.withOpacity(0.1), borderRadius: BorderRadius.circular(10)))),
          const SizedBox(height: 24),
          Text(widget.title, style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface)),
          const SizedBox(height: 8),
          Text('Enter the details for your ${widget.action.toLowerCase()}', style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.5))),
          const SizedBox(height: 32),
          if (widget.showRecipient) ...[
            TextField(
              controller: _recipientController,
              style: TextStyle(color: theme.colorScheme.onSurface),
              decoration: InputDecoration(
                labelText: 'Recipient ID',
                prefixIcon: const Icon(Icons.person_outline, color: AppTheme.primaryColor),
                filled: true,
                fillColor: theme.brightness == Brightness.dark ? AppTheme.cardColorDark : Colors.black.withOpacity(0.05),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 16),
          ],
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface),
            decoration: InputDecoration(
              prefixText: 'Rs. ',
              prefixStyle: const TextStyle(color: AppTheme.primaryColor),
              labelText: 'Amount',
              filled: true,
              fillColor: theme.brightness == Brightness.dark ? AppTheme.cardColorDark : Colors.black.withOpacity(0.05),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 32),
          SizedBox(
            height: 60,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _handleSubmit,
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                backgroundColor: AppTheme.primaryColor,
              ),
              child: _isSubmitting 
                ? const CircularProgressIndicator(color: Colors.white)
                : Text(widget.action, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}
