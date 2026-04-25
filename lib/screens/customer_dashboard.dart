import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/wallet_provider.dart';
import '../utils/theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'investment_calculator.dart';
import 'withdrawal_screen.dart';
import 'support/support_screen.dart';
// import 'goal_savings_screen.dart'; // Removed
import 'referral/referral_screen.dart';
import 'modals/add_cash_modal.dart';
import 'modals/withdraw_modal.dart';
import 'modals/invest_flow_modal.dart';
import 'profile/profile_screen.dart';
import 'notifications/notifications_screen.dart';
import 'portfolio/portfolio_screen.dart';
import 'transactions/transactions_screen.dart';
import '../services/statement_service.dart';
import 'main_screen.dart';

class CustomerDashboard extends StatefulWidget {
  const CustomerDashboard({super.key});

  @override
  State<CustomerDashboard> createState() => _CustomerDashboardState();
}

class _CustomerDashboardState extends State<CustomerDashboard> {
  final PageController _promoController = PageController();
  int _currentPromo = 0;
  Timer? _promoTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final wallet = Provider.of<WalletProvider>(context, listen: false);
      final auth = Provider.of<AuthProvider>(context, listen: false);
      wallet.fetchWalletData();
      wallet.fetchMyInvestments();
      wallet.fetchInvestmentPlans();
      wallet.fetchPromos();
      wallet.startPolling();
      auth.fetchAnnouncements();
      _startPromoTimer();
    });
  }

  void _startPromoTimer() {
    _promoTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      final wallet = Provider.of<WalletProvider>(context, listen: false);
      if (wallet.promos.isEmpty) return;
      if (_promoController.hasClients) {
        int next = (_currentPromo + 1) % wallet.promos.length;
        _promoController.animateToPage(next, duration: const Duration(milliseconds: 800), curve: Curves.easeInOut);
      }
    });
  }

  @override
  void dispose() {
    _promoTimer?.cancel();
    _promoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final wallet = Provider.of<WalletProvider>(context);
    
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: RefreshIndicator(
        onRefresh: () => wallet.refreshDashboardData(),
        color: AppTheme.primaryColor,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              _buildModernHeader(),
              _buildWelcomeSection(auth, wallet),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    _buildMainWalletCard(wallet),
                    const SizedBox(height: 24),
                    Text('Quick Actions', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B))),
                    const SizedBox(height: 16),
                    _buildImageStyleQuickActions(context),
                    const SizedBox(height: 24),
                    _buildStatsRow(wallet),
                    const SizedBox(height: 24),
                    _buildPromosCarousel(wallet),
                    const SizedBox(height: 24),
                    _buildRecentTransactions(wallet),
                    const SizedBox(height: 24),
                    _buildRecommendedPlans(wallet),
                    const SizedBox(height: 24),
                    _buildKYCStatus(auth),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModernHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => Scaffold.of(context).openDrawer(),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: const Color(0xFFEDF7ED), shape: BoxShape.circle),
              child: const Icon(Icons.grid_view_rounded, color: Color(0xFF2E7D32), size: 20),
            ),
          ),
          GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
                border: Border.all(color: Colors.grey.shade100),
              ),
              child: Stack(
                children: [
                  const Icon(Icons.notifications_none_rounded, color: Color(0xFF1E293B)),
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: Colors.red, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWelcomeSection(AuthProvider auth, WalletProvider wallet) {
    String tier = 'Starter Investor';
    if (wallet.totalInvested >= 500000) {
      tier = 'Platinum Investor';
    } else if (wallet.totalInvested >= 200000) {
      tier = 'Gold Investor';
    } else if (wallet.totalInvested >= 100000) {
      tier = 'Silver Investor';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.eco_rounded, color: Color(0xFF458F49), size: 24),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Hello ${auth.userName?.split(' ').first ?? 'Customer'}',
                        style: GoogleFonts.outfit(fontSize: 32, fontWeight: FontWeight.w900, color: const Color(0xFF1E293B)),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: const Color(0xFFEDF7ED), borderRadius: BorderRadius.circular(20)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.verified_user_rounded, color: Color(0xFF2E7D32), size: 14),
                      const SizedBox(width: 6),
                      Text(tier, style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF2E7D32))),
                    ],
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
            child: Stack(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFEDF7ED), width: 2),
                    color: const Color(0xFFF8F9FA),
                  ),
                  child: Center(
                    child: Text(
                      auth.userName?[0].toUpperCase() ?? 'C',
                      style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF2E7D32)),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 2,
                  right: 2,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(color: const Color(0xFF00C853), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainWalletCard(WalletProvider wallet) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: const Color(0xFF121926),
        borderRadius: BorderRadius.circular(40),
        boxShadow: [BoxShadow(color: const Color(0xFF121926).withOpacity(0.2), blurRadius: 30, offset: const Offset(0, 15))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('WALLET BALANCE', style: GoogleFonts.outfit(color: Colors.white60, fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 1.2)),
              const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF00C853), size: 28),
            ],
          ),
          const SizedBox(height: 12),
          Text(AppTheme.formatCurrency(wallet.balance), style: GoogleFonts.outfit(color: Colors.white, fontSize: 42, fontWeight: FontWeight.w800)),
          const SizedBox(height: 32),
          Row(
            children: [
              _imageActionButton(Icons.add, 'Add Cash', () {
                showModalBottomSheet(context: context, useRootNavigator: true, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (ctx) => const AddCashModal());
              }),
              const SizedBox(width: 12),
              _imageActionButton(Icons.call_made_rounded, 'Withdraw', () {
                showModalBottomSheet(context: context, useRootNavigator: true, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (ctx) => const WithdrawModal());
              }),
              const SizedBox(width: 12),
              _imageActionButton(Icons.rocket_launch_rounded, 'Invest', () {
                showModalBottomSheet(context: context, useRootNavigator: true, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (ctx) => const InvestFlowModal());
              }, isAccent: true),
            ],
          )
        ],
      ),
    );
  }

  Widget _imageActionButton(IconData icon, String label, VoidCallback onTap, {bool isAccent = false}) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isAccent ? const Color(0xFF2D3748) : const Color(0xFF2D3748).withOpacity(0.5),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: 6),
              Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImageStyleQuickActions(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _imageQuickAction(Icons.grid_view_rounded, 'Calculator', const Color(0xFFE3F2FD), const Color(0xFF2196F3), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InvestmentCalculatorScreen()))),
        _imageQuickAction(Icons.card_giftcard_rounded, 'Referral', const Color(0xFFFCE4EC), const Color(0xFFE91E63), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReferralScreen()))),
        _imageQuickAction(Icons.headset_mic_rounded, 'Support', const Color(0xFFF3E5F5), const Color(0xFF9C27B0), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen()))),
      ],
    );
  }

  Widget _imageQuickAction(IconData icon, String label, Color bgColor, Color iconColor, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade100)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(height: 8),
            Text(label, style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey[700])),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsRow(WalletProvider wallet) {
    return Row(
      children: [
        _imageStatCard('Invested', wallet.totalInvested, const Color(0xFFE0F2F1), const Color(0xFF00897B), Icons.trending_up_rounded),
        const SizedBox(width: 16),
        _imageStatCard('Pending', wallet.pendingInvestmentsAmount, const Color(0xFFFFF3E0), const Color(0xFFFB8C00), Icons.history_rounded),
      ],
    );
  }

  Widget _imageStatCard(String label, double amount, Color bgColor, Color iconColor, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.grey.shade100)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(height: 16),
            Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 13, fontWeight: FontWeight.w500)),
            const SizedBox(height: 4),
            Text(AppTheme.formatCurrency(amount), style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B))),
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendedPlans(WalletProvider wallet) {
    if (wallet.plans.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Recommended Plans', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B))),
            TextButton(
              onPressed: () {
                MainScreen.of(context)?.switchTab(2);
              },
              child: const Text('View All', style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 160,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: wallet.plans.take(3).length,
            itemBuilder: (context, index) {
              final plan = wallet.plans[index];
              return _recommendedPlanCard(plan);
            },
          ),
        ),
      ],
    );
  }

  Widget _recommendedPlanCard(dynamic plan) {
    return Container(
      width: 280,
      margin: const EdgeInsets.only(right: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(plan['name'] ?? 'Premium Growth', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: AppTheme.primaryColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                child: Text('${plan['monthlyReturn']}% ROI', style: const TextStyle(color: AppTheme.primaryColor, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Min Investment: Rs.${plan['minInvestment']}',
            style: TextStyle(color: Colors.grey[600], fontSize: 12),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  useRootNavigator: true,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (ctx) => InvestFlowModal(initialPlan: plan),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF0FDF4),
                foregroundColor: AppTheme.primaryColor,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Invest Now', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKYCStatus(AuthProvider auth) {
    final status = auth.kycStatus ?? 'NOT_SUBMITTED';
    Color color = Colors.grey;
    String label = 'KYC Not Submitted';
    IconData icon = Icons.info_outline;

    if (status == 'PENDING') { color = Colors.orange; label = 'KYC Under Review'; icon = Icons.hourglass_top_rounded; }
    if (status == 'VERIFIED') { color = AppTheme.successColor; label = 'Verified Account'; icon = Icons.verified_rounded; }
    if (status == 'REJECTED') { color = Colors.red; label = 'KYC Verification Failed'; icon = Icons.error_outline; }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.grey.shade100)),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Identity Status', style: TextStyle(color: Colors.grey[500], fontSize: 11)),
              Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14)),
            ],
          ),
          const Spacer(),
          if (status == 'NOT_SUBMITTED' || status == 'REJECTED')
            const Icon(Icons.arrow_forward_ios_rounded, color: Colors.grey, size: 14),
        ],
      ),
    );
  }

  Widget _buildPromosCarousel(WalletProvider wallet) {
    if (wallet.promos.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Special Invest', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B))),
        const SizedBox(height: 16),
        SizedBox(
          height: 160,
          child: PageView.builder(
            controller: _promoController,
            onPageChanged: (idx) => setState(() => _currentPromo = idx),
            itemCount: wallet.promos.length,
            itemBuilder: (context, index) {
              final promo = wallet.promos[index];
              return Container(
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: LinearGradient(colors: [AppTheme.primaryColor, AppTheme.primaryColor.withOpacity(0.8)]),
                ),
                child: Stack(
                  children: [
                    Positioned(right: -20, top: -20, child: Icon(Icons.stars_rounded, color: Colors.white.withOpacity(0.1), size: 150)),
                    Positioned(
                      right: 12,
                      top: 12,
                      child: IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, color: Colors.white70, size: 20),
                        onPressed: () async {
                           final ok = await wallet.deletePromo(promo['id']);
                           if (ok) {
                             ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Promo deleted successfully')));
                           }
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                            child: const Text('NEW PROMO', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(height: 12),
                          Text(promo['title'] ?? 'Grow Faster', style: GoogleFonts.outfit(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text(promo['description'] ?? 'Exclusive bonus for premium members', style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 13)),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(wallet.promos.length, (index) => Container(
            width: 6, height: 6, margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(shape: BoxShape.circle, color: _currentPromo == index ? AppTheme.primaryColor : Colors.grey[300]),
          )),
        ),
      ],
    );
  }

  Widget _buildRecentTransactions(WalletProvider wallet) {
    final recent = wallet.transactions.take(3).toList();
    if (recent.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Recent Activities', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B))),
            TextButton(
              onPressed: () => MainScreen.of(context)?.switchTab(3),
              child: const Text('View History', style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...recent.map((tx) => Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade100)),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: (tx['type'] == 'WITHDRAWAL' || tx['type'] == 'INVESTMENT') ? Colors.red.shade50 : Colors.green.shade50, shape: BoxShape.circle),
                child: Icon(
                  tx['type'] == 'DEPOSIT' ? Icons.add_circle_outline_rounded : (tx['type'] == 'WITHDRAWAL' ? Icons.remove_circle_outline_rounded : Icons.rocket_launch_rounded),
                  color: (tx['type'] == 'WITHDRAWAL' || tx['type'] == 'INVESTMENT') ? Colors.red : Colors.green,
                  size: 20,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tx['type'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    Text(tx['status'], style: TextStyle(color: Colors.grey[500], fontSize: 11)),
                  ],
                ),
              ),
              Text(
                '${(tx['type'] == 'WITHDRAWAL' || tx['type'] == 'INVESTMENT') ? '-' : '+'} Rs.${tx['amount']}',
                style: TextStyle(fontWeight: FontWeight.bold, color: (tx['type'] == 'WITHDRAWAL' || tx['type'] == 'INVESTMENT') ? Colors.red : Colors.green),
              ),
            ],
          ),
        )).toList(),
      ],
    );
  }
}
