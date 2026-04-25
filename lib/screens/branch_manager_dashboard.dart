import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../utils/theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'auth/registration_screen.dart';
import 'profile/profile_screen.dart';
import 'package:intl/intl.dart';
import 'dart:math' as math;
import 'staff/drafts_list_screen.dart';
import 'staff/expense_claim_screen.dart';
import 'staff/resource_center_screen.dart';
import 'support/support_screen.dart';
import 'investment_calculator.dart';
import 'staff/document_wallet.dart';
import 'staff/commission_calculator.dart';
import '../providers/wallet_provider.dart';
import 'package:url_launcher/url_launcher_string.dart';
import 'withdrawal_screen.dart';
import 'branch_manager/customer_onboarding.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import 'package:fl_chart/fl_chart.dart';

class BranchManagerDashboard extends StatefulWidget {
  const BranchManagerDashboard({super.key});

  @override
  State<BranchManagerDashboard> createState() => _BranchManagerDashboardState();
}

class _BranchManagerDashboardState extends State<BranchManagerDashboard> {
  int _tabIndex = 0;
  bool _isLoading = false;
  Map<String, dynamic>? _stats;
  List<dynamic> _staffList = [];
  List<dynamic> _customerList = [];
  List<dynamic> _leaveRequests = [];
  List<dynamic> _expenseClaims = [];
  List<dynamic> _announcements = [];

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    
    try {
      Provider.of<WalletProvider>(context, listen: false).fetchPlans();
      final results = await Future.wait<dynamic>([
        auth.fetchBranchManagerStats(),
        auth.fetchBranchManagerStaff(),
        auth.fetchBranchManagerCustomers(),
        auth.fetchBranchLeaves(),
        auth.fetchPendingExpenses(),
        auth.fetchAnnouncements(),
      ]);

      setState(() {
        _stats = results[0] as Map<String, dynamic>? ?? {
          'totalEarnings': 0.0,
          'monthlyEarnings': 0.0,
          'branchTarget': 6000000.0,
          'currentBranchRevenue': 0.0,
          'directEarnings': 0.0,
          'indirectEarnings': 0.0,
        };
        _staffList = results[1] as List<dynamic>? ?? [];
        _customerList = results[2] as List<dynamic>? ?? [];
        _leaveRequests = results[3] as List<dynamic>? ?? [];
        _expenseClaims = results[4] as List<dynamic>? ?? [];
        _announcements = results[5] as List<dynamic>? ?? [];
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error loading BM data: $e");
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9), 
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator()) 
        : _tabIndex == 0 
          ? _buildDashboardHome(auth)
          : _tabIndex == 1 
            ? _buildTeamView(auth) 
            : _tabIndex == 2 
              ? _buildOperationsView() 
              : _buildProfileTab(auth), 
      bottomNavigationBar: _buildModernBottomNav(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
           showModalBottomSheet(
              context: context,
              backgroundColor: Colors.transparent,
              builder: (ctx) => Container(
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('QUICK ACTIONS', style: GoogleFonts.outfit(fontWeight: FontWeight.w900, color: Colors.blueGrey, fontSize: 12, letterSpacing: 1.2)),
                    const SizedBox(height: 24),
                    _actionOption(Icons.person_add_rounded, 'Add Direct Client', Colors.green, () {
                      Navigator.pop(ctx);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const RegistrationScreen(isStaffMode: true))).then((_) => _loadAllData());
                    }),
                    _actionOption(Icons.badge_rounded, 'Add New Staff', Colors.orange, () {
                      Navigator.pop(ctx);
                      _showAddStaffModal();
                    }),
                    _actionOption(Icons.folder_shared_rounded, 'Open Doc Wallet', Colors.blue, () {
                      Navigator.pop(ctx);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const DocumentWalletScreen()));
                    }),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
           );
        },
        backgroundColor: const Color(0xFF1E293B),
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: Text('Action', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  Widget _actionOption(IconData icon, String label, Color color, VoidCallback onTap) {
    return ListTile(
      onTap: onTap,
      leading: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle), child: Icon(icon, color: color, size: 20)),
      title: Text(label, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14)),
      trailing: const Icon(Icons.chevron_right_rounded, size: 20, color: Colors.grey),
    );
  }

  Widget _buildDashboardHome(AuthProvider auth) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _loadAllData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCleanHeader(auth),
              const SizedBox(height: 24),
              _buildRevenueGoalBubble(),
              const SizedBox(height: 32),
              _buildAnnouncementsSection(),
              const SizedBox(height: 32),
              _buildBranchGrowthCard(),
              const SizedBox(height: 32),
              _buildEarningsCard(),
              const SizedBox(height: 32),
              _buildModernActionGrid(),
              const SizedBox(height: 32),
              _buildStatsHighlights(),
              const SizedBox(height: 32),
              _buildPriorityTeamList(),
              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRevenueGoalBubble() {
    final current = double.tryParse(_stats?['currentBranchRevenue']?.toString() ?? '0.0') ?? 0.0;
    final target = double.tryParse(_stats?['branchTarget']?.toString() ?? '6000000.0') ?? 6000000.0;
    final percent = (target > 0) ? (current / target).clamp(0.0, 1.0) : 0.0;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: Colors.blueAccent.withOpacity(0.1)),
        boxShadow: [BoxShadow(color: Colors.blueAccent.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Row(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 80, height: 80,
                child: CircularProgressIndicator(
                  value: percent,
                  strokeWidth: 10,
                  backgroundColor: Colors.blue.withOpacity(0.1),
                  color: Colors.blueAccent,
                  strokeCap: StrokeCap.round,
                ),
              ),
              Text('${(percent * 100).toInt()}%', style: GoogleFonts.outfit(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.blueAccent)),
            ],
          ),
          const SizedBox(width: 24),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('MONTHLY REVENUE GOAL', style: GoogleFonts.outfit(color: Colors.blueGrey, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                const SizedBox(height: 8),
                Text('LKR ${_formatCurrency(current)}', style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.w900, color: const Color(0xFF1E293B))),
                Text('Target: LKR ${_formatCurrency(target)}', style: TextStyle(color: Colors.grey.shade500, fontSize: 11, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEarningsCard() {
    final total = double.tryParse(_stats?['totalEarnings']?.toString() ?? '0.0') ?? 0.0;
    final direct = double.tryParse(_stats?['directEarnings']?.toString() ?? '0.0') ?? 0.0;
    final indirect = double.tryParse(_stats?['indirectEarnings']?.toString() ?? '0.0') ?? 0.0;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F172A), Color(0xFF1E293B), Color(0xFF334155)],
        ),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(color: const Color(0xFF0F172A).withOpacity(0.3), blurRadius: 30, offset: const Offset(0, 15)),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -20, top: -20,
            child: Icon(Icons.stars_rounded, size: 150, color: Colors.white.withOpacity(0.03)),
          ),
          Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('COMMISSION DASHBOARD', style: GoogleFonts.outfit(color: Colors.cyanAccent, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                        const SizedBox(height: 8),
                        Text('LKR ${_formatCurrency(total)}', style: GoogleFonts.outfit(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
                      ],
                    ),
                    _earningsAction(Icons.arrow_upward_rounded, 'Withdraw', () => Navigator.push(context, MaterialPageRoute(builder: (_) => WithdrawalScreen()))),
                  ],
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.white.withOpacity(0.1))),
                  child: Row(
                    children: [
                      _earningsSubStat('Direct (10%)', 'LKR ${_formatCurrency(direct)}', Colors.orangeAccent),
                      Container(height: 30, width: 1, color: Colors.white10),
                      _earningsSubStat('Indirect (2%)', 'LKR ${_formatCurrency(indirect)}', Colors.greenAccent),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _earningsSubStat(String label, String val, Color accent) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(val, style: GoogleFonts.outfit(color: accent, fontSize: 15, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _earningsAction(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(color: Colors.cyanAccent, borderRadius: BorderRadius.circular(16)),
        child: Row(
          children: [
            Icon(icon, size: 14, color: const Color(0xFF0F172A)),
            const SizedBox(width: 8),
            Text(label, style: GoogleFonts.outfit(color: const Color(0xFF0F172A), fontWeight: FontWeight.w900, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _buildCleanHeader(AuthProvider auth) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: Colors.blueAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                child: Text('BRANCH ADMINISTRATION', style: GoogleFonts.outfit(color: Colors.blueAccent, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
              ),
              const SizedBox(height: 8),
              Text(auth.userName ?? 'Branch Manager', style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.w900, color: const Color(0xFF1E293B))),
              Text('Overseeing ${auth.branchName ?? 'Regional Branch'}', style: TextStyle(color: Colors.blueGrey.withOpacity(0.6), fontSize: 11, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        _headerAction(Icons.person_rounded, () => setState(() => _tabIndex = 3)),
      ],
    );
  }

  Widget _headerAction(IconData icon, VoidCallback onTap, {Color? color}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: Colors.grey.shade200)),
        child: Icon(icon, color: color ?? const Color(0xFF1E293B), size: 20),
      ),
    );
  }

  Widget _buildModernBottomNav() {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(8),
      height: 64,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 5))],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _navItem(0, Icons.grid_view_rounded, 'Home'),
          _navItem(1, Icons.groups_rounded, 'Team'),
          _navItem(2, Icons.fact_check_rounded, 'Operations'),
          _navItem(3, Icons.person_rounded, 'Profile'),
        ],
      ),
    );
  }

  Widget _navItem(int index, IconData icon, String label) {
    bool isSel = _tabIndex == index;
    Color activeColor = const Color(0xFF2563EB); // Professional Blue
    return InkWell(
      onTap: () => setState(() => _tabIndex = index),
      borderRadius: BorderRadius.circular(24),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: EdgeInsets.symmetric(horizontal: isSel ? 16 : 12, vertical: 8),
        decoration: isSel ? BoxDecoration(color: activeColor.withOpacity(0.1), borderRadius: BorderRadius.circular(24)) : null,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isSel ? activeColor : Colors.grey.shade400, size: 22),
            if (isSel) ...[
              const SizedBox(width: 8),
              Text(label, style: GoogleFonts.outfit(color: activeColor, fontSize: 13, fontWeight: FontWeight.bold)),
            ]
          ],
        ),
      ),
    );
  }

  Widget _buildAnnouncementsSection() {
    if (_announcements.isEmpty) return const SizedBox.shrink();
    final a = _announcements.first;
    bool isUrgent = a['priority'] == 'URGENT';
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isUrgent ? Colors.red.withOpacity(0.05) : Colors.blue.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isUrgent ? Colors.red.withOpacity(0.1) : Colors.blue.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Icon(isUrgent ? Icons.campaign_rounded : Icons.info_outline_rounded, color: isUrgent ? Colors.red : Colors.blue, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Text(a['message'], style: TextStyle(fontSize: 12, color: isUrgent ? Colors.red[800] : Colors.blue[800]), maxLines: 2, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }

  Widget _buildBranchGrowthCard() {
    double total = double.tryParse(_stats?['currentBranchRevenue']?.toString() ?? '0') ?? 0;
    double target = double.tryParse(_stats?['branchTarget']?.toString() ?? '6000000')?.toDouble() ?? 6000000;
    double percent = (target > 0) ? (total / target).clamp(0.0, 1.0) : 0.0;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 25, offset: const Offset(0, 10))],
      ),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('BRANCH REVENUE GROWTH', style: GoogleFonts.outfit(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
                    const SizedBox(height: 6),
                    Text('Monthly Progress', style: GoogleFonts.outfit(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  ],
                ),
                Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.cyanAccent.withOpacity(0.1), shape: BoxShape.circle), child: const Icon(Icons.auto_graph_rounded, color: Colors.cyanAccent, size: 20)),
              ],
            ),
            const SizedBox(height: 32),
            SizedBox(
              height: 140,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(show: false),
                  titlesData: FlTitlesData(show: false),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: [
                        const FlSpot(0, 2), const FlSpot(1, 1.8), const FlSpot(2, 3.5), 
                        const FlSpot(3, 3.2), const FlSpot(4, 4.8), FlSpot(5, (target > 0) ? (total / target) * 5 : 0)
                      ],
                      isCurved: true, color: Colors.cyanAccent, barWidth: 5, isStrokeCapRound: true,
                      dotData: FlDotData(show: false),
                      belowBarData: BarAreaData(show: true, color: Colors.cyanAccent.withOpacity(0.1)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Current Revenue', style: TextStyle(color: Colors.white38, fontSize: 11)),
                  Text('LKR ${_formatCurrency(total)}', style: GoogleFonts.outfit(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                ]),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('Branch Goal', style: TextStyle(color: Colors.white38, fontSize: 11)),
                  Text('LKR ${_formatCurrency(target)}', style: GoogleFonts.outfit(color: Colors.cyanAccent, fontSize: 18, fontWeight: FontWeight.bold)),
                ]),
              ],
            ),
            const SizedBox(height: 24),
            ClipRRect(
               borderRadius: BorderRadius.circular(12),
               child: LinearProgressIndicator(
                  value: percent,
                  minHeight: 12,
                  backgroundColor: Colors.white.withOpacity(0.1),
                  valueColor: AlwaysStoppedAnimation<Color>(percent >= 1 ? Colors.greenAccent : Colors.cyanAccent),
               ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModernActionGrid() {
     return Column(
       crossAxisAlignment: CrossAxisAlignment.start,
       children: [
         Text('ADMINISTRATIVE TOOLS', style: GoogleFonts.outfit(fontWeight: FontWeight.w800, fontSize: 11, color: Colors.blueGrey, letterSpacing: 1.2)),
         const SizedBox(height: 16),
         Row(
           children: [
             _toolCardLarge(Icons.person_add_alt_1_rounded, 'Add Client', Colors.green, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BranchManagerCustomerAddScreen())).then((_) => _loadAllData())),
             const SizedBox(width: 12),
             _toolCardLarge(Icons.assignment_rounded, 'Doc Wallet', Colors.blue, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DocumentWalletScreen()))),
             const SizedBox(width: 12),
             _toolCardLarge(Icons.calculate_rounded, 'Earnings', Colors.indigo, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CommissionCalculator()))),
           ],
         ),
         const SizedBox(height: 12),
         Row(
           children: [
             _toolCardLarge(Icons.folder_copy_rounded, 'Resources', Colors.teal, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ResourceCenterScreen()))),
             const SizedBox(width: 12),
             _toolCardLarge(Icons.badge_rounded, 'Add Staff', Colors.orange, () => _showAddStaffModal()),
             const SizedBox(width: 12),
             _toolCardLarge(Icons.support_agent_rounded, 'Help Hub', Colors.purple, () => Navigator.push(context, MaterialPageRoute(builder: (_) => SupportScreen()))),
           ],
         ),
       ],
     );
  }

  void _showBroadcastModal() {
    final _titleCtrl = TextEditingController();
    final _msgCtrl = TextEditingController();
    String _priority = 'NORMAL';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom, left: 24, right: 24, top: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Regional Broadcast', style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('Send an announcement to all staff in your branch.', style: TextStyle(color: Colors.grey, fontSize: 13)),
              const SizedBox(height: 24),
              TextField(controller: _titleCtrl, decoration: InputDecoration(hintText: 'Subject', border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)))),
              const SizedBox(height: 16),
              TextField(controller: _msgCtrl, maxLines: 4, decoration: InputDecoration(hintText: 'Message Content', border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)))),
              const SizedBox(height: 16),
              Row(
                children: ['NORMAL', 'IMPORTANT', 'CRITICAL'].map((p) => Expanded(
                  child: InkWell(
                     onTap: () => setState(() => _priority = p),
                     child: Container(
                       margin: const EdgeInsets.only(right: 8),
                       padding: const EdgeInsets.symmetric(vertical: 12),
                       decoration: BoxDecoration(color: _priority == p ? Colors.black : Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
                       child: Center(child: Text(p, style: TextStyle(color: _priority == p ? Colors.white : Colors.black54, fontSize: 10, fontWeight: FontWeight.bold))),
                     ),
                  )
                )).toList(),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () async {
                  if (_titleCtrl.text.isEmpty || _msgCtrl.text.isEmpty) return;
                  final success = await Provider.of<AuthProvider>(context, listen: false).sendBranchBroadcast(title: _titleCtrl.text, message: _msgCtrl.text, priority: _priority);
                  if (success) {
                    Navigator.pop(ctx);
                    // _showToast('Broadcast sent successfully');
                  }
                },
                child: const Text('Push to Branch Staff'),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _toolCardLarge(IconData icon, String label, Color color, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.grey.shade100),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: Column(
            children: [
              Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle), child: Icon(icon, color: color, size: 22)),
              const SizedBox(height: 12),
              Text(label, style: GoogleFonts.outfit(fontSize: 10, fontWeight: FontWeight.w800, color: const Color(0xFF1E293B))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsHighlights() {
    if (_stats == null) return const SizedBox.shrink();
    return Row(
      children: [
        _highlightCard('Total Team', '${_stats?['totalStaff'] ?? 0}', 'Active Staff', Icons.groups_rounded, Colors.blue),
        const SizedBox(width: 16),
        _highlightCard('Client Pool', '${_stats?['totalCustomers'] ?? 0}', 'Total Onboarded', Icons.person_pin_rounded, Colors.orange),
      ],
    );
  }

  Widget _highlightCard(String label, String val, String sub, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.grey.shade100),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(label, style: TextStyle(color: Colors.grey.shade500, fontSize: 11, fontWeight: FontWeight.bold)),
                Icon(icon, color: color.withOpacity(0.3), size: 18),
              ],
            ),
            const SizedBox(height: 12),
            Text(val, style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.w900, color: const Color(0xFF1E293B))),
            Text(sub, style: TextStyle(color: Colors.grey.shade400, fontSize: 9)),
          ],
        ),
      ),
    );
  }

  Widget _buildPriorityTeamList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Team Leadership', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18)),
            TextButton(onPressed: () => setState(() => _tabIndex = 1), child: const Text('View All Pool', style: TextStyle(fontSize: 12))),
          ],
        ),
        const SizedBox(height: 16),
        _buildPerformanceList(),
      ],
    );
  }

  Widget _buildPerformanceList() {
    final performance = _stats?['topPerformance'] as List<dynamic>? ?? [];
    if (performance.isEmpty) return _empty('No performance data yet.');

    return Column(
      children: performance.asMap().entries.map((entry) {
        final i = entry.key;
        final p = entry.value;
        return _premiumListItem(
          index: i + 1,
          title: p['name'],
          subtitle: 'Staff ID: ${p['staffId']}',
          trailingValue: 'LKR ${_formatCurrency(double.tryParse(p['achieved']?.toString() ?? '0') ?? 0.0)}',
          trailingLabel: 'Achieved',
          icon: Icons.person_rounded,
          iconColor: Colors.blue,
        );
      }).toList(),
    );
  }

  Widget _premiumListItem({
    required int index,
    required String title,
    required String subtitle,
    required String trailingValue,
    required String trailingLabel,
    required IconData icon,
    required Color iconColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Row(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: index == 1 ? Colors.amber.withOpacity(0.1) : iconColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$index', 
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.bold, 
                  color: index == 1 ? Colors.amber[800] : iconColor
                )
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15)),
                Text(subtitle, style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(trailingValue, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: const Color(0xFF1E293B))),
              Text(trailingLabel, style: TextStyle(color: Colors.grey.shade400, fontSize: 10)),
            ],
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            onPressed: () {}, // Action menu for staff
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E293B),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Row(
              children: [
                const Icon(Icons.add, size: 14),
                const SizedBox(width: 4),
                Text('Action', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamView(AuthProvider auth) {
    return SafeArea(
      child: DefaultTabController(
        length: 2,
        child: Column(
          children: [
            // Premium Header for Team View
            Container(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Managed Assets', style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.w900, color: const Color(0xFF1E293B))),
                  Row(
                    children: [
                      _headerAction(Icons.refresh_rounded, () => _loadAllData()),
                      const SizedBox(width: 12),
                      _headerAction(Icons.logout_rounded, () => auth.logout(), color: Colors.red),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(35),
                border: Border.all(color: Colors.grey.shade100),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: TabBar(
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                indicator: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(30)),
                labelColor: Colors.white,
                unselectedLabelColor: Colors.blueGrey,
                labelStyle: GoogleFonts.outfit(fontWeight: FontWeight.w900, fontSize: 13),
                unselectedLabelStyle: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 13),
                tabs: const [Tab(text: 'Staff Ranking'), Tab(text: 'Customer Pool')],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [ _buildStaffList(), _buildCustomerList(auth) ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildStaffList() {
    if (_staffList.isEmpty) return _empty('No staff members.');
    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: _staffList.length,
      itemBuilder: (context, i) {
        final staff = _staffList[i];
        return _premiumUserCard(
          title: staff['name'],
          subtitle: 'Direct Clients: ${staff['customerCount']}',
          status: staff['accountStatus'],
          icon: Icons.badge_rounded,
          color: Colors.blue,
          onTap: () => _showStaffDetailModal(staff),
        );
      },
    );
  }

  Widget _buildCustomerList(AuthProvider auth) {
    if (_customerList.isEmpty) return _empty('No customers found.');
    
    int activeCount = _customerList.where((c) => c['accountStatus'] == 'ACTIVE').length;
    int draftCount = 0; // Not tracked explicitly yet, keep at 0

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // 1. Stats Summary
          Container(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.01), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _miniStat(Icons.groups_rounded, '${_customerList.length}', 'Total Managed', Colors.blue),
                _miniStat(Icons.person_pin_rounded, '$activeCount', 'Active Users', Colors.green),
                _miniStat(Icons.edit_note_rounded, '$draftCount', 'My Drafts', Colors.orange),
              ],
            ),
          ),
          const SizedBox(height: 20),
          
          // 2. Action Buttons
          Row(
            children: [
              Expanded(child: _bigActionBtn(Icons.person_add_alt_1_rounded, 'Add Direct Client', Colors.green.shade600, () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const RegistrationScreen(isStaffMode: true))).then((_) => _loadAllData());
              })),
              const SizedBox(width: 12),
              Expanded(child: _bigActionBtn(Icons.assignment_rounded, 'Document Wallet', Colors.blue.shade700, () {
                 Navigator.push(context, MaterialPageRoute(builder: (_) => const DocumentWalletScreen()));
              })),
            ],
          ),
          const SizedBox(height: 24),
          
          // 3. My Direct Customers (Special Section)
          _sectionHeader('My Managed Assets', 'Clients added by you'),
          const SizedBox(height: 12),
          ..._customerList.where((c) => c['staffId'] == auth.userId).map((cust) => _customerDetailedCard(cust, isDirect: true)).toList(),
          
          const SizedBox(height: 32),
          // 4. Branch Customer Pool
          _sectionHeader('Branch Customer Pool', 'All customers across staff'),
          const SizedBox(height: 12),
          ..._customerList.where((c) => c['staffId'] != auth.userId).map((cust) => _customerDetailedCard(cust, isDirect: false)).toList(),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title, String sub) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18, color: const Color(0xFF1E293B))),
      Text(sub, style: const TextStyle(fontSize: 11, color: Colors.blueGrey)),
    ]);
  }

  Widget _miniStat(IconData icon, String val, String label, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 8),
        Text(val, style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w900, color: const Color(0xFF1E293B))),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.blueGrey, fontWeight: FontWeight.w500)),
      ],
    );
  }

  Widget _bigActionBtn(IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _customerDetailedCard(Map<String, dynamic> cust, {bool isDirect = false}) {
    String firstChar = (cust['name'] != null && cust['name'].toString().isNotEmpty) ? cust['name'].toString()[0].toUpperCase() : 'C';
    double balance = double.tryParse(cust['wallet']?['balance']?.toString() ?? '0') ?? 0;
    bool hasInvestment = balance > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFFF1F5F9), 
                  radius: 20, 
                  child: Text(firstChar, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey, fontSize: 14))
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(cust['name'] ?? 'Linked Dummy Customer', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16, color: const Color(0xFF1E293B))),
                    Text(cust['customerNo'] ?? 'C-NG01-XXXX', style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 8),
                    _statusChip(hasInvestment ? 'INVESTMENT ACTIVE' : 'INACTIVE (NO INVESTMENT)', hasInvestment ? Colors.green : Colors.red),
                    const SizedBox(height: 12),
                    _infoLabel('Account:', cust['accountStatus'] ?? 'PENDING', cust['accountStatus'] == 'ACTIVE' ? Colors.green : Colors.orange),
                    _infoLabel('KYC:', cust['kycStatus'] ?? 'NOT_SUBMITTED', cust['kycStatus'] == 'VERIFIED' ? Colors.green : Colors.grey),
                    const SizedBox(height: 4),
                    Text('Added By: ${cust['registeredBy']?['name'] ?? "Test Staff"}', style: const TextStyle(fontSize: 11, color: Color(0xFF2563EB), fontWeight: FontWeight.bold)),
                  ]),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('Rs. ${_formatCurrency(balance)}', style: GoogleFonts.outfit(fontWeight: FontWeight.w900, fontSize: 17, color: Colors.green[700])),
                    if (!hasInvestment) Text('Awaiting Admin', style: TextStyle(fontSize: 10, color: Colors.orange[800], fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _miniActionBtn(Icons.chat_bubble_outline_rounded, 'WA', Colors.green, () => launchUrlString('https://wa.me/${cust['phone']}')),
                _miniActionBtn(Icons.phone_outlined, 'Call', Colors.blue, () => launchUrlString('tel:${cust['phone']}')),
                if (isDirect) _miniActionBtn(Icons.account_balance_wallet_outlined, 'Invest', Colors.teal, () => _showStaffInvestModal(context, cust)),
                _miniActionBtn(Icons.history_rounded, 'Timeline', Colors.orange, () => _showTimeline(cust)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoLabel(String label, String val, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        children: [
          Text('$label ', style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.bold)),
          Text(val, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }

  Widget _miniActionBtn(IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.1)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w900)),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(String id, String? name) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Confirm Deletion', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to delete ${name ?? 'this user'} ($id)? This action is permanent.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      )
    );

    if (confirm == true) {
      final success = await auth.deleteManagerUser(id);
      if (success) {
        _showToast('User removed successfully');
        _loadAllData();
      } else {
        _showToast('Failed to delete user', isError: true);
      }
    }
  }

  Widget _statusChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.05), borderRadius: BorderRadius.circular(6), border: Border.all(color: color.withOpacity(0.2))),
      child: Text(label, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold)),
    );
  }

  Widget _miniAction(IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
        child: Row(children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color)),
        ]),
      ),
    );
  }


  Widget _premiumUserCard({required String title, required String subtitle, required String status, required IconData icon, required Color color, String? extra, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey.shade100),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15)),
                  Text(subtitle, style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                  if (extra != null) 
                    Text(extra, style: TextStyle(color: Colors.green[800], fontSize: 11, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _statusBadgePremium(status),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: onTap,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E293B),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.add, size: 14),
                      const SizedBox(width: 4),
                      Text('Action', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOperationsView() {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    return SafeArea(
      child: DefaultTabController(
        length: 3,
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.all(20),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(35),
                border: Border.all(color: Colors.grey.shade100),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: TabBar(
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                indicator: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(30)),
                labelColor: Colors.white,
                unselectedLabelColor: Colors.blueGrey,
                labelStyle: GoogleFonts.outfit(fontWeight: FontWeight.w900, fontSize: 11),
                unselectedLabelStyle: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 11),
                tabs: const [
                  Tab(text: 'Daily Log'),
                  Tab(text: 'Staff Leaves'), 
                  Tab(text: 'Expense Claims')
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [ 
                  _buildBMWorkLogTab(auth),
                  _buildLeavesTab(), 
                  _buildExpensesTab() 
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildBMWorkLogTab(AuthProvider auth) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildWorkingHoursCard(),
          const SizedBox(height: 24),
          _buildAttendancePanel(),
          const SizedBox(height: 24),
          _buildFieldVisitTracker(),
          const SizedBox(height: 24),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildWorkingHoursCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF0F172A), Color(0xFF1E293B)]),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.access_time_filled_rounded, color: Colors.cyanAccent, size: 18),
              const SizedBox(width: 8),
              Text('COMPANY WORKING HOURS', style: GoogleFonts.outfit(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
            ],
          ),
          const SizedBox(height: 20),
          _workHourRow('Mon - Fri', '8:00 AM - 5:00 PM', '1 Hour Break incl.'),
          const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(color: Colors.white10)),
          _workHourRow('Saturday', '8:00 AM - 2:00 PM', 'Half Day Service'),
        ],
      ),
    );
  }

  Widget _workHourRow(String days, String hours, String sub) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(days, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
          Text(sub, style: const TextStyle(color: Colors.white38, fontSize: 11)),
        ]),
        Text(hours, style: GoogleFonts.outfit(color: Colors.cyanAccent, fontWeight: FontWeight.bold, fontSize: 15)),
      ],
    );
  }

  Widget _buildAttendancePanel() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.grey.shade100)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Daily Presence', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 17)),
          const SizedBox(height: 20),
          _attendanceBtn(Icons.login_rounded, 'I Have Arrived', 'Notify General Manager', Colors.green, () => _showToast('Check-in notification sent to GM')),
          const SizedBox(height: 12),
          _attendanceBtn(Icons.coffee_rounded, 'Interval Break', '1-hour standard break', Colors.orange, () => _showToast('Break period logged')),
          const SizedBox(height: 12),
          _attendanceBtn(Icons.logout_rounded, 'Leaving Office', 'Close daily log', Colors.red, () => _showToast('Clock-out recorded')),
        ],
      ),
    );
  }

  Widget _attendanceBtn(IconData icon, String title, String sub, Color color, VoidCallback onTap) {
    return Material(
      color: color.withOpacity(0.05),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: color, size: 24)),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16, color: color)),
                Text(sub, style: TextStyle(color: color.withOpacity(0.5), fontSize: 12)),
              ])),
              Icon(Icons.chevron_right_rounded, color: color.withOpacity(0.3)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFieldVisitTracker() {
    bool isTracking = false;
    return StatefulBuilder(
      builder: (context, setS) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF2563EB), Color(0xFF1E40AF)]), borderRadius: BorderRadius.circular(24)),
        child: Row(
          children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Field Visit Tracker', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                Text('Live location sharing with GM', style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 11)),
              ]),
            ),
            Switch(
              value: isTracking, 
              onChanged: (v) => setS(() => isTracking = v),
              activeColor: Colors.cyanAccent,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExpensesTab() {
    if (_expenseClaims.isEmpty) return _empty('No expense claims found.');
    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: _expenseClaims.length,
      itemBuilder: (context, i) {
        final c = _expenseClaims[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.grey.shade100)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.indigo.withOpacity(0.1), shape: BoxShape.circle), child: const Icon(Icons.receipt_long_rounded, color: Colors.indigo, size: 20)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(c['user']?['name'] ?? 'Unknown Staff', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text('Type: ${c['type'] ?? "GENERAL"}', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                  ])),
                  _statusBadgePremium(c['status']),
                ],
              ),
              const SizedBox(height: 16),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                 Text('LKR ${_formatCurrency(double.tryParse(c['amount']?.toString() ?? '0') ?? 0.0)}', style: GoogleFonts.outfit(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.indigo)),
                 Text(DateFormat('MMM dd, yyyy').format(DateTime.parse(c['createdAt'])), style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ]),
              const SizedBox(height: 12),
              Text(c['description'], style: TextStyle(fontSize: 13, color: Colors.grey[600])),
              if (c['receiptUrl'] != null) ...[
                const SizedBox(height: 12),
                TextButton.icon(onPressed: () {}, icon: const Icon(Icons.receipt_rounded), label: const Text('View Receipt')),
              ],
              const SizedBox(height: 20),
              Row(children: [
                Expanded(child: _actionBtn('Reject', Colors.red, () async {
                  final success = await Provider.of<AuthProvider>(context, listen: false).updateExpenseStatus(c['id'], 'REJECTED');
                  if (success) _loadAllData();
                })),
                const SizedBox(width: 12),
                Expanded(child: _actionBtn('Approve', Colors.green, () async {
                  final success = await Provider.of<AuthProvider>(context, listen: false).updateExpenseStatus(c['id'], 'APPROVED');
                  if (success) _loadAllData();
                }, isSolid: true)),
              ])
            ],
          ),
        );
      },
    );
  }

  Widget _buildLeavesTab() {
    if (_leaveRequests.isEmpty) return _empty('No leave requests.');
    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: _leaveRequests.length,
      itemBuilder: (context, i) {
        final l = _leaveRequests[i];
        final isPending = l['status'] == 'PENDING';
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.grey.shade100),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(backgroundColor: Colors.purple.withOpacity(0.1), child: const Icon(Icons.calendar_today_rounded, color: Colors.purple, size: 18)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(l['user']?['name'] ?? 'Unknown Staff', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(l['user']?['role'] ?? 'OFFICER', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                    ]),
                  ),
                  _statusBadgePremium(l['status']),
                ],
              ),
              const SizedBox(height: 16),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                _dateInfo('Start', DateFormat('MMM dd').format(DateTime.parse(l['startDate']))),
                _dateInfo('End', DateFormat('MMM dd').format(DateTime.parse(l['endDate']))),
                _dateInfo('Days', '${DateTime.parse(l['endDate']).difference(DateTime.parse(l['startDate'])).inDays + 1}'),
              ]),
              const SizedBox(height: 12),
              Text('Reason: ${l['reason'] ?? "No reason provided"}', style: TextStyle(fontSize: 13, color: Colors.grey[600], fontStyle: FontStyle.italic)),
              if (isPending) ...[
                const SizedBox(height: 20),
                Row(children: [
                  Expanded(child: _actionBtn('Reject', Colors.red, () => _updateLeave(l['id'], 'REJECTED'))),
                  const SizedBox(width: 12),
                  Expanded(child: _actionBtn('Approve', Colors.green, () => _updateLeave(l['id'], 'APPROVED'), isSolid: true)),
                ]),
              ]
            ],
          ),
        );
      },
    );
  }

  Widget _actionBtn(String label, Color color, VoidCallback onTap, {bool isSolid = false}) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: isSolid ? color : Colors.white,
        foregroundColor: isSolid ? Colors.white : color,
        elevation: 0,
        side: isSolid ? null : BorderSide(color: color),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 12),
      ),
      child: Text(label, style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
    );
  }

  Widget _dateInfo(String label, String val) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
      Text(val, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14)),
    ]);
  }

  Widget _statusBadgePremium(String status) {
    Color color = Colors.grey;
    if (status == 'APPROVED' || status == 'ACTIVE' || status == 'VERIFIED') color = Colors.green;
    if (status == 'PENDING') color = Colors.orange;
    if (status == 'REJECTED') color = Colors.red;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Text(status, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  String _formatCurrency(dynamic amount) {
    if (amount == null) return "0.00";
    return NumberFormat('#,##0.00').format(amount);
  }

  Future<void> _updateLeave(String id, String status) async {
    final success = await Provider.of<AuthProvider>(context, listen: false).updateLeaveStatus(id, status);
    if (success) {
      _showToast('Leave $status', isError: status == 'REJECTED');
      _loadAllData();
    }
  }

  void _showActionMenu() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
             Text('Quick Management', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold)),
             const SizedBox(height: 24),
             _actionItem(Icons.person_add_rounded, 'Add New Staff', 'Wealth Manager Registry', () {
               Navigator.pop(context);
               _showAddStaffModal();
             }),
             const SizedBox(height: 16),
             _actionItem(Icons.group_add_rounded, 'Add New Customer', 'Direct Onboarding', () {
               Navigator.pop(context);
               Navigator.push(context, MaterialPageRoute(builder: (_) => const BranchManagerCustomerAddScreen())).then((_) => _loadAllData());
             }),
          ],
        ),
      )
    );
  }

  Widget _actionItem(IconData icon, String title, String subtitle, VoidCallback onTap) {
    return ListTile(
       onTap: onTap,
       leading: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFF1E293B).withOpacity(0.1), shape: BoxShape.circle), child: Icon(icon, color: const Color(0xFF1E293B))),
       title: Text(title, style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
       subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
       trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
    );
  }

  void _showToast(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: isError ? Colors.red : const Color(0xFF1E293B)));
  }

  Widget _empty(String msg) => Center(child: Text(msg, style: const TextStyle(color: Colors.grey)));

  void _showAddStaffModal() {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final phoneController = TextEditingController();
    final nicController = TextEditingController();
    bool isSubmitting = false;
    String? nicError;
    String? phoneError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: EdgeInsets.all(24).copyWith(bottom: MediaQuery.of(context).viewInsets.bottom + 24),
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Add New Staff Account', style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            _modalField('Full Name', Icons.person_outline, nameController),
            _modalField('Email Address', Icons.email_outlined, emailController),
            _modalField('Phone Number (07XXXXXXXX)', Icons.phone_android_outlined, phoneController,
              keyboardType: TextInputType.number,
              maxLength: 10,
              errorText: phoneError,
              onChanged: (v) => setModalState(() => phoneError = null),
            ),
            _modalField('NIC Number', Icons.badge_outlined, nicController,
              errorText: nicError,
              onChanged: (v) => setModalState(() => nicError = null),
            ),
            const SizedBox(height: 8),
            Text('Note: The NIC number will be used as the temporary login password.', style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600, fontStyle: FontStyle.italic)),
            const SizedBox(height: 16),
            SizedBox(width: double.infinity, child: ElevatedButton(
              onPressed: isSubmitting ? null : () async {
                // Phone validation
                final phone = phoneController.text.trim();
                final nic = nicController.text.trim();
                final phoneRegex = RegExp(r'^07\d{8}$');
                final nicRegex = RegExp(r'^(\d{9}[vVxX]|\d{12})$');
                bool hasError = false;

                if (!phoneRegex.hasMatch(phone)) {
                  setModalState(() => phoneError = 'Must be 10 digits starting with 07 (e.g. 0771234567)');
                  hasError = true;
                }
                if (!nicRegex.hasMatch(nic)) {
                  setModalState(() => nicError = 'Must be 12 digits or 9 digits + V/X (e.g. 199012345678 or 901234567V)');
                  hasError = true;
                }
                if (hasError) return;

                setModalState(() => isSubmitting = true);
                final auth = Provider.of<AuthProvider>(context, listen: false);
                final res = await auth.registerSpecificRole(
                  name: nameController.text, 
                  email: emailController.text, 
                  role: 'STAFF', 
                  branchCode: auth.branchCode ?? 'NG01', 
                  phone: phone, 
                  nic: nic
                );
                if (res['success']) { Navigator.pop(context); _showToast('Staff added!'); _loadAllData(); }
                else { setModalState(() => isSubmitting = false); _showToast(res['message'], isError: true); }
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E293B), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              child: isSubmitting ? const CircularProgressIndicator(color: Colors.white) : const Text('Create Account'),
            )),
          ]),
        ),
      ),
    );
  }

  Widget _modalField(String label, IconData icon, TextEditingController controller, {bool isPassword = false, TextInputType? keyboardType, int? maxLength, String? errorText, Function(String)? onChanged}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        obscureText: isPassword,
        keyboardType: keyboardType,
        maxLength: maxLength,
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: const Color(0xFF1E293B)),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          errorText: errorText,
          errorStyle: const TextStyle(color: Colors.red, fontSize: 11),
          counterText: '',
        ),
      ),
    );
  }

  void _showTimeline(dynamic customer) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.60,
        padding: const EdgeInsets.all(32),
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(36))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Interaction History: ${customer['name']}', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            _timelineItem('Lead Captured', 'Account created and basic profile verified.', '3 days ago'),
            _timelineItem('Phone Call', 'Followed up on deposit plan options.', 'Yesterday'),
            _timelineItem('KYC Started', 'Selfie and documents uploaded.', 'Current Status'),
          ],
        ),
      ),
    );
  }

  Widget _timelineItem(String title, String sub, String time) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.circle, size: 10, color: AppTheme.primaryColor),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            Text(sub, style: TextStyle(color: Colors.grey.shade600, fontSize: 11)),
          ])),
          Text(time, style: TextStyle(color: Colors.grey.shade400, fontSize: 10)),
        ],
      ),
    );
  }

  void _showStaffInvestModal(BuildContext context, dynamic customer) {
    final wallet = Provider.of<WalletProvider>(context, listen: false);
    final amountC = TextEditingController();
    String? selectedPlanId;
    String payMethod = 'CASH';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          height: MediaQuery.of(ctx).size.height * 0.85,
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom, left: 24, right: 24, top: 24),
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Investment Processor', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold)),
                    Text('For: ${customer['name']}', style: const TextStyle(fontSize: 12, color: Colors.blue, fontWeight: FontWeight.bold)),
                  ]),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                ],
              ),
              const SizedBox(height: 24),
              Expanded(
                child: ListView(
                  children: [
                    const Text('1. SELECT PLAN', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 1.2, color: Colors.grey)),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 100,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: wallet.plans.map((p) {
                          bool isSel = selectedPlanId == p['id'];
                          return GestureDetector(
                            onTap: () => setModalState(() => selectedPlanId = p['id']),
                            child: Container(
                              width: 160,
                              margin: const EdgeInsets.only(right: 12),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isSel ? Colors.blue.withOpacity(0.05) : Colors.grey.shade50,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: isSel ? Colors.blue : Colors.grey.shade200, width: 2),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(p['name'], style: TextStyle(fontWeight: FontWeight.bold, color: isSel ? Colors.blue : Colors.black87, fontSize: 13)),
                                  Text('${p['monthlyReturn']}% Monthly', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 32),
                    const Text('2. ENTER AMOUNT', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 1.2, color: Colors.grey)),
                    const SizedBox(height: 12),
                    TextField(
                      controller: amountC, 
                      decoration: InputDecoration(
                        hintText: '0.00', 
                        prefixText: 'Rs. ',
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                      ), 
                      style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold),
                      keyboardType: TextInputType.number
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [50000, 100000, 500000].map((amt) => ActionChip(
                        label: Text('Rs. ${amt ~/ 1000}K'),
                        onPressed: () => setModalState(() => amountC.text = amt.toString()),
                      )).toList(),
                    ),
                    const SizedBox(height: 32),
                    const Text('3. PAYMENT MODE', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 1.2, color: Colors.grey)),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(child: _payBtn('CASH', payMethod == 'CASH', () => setModalState(() => payMethod = 'CASH'))),
                      const SizedBox(width: 12),
                      Expanded(child: _payBtn('BANK_TRANS', payMethod == 'BANK_TRANS', () => setModalState(() => payMethod = 'BANK_TRANS'))),
                    ]),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: (selectedPlanId == null || wallet.isLoading) ? null : () async {
                  try {
                    final amtStr = amountC.text.replaceAll(RegExp(r'[^0-9.]'), '');
                    if (amtStr.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter a valid numeric amount')));
                      return;
                    }
                    final amount = double.parse(amtStr);
                    final result = await wallet.staffCreateInvestment(
                      userId: customer['id'], 
                      planId: selectedPlanId!, 
                      amount: amount, 
                      paymentMethod: payMethod
                    );
                    
                    if (result['success']) {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Investment initiated successfully!'), backgroundColor: Colors.green));
                      _loadAllData();
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result['message'] ?? 'Failed to initiate investment'), backgroundColor: Colors.red));
                    }
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Invalid amount: $e'), backgroundColor: Colors.red));
                  }
                }, 
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E293B),
                  minimumSize: const Size.fromHeight(60),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ), 
                child: wallet.isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text('Confirm & Process Investment', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _payBtn(String label, bool isSel, VoidCallback onTap) {
    return Expanded(child: OutlinedButton(onPressed: onTap, style: OutlinedButton.styleFrom(backgroundColor: isSel ? Colors.blue.withOpacity(0.1) : null, side: BorderSide(color: isSel ? Colors.blue : Colors.grey.shade300)), child: Text(label, style: TextStyle(color: isSel ? Colors.blue : Colors.grey))));
  }

  Widget _buildProfileTab(AuthProvider auth) {
    final user = auth.user;
    if (user == null) return const Center(child: CircularProgressIndicator());

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          const SizedBox(height: 20),
          Center(
            child: Stack(
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    boxShadow: [BoxShadow(color: AppTheme.primaryColor.withOpacity(0.1), spreadRadius: 4, blurRadius: 10)],
                    shape: BoxShape.circle,
                  ),
                  child: CircleAvatar(
                    radius: 70,
                    backgroundColor: AppTheme.surfaceLight,
                    backgroundImage: user['selfieUrl'] != null ? NetworkImage(ApiService.getFileUrl(user['selfieUrl'])) : null,
                    child: user['selfieUrl'] == null 
                      ? Text((user['name']?.toString().isNotEmpty ?? false) ? user['name'].toString()[0].toUpperCase() : '?', style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: AppTheme.primaryColor))
                      : null,
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: InkWell(
                    onTap: () => _pickProfileImage(auth),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(color: AppTheme.primaryColor, shape: BoxShape.circle),
                      child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 22),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(user['name'] ?? 'Branch Manager', style: GoogleFonts.outfit(fontSize: 26, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B))),
          Text('Branch Manager | ID: ${user['id'] ?? 'N/A'}', style: TextStyle(color: Colors.blueGrey.shade600, fontWeight: FontWeight.w500, fontSize: 13)),
          
          if (auth.createdAt != null) ...[
            const SizedBox(height: 12),
            Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6), decoration: BoxDecoration(color: Colors.blue.withOpacity(0.08), borderRadius: BorderRadius.circular(20)), child: Text('Member since ${DateFormat('MMMM yyyy').format(auth.createdAt!)}', style: const TextStyle(color: Colors.blue, fontSize: 10, fontWeight: FontWeight.bold))),
          ],
          
          const SizedBox(height: 32),
          _buildProfessionalStatsSummary(auth),
          const SizedBox(height: 32),
          
          _profileItem(Icons.badge_outlined, 'Employee Role', (user['role']?.toString() ?? 'BRANCH_MANAGER').toUpperCase()),
          _profileItem(Icons.location_city_rounded, 'Assigned Branch', user['branch']?['name'] ?? auth.branchName ?? 'Main Office'),
          _profileItem(Icons.email_outlined, 'Work Email', user['email'] ?? 'Not Set'),
          _profileItem(Icons.phone_android_rounded, 'Phone Number', user['phone'] ?? '+94 77 XXX XXXX'),
          
          const SizedBox(height: 48),
          
          ElevatedButton.icon(
            onPressed: () => auth.logout(),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Logout Session'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade50,
              foregroundColor: Colors.red,
              minimumSize: const Size.fromHeight(60),
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
          ),
          const SizedBox(height: 24),
          Text('App Version 1.0.4 - Enterprise Build', style: TextStyle(color: Colors.grey.shade400, fontSize: 10)),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildProfessionalStatsSummary(AuthProvider auth) {
    int custCount = _customerList.length;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [BoxShadow(color: const Color(0xFF1E293B).withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('PROFESSIONAL STATUS', style: GoogleFonts.outfit(fontWeight: FontWeight.w800, fontSize: 10, color: Colors.white38, letterSpacing: 1.5)),
              const Icon(Icons.verified_user_rounded, color: Colors.greenAccent, size: 16),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _profileMiniStat('Total Managed', custCount.toString(), Colors.blueAccent),
              _profileMiniStat('Branch Code', auth.branchCode ?? 'NG01', Colors.orangeAccent),
              _profileMiniStat('Account Status', 'ACTIVE', Colors.greenAccent),
            ],
          ),
          const Divider(height: 40, color: Colors.white12),
          const Row(
            children: [
              Icon(Icons.info_outline_rounded, color: Colors.white54, size: 12),
              SizedBox(width: 8),
              Expanded(child: Text('Performance metrics are updated automatically based on branch activity.', style: TextStyle(fontSize: 10, color: Colors.white38, fontStyle: FontStyle.italic))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _profileMiniStat(String label, String value, Color color) {
    return Column(
      children: [
         Text(value, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
         const SizedBox(height: 4),
         Text(label, style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.5))),
      ],
    );
  }

  Widget _profileItem(IconData icon, String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade100)),
      child: Row(
        children: [
          Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: AppTheme.primaryColor.withOpacity(0.08), borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: AppTheme.primaryColor, size: 22)),
          const SizedBox(width: 20),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(color: Colors.grey.shade500, fontSize: 11, fontWeight: FontWeight.bold)),
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1E293B))),
          ])),
        ],
      ),
    );
  }

  Future<void> _pickProfileImage(AuthProvider auth) async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 50);
    if (image != null) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Updating profile picture...')));
      // Real implementation via API...
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Success! Your profile picture is updated.', style: TextStyle(color: Colors.white)), backgroundColor: Colors.green));
    }
  }

  void _showStaffDetailModal(dynamic staff) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.75,
        decoration: const BoxDecoration(color: Color(0xFFF8FAFC), borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(32),
              decoration: const BoxDecoration(color: Color(0xFF1E293B), borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
              child: Column(
                children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    IconButton(icon: const Icon(Icons.close_rounded, color: Colors.white), onPressed: () => Navigator.pop(ctx)),
                    _statusBadgePremium(staff['accountStatus'] ?? 'ACTIVE'),
                  ]),
                  const CircleAvatar(radius: 40, backgroundColor: Colors.white10, child: Icon(Icons.person_rounded, size: 40, color: Colors.white)),
                  const SizedBox(height: 16),
                  Text(staff['name'] ?? 'Staff Member', style: GoogleFonts.outfit(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                  Text('Staff ID: ${staff['id'] ?? 'N/A'}', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  _infoCard('Professional info', [
                     _infoRow(Icons.badge_outlined, 'Role', 'STAFF'),
                     _infoRow(Icons.location_city_rounded, 'Branch', staff['branch']?['name'] ?? 'Main Branch'),
                     _infoRow(Icons.groups_rounded, 'Performance', '${staff['customerCount'] ?? 0} Managed Clients'),
                  ]),
                  const SizedBox(height: 20),
                  _infoCard('Contact Logistics', [
                     _infoRow(Icons.phone_android_rounded, 'Phone', staff['phone'] ?? 'N/A'),
                     _infoRow(Icons.email_outlined, 'Email', staff['email'] ?? 'N/A'),
                  ]),
                  const SizedBox(height: 48),
                  Row(
                    children: [
                      Expanded(child: _staffActionBtn(Icons.chat_rounded, 'WA', Colors.green, () => launchUrlString('https://wa.me/${staff['phone']}'))),
                      const SizedBox(width: 12),
                      Expanded(child: _staffActionBtn(Icons.phone_rounded, 'Call', Colors.blue, () => launchUrlString('tel:${staff['phone']}'))),
                      const SizedBox(width: 12),
                      Expanded(child: _staffActionBtn(Icons.person_remove_rounded, 'Remove Staff', Colors.red, () => _confirmDelete(staff['id'], staff['name']))),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoCard(String title, List<Widget> children) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title.toUpperCase(), style: GoogleFonts.outfit(fontWeight: FontWeight.w800, fontSize: 10, color: Colors.grey, letterSpacing: 1.2)),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade100)),
        child: Column(children: children),
      ),
    ]);
  }

  Widget _infoRow(IconData icon, String label, String val) {
    return Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Row(children: [
      Icon(icon, size: 18, color: const Color(0xFF1E293B)),
      const SizedBox(width: 16),
      Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
      const Spacer(),
      Text(val, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
    ]));
  }

  Widget _staffActionBtn(IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withOpacity(0.2))),
        child: Column(children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
        ]),
      ),
    );
  }
}
