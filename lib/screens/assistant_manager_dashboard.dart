import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../utils/theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'profile/profile_screen.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import 'dart:math' as math;
import 'staff/drafts_list_screen.dart';
import 'support/support_screen.dart';
import 'investment_calculator.dart';
import 'staff/resource_center_screen.dart';
import '../providers/wallet_provider.dart';
import 'withdrawal_screen.dart';
import 'package:fl_chart/fl_chart.dart';
import 'auth/registration_screen.dart';
import 'staff/document_wallet.dart';
import 'staff/commission_calculator.dart';
import 'package:url_launcher/url_launcher_string.dart';
import 'branch_manager/customer_onboarding.dart';

class AssistantManagerDashboard extends StatefulWidget {
  const AssistantManagerDashboard({super.key});
  @override
  State<AssistantManagerDashboard> createState() => _AssistantManagerDashboardState();
}

class _AssistantManagerDashboardState extends State<AssistantManagerDashboard> {
  int _tabIndex = 0;
  bool _isLoading = true;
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
    if (!mounted) return;
    setState(() => _isLoading = true);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    
    try {
      final results = await Future.wait<dynamic>([
        auth.apiService.get('/abm/dashboard'),
        auth.apiService.get('/abm/staff'),
        auth.apiService.get('/abm/customers'),
        auth.apiService.get('/leaves/branch-requests'),
        auth.apiService.get('/expenses/pending'),
      ]);

      if (mounted) {
        setState(() {
          if (results[0].statusCode == 200) {
            final statsData = jsonDecode(results[0].body);
            _stats = statsData;
            _announcements = statsData['announcements'] as List? ?? [];
          }
          if (results[1].statusCode == 200) _staffList = jsonDecode(results[1].body);
          if (results[2].statusCode == 200) _customerList = jsonDecode(results[2].body);
          if (results[3].statusCode == 200) _leaveRequests = jsonDecode(results[3].body);
          if (results[4].statusCode == 200) _expenseClaims = jsonDecode(results[4].body);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('ABM Data Load Error: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Colors.indigoAccent))
        : _tabIndex == 0 
          ? _buildHomeView(auth)
          : _tabIndex == 1 
            ? _buildTeamView(auth) 
            : _tabIndex == 2 
              ? _buildOperationsView() 
              : const ProfileScreen(),
      bottomNavigationBar: _buildModernBottomNav(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showActionMenu,
        backgroundColor: const Color(0xFF312E81),
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: Text('Action', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  Widget _buildHomeView(AuthProvider auth) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _loadAllData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildAMHeader(auth),
                const SizedBox(height: 24),
                _buildRevenueGoalBubble(),
                const SizedBox(height: 32),
                _buildAnnouncementsSection(),
                const SizedBox(height: 32),
                _buildBranchGrowthCard(),
                const SizedBox(height: 32),
                _buildCommissionCard(),
                const SizedBox(height: 32),
                _buildQuickActionsGrid(),
                const SizedBox(height: 32),
                _buildStatsHighlights(),
                const SizedBox(height: 32),
                _buildTeamPreview(),
                const SizedBox(height: 100),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAMHeader(AuthProvider auth) {
     return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: Colors.indigoAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                child: Text('ASSISTANT BRANCH MANAGER', style: GoogleFonts.outfit(color: Colors.indigoAccent, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
              ),
              const SizedBox(height: 8),
              Text(auth.userName ?? 'Assistant Manager', style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.w900, color: const Color(0xFF1E293B))),
              Text('Overseeing ${auth.branchName ?? 'Regional Operations'}', style: TextStyle(color: Colors.blueGrey.withOpacity(0.6), fontSize: 11, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        CircleAvatar(radius: 28, backgroundColor: Colors.indigo.shade50, child: Text((auth.userName != null && auth.userName!.isNotEmpty ? auth.userName![0] : 'A').toUpperCase(), style: const TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold))),
      ],
    );
  }

  Widget _buildAnnouncementsSection() {
    if (_announcements.isEmpty) return const SizedBox.shrink();
    final a = _announcements.first;
    bool isUrgent = a['priority'] == 'URGENT' || a['priority'] == 'CRITICAL';
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isUrgent ? Colors.red.withOpacity(0.05) : Colors.indigo.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isUrgent ? Colors.red.withOpacity(0.1) : Colors.indigo.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Icon(isUrgent ? Icons.campaign_rounded : Icons.info_outline_rounded, color: isUrgent ? Colors.red : Colors.indigo, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Text(a['message'], style: TextStyle(fontSize: 12, color: isUrgent ? Colors.red[800] : Colors.indigo[800]), maxLines: 2, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }

  Widget _buildRevenueGoalBubble() {
    final current = double.tryParse(_stats?['currentBranchRevenue']?.toString() ?? '0.0') ?? 0.0;
    final target = double.tryParse(_stats?['amTarget']?.toString() ?? '3000000.0') ?? 3000000.0;
    final percent = (target > 0) ? (current / target).clamp(0.0, 1.0) : 0.0;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [BoxShadow(color: Colors.indigo.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Row(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(width: 70, height: 70, child: CircularProgressIndicator(value: percent, strokeWidth: 8, backgroundColor: Colors.indigo.withOpacity(0.1), color: Colors.indigoAccent, strokeCap: StrokeCap.round)),
              Text('${(percent * 100).toInt()}%', style: GoogleFonts.outfit(fontWeight: FontWeight.w900, fontSize: 14, color: Colors.indigoAccent)),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ABM GROWTH TARGET', style: GoogleFonts.outfit(color: Colors.blueGrey, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                const SizedBox(height: 6),
                Text('LKR ${_formatCurrency(current)}', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w900, color: const Color(0xFF1E293B))),
                Text('Target: LKR ${_formatCurrency(target)}', style: TextStyle(color: Colors.grey.shade500, fontSize: 10, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBranchGrowthCard() {
    if (_stats == null) return const SizedBox.shrink();
    double total = double.tryParse(_stats?['currentBranchRevenue']?.toString() ?? '0') ?? 0;
    double target = double.tryParse(_stats?['amTarget']?.toString() ?? '3000000')?.toDouble() ?? 3000000;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E2D),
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
                    Text('REGIONAL GROWTH', style: GoogleFonts.outfit(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
                    const SizedBox(height: 6),
                    Text('Monthly Trend', style: GoogleFonts.outfit(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  ],
                ),
                Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.indigoAccent.withOpacity(0.1), shape: BoxShape.circle), child: const Icon(Icons.auto_graph_rounded, color: Colors.indigoAccent, size: 20)),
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
                        const FlSpot(3, 3.2), const FlSpot(4, 4.8), FlSpot(5, target > 0 ? (total / target) * 5 : 0)
                      ],
                      isCurved: true, color: Colors.indigoAccent, barWidth: 5, isStrokeCapRound: true,
                      dotData: FlDotData(show: false),
                      belowBarData: BarAreaData(show: true, color: Colors.indigoAccent.withOpacity(0.1)),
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
                _earningsAction(Icons.campaign_rounded, 'Broadcast', _showBroadcastModal),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommissionCard() {
    final total = double.tryParse(_stats?['totalEarnings']?.toString() ?? '0.0') ?? 0.0;
    final direct = double.tryParse(_stats?['directEarnings']?.toString() ?? '0.0') ?? 0.0;
    final indirect = double.tryParse(_stats?['indirectEarnings']?.toString() ?? '0.0') ?? 0.0;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF312E81), Color(0xFF4338CA)]),
        borderRadius: BorderRadius.circular(32),
      ),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('MY EARNINGS', style: GoogleFonts.outfit(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                  const SizedBox(height: 8),
                  Text('LKR ${_formatCurrency(total)}', style: GoogleFonts.outfit(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
                ]),
                _earningsAction(Icons.account_balance_wallet_rounded, 'Withdraw', () => Navigator.push(context, MaterialPageRoute(builder: (_) => WithdrawalScreen()))),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                _subStat('Personal (10%)', 'LKR ${_formatCurrency(direct)}'),
                Container(width: 1, height: 20, color: Colors.white10),
                _subStat('Team Override (2%)', 'LKR ${_formatCurrency(indirect)}'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _subStat(String label, String val) {
    return Expanded(child: Column(children: [
      Text(label, style: const TextStyle(color: Colors.white30, fontSize: 10)),
      const SizedBox(height: 4),
      Text(val, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
    ]));
  }

  Widget _earningsAction(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Icon(icon, color: Colors.white, size: 14),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
        ]),
      ),
    );
  }

  Widget _buildQuickActionsGrid() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('OPERATIONAL TOOLS', style: GoogleFonts.outfit(fontWeight: FontWeight.w900, color: Colors.blueGrey, fontSize: 11, letterSpacing: 1.2)),
        const SizedBox(height: 16),
        GridView.count(
          shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 2, crossAxisSpacing: 16, mainAxisSpacing: 16,
          childAspectRatio: 1.5,
          children: [
             _toolCardLarge(Icons.person_add_rounded, 'Onboard', Colors.blue, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BranchManagerCustomerAddScreen())).then((_) => _loadAllData())),
             _toolCardLarge(Icons.folder_shared_rounded, 'Inventory', Colors.orange, () => Navigator.push(context, MaterialPageRoute(builder: (_) => ResourceCenterScreen()))),
             _toolCardLarge(Icons.calculate_rounded, 'Simulator', Colors.teal, () => Navigator.push(context, MaterialPageRoute(builder: (_) => InvestmentCalculatorScreen()))),
             _toolCardLarge(Icons.assignment_ind_rounded, 'Drafts', Colors.deepPurple, () => Navigator.push(context, MaterialPageRoute(builder: (_) => DraftsListScreen()))),
             _toolCardLarge(Icons.payments_rounded, 'Earnings', Colors.indigo, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CommissionCalculator()))),
             _toolCardLarge(Icons.support_agent_rounded, 'Help Hub', Colors.redAccent, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen()))),
          ],
        ),
      ],
    );
  }

  Widget _toolCardLarge(IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color, size: 28),
          const Spacer(),
          Text(label, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15)),
        ]),
      ),
    );
  }

  Widget _buildStatsHighlights() {
    return Row(
      children: [
        Expanded(child: _statIndicator('Total Staff', _stats?['totalStaff']?.toString() ?? '0', Icons.people_alt_rounded, Colors.indigoAccent)),
        const SizedBox(width: 16),
        Expanded(child: _statIndicator('Customers', _stats?['totalCustomers']?.toString() ?? '0', Icons.group_add_rounded, Colors.teal)),
      ],
    );
  }

  Widget _statIndicator(String label, String val, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 12),
        Text(val, style: GoogleFonts.outfit(fontWeight: FontWeight.w900, fontSize: 18)),
        Text(label, style: TextStyle(color: Colors.grey.shade500, fontSize: 10, fontWeight: FontWeight.bold)),
      ]),
    );
  }

  Widget _buildTeamPreview() {
    final tp = _stats?['topPerformance'] as List? ?? [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('LOCAL TEAM STATUS', style: GoogleFonts.outfit(fontWeight: FontWeight.w900, color: Colors.blueGrey, fontSize: 11, letterSpacing: 1.2)),
        const SizedBox(height: 16),
        if (tp.isEmpty) Container(height: 100, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)), child: const Center(child: Text('No active team data'))),
        ...tp.map((s) => Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
          child: Row(children: [
            CircleAvatar(backgroundColor: Colors.indigo.shade50, child: const Icon(Icons.person_outline, color: Colors.indigo, size: 20)),
            const SizedBox(width: 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s['name'] ?? 'Staff', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              Text('LKR ${_formatCurrency(double.tryParse(s['achieved']?.toString() ?? '0') ?? 0.0)}', style: const TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold, fontSize: 11)),
            ])),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: () => _showStaffDetailModal(s),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF312E81),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: Row(
                children: [
                   const Icon(Icons.add, size: 12),
                   const SizedBox(width: 4),
                   Text('Action', style: GoogleFonts.outfit(fontSize: 10, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ]),
        )).toList(),
      ],
    );
  }

  Widget _buildTeamView(AuthProvider auth) {
    return SafeArea(
      child: DefaultTabController(
        length: 2,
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
                indicator: BoxDecoration(color: const Color(0xFF312E81), borderRadius: BorderRadius.circular(30)),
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
          subtitle: 'Direct Clients: ${staff['customerCount'] ?? 0}',
          status: staff['accountStatus'] ?? 'ACTIVE',
          icon: Icons.badge_rounded,
          color: Colors.indigo,
          onTap: () => _showStaffDetailModal(staff),
        );
      },
    );
  }

  Widget _buildCustomerList(AuthProvider auth) {
    if (_customerList.isEmpty) return _empty('No customers onboarded.');
    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: _customerList.length,
      itemBuilder: (context, i) {
        final c = _customerList[i];
        return _premiumUserCard(
          title: c['name'],
          subtitle: 'Client ID: ${c['id']}',
          extra: 'Portfolio: LKR ${_formatCurrency(double.tryParse(c['totalInvestment']?.toString() ?? '0') ?? 0.0)}',
          status: c['kycStatus'] ?? 'PENDING',
          icon: Icons.person_rounded,
          color: Colors.teal,
          onTap: () {},
        );
      },
    );
  }

  Widget _premiumUserCard({required String title, required String subtitle, required String status, required IconData icon, required Color color, String? extra, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade100)),
        child: Row(
          children: [
            Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: color)),
            const SizedBox(width: 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15)),
              Text(subtitle, style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
              if (extra != null) Text(extra, style: TextStyle(color: Colors.indigo[800], fontSize: 11, fontWeight: FontWeight.bold)),
            ])),
            _statusBadgePremium(status),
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
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(35), border: Border.all(color: Colors.grey.shade100)),
              child: TabBar(
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                indicator: BoxDecoration(color: const Color(0xFF312E81), borderRadius: BorderRadius.circular(30)),
                labelColor: Colors.white,
                unselectedLabelColor: Colors.blueGrey,
                labelStyle: GoogleFonts.outfit(fontWeight: FontWeight.w900, fontSize: 11),
                unselectedLabelStyle: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 11),
                tabs: const [Tab(text: 'Daily Log'), Tab(text: 'Staff Leaves'), Tab(text: 'Expense Claims')],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [ _buildBMWorkLogTab(auth), _buildLeavesTab(), _buildExpensesTab() ],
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
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildWorkingHoursCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF0F172A), Color(0xFF312E81)]), borderRadius: BorderRadius.circular(28)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.access_time_filled_rounded, color: Colors.cyanAccent, size: 18),
            const SizedBox(width: 8),
            Text('COMPANY WORKING HOURS', style: GoogleFonts.outfit(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
          ]),
          const SizedBox(height: 20),
          _workHourRow('Mon - Fri', '8:00 AM - 5:00 PM', '1 Hour Break incl.'),
          const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(color: Colors.white10)),
          _workHourRow('Saturday', '8:00 AM - 2:00 PM', 'Half Day Service'),
        ],
      ),
    );
  }

  Widget _workHourRow(String days, String hours, String sub) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(days, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        Text(sub, style: const TextStyle(color: Colors.white38, fontSize: 11)),
      ]),
      Text(hours, style: GoogleFonts.outfit(color: Colors.cyanAccent, fontWeight: FontWeight.bold, fontSize: 15)),
    ]);
  }

  Widget _buildAttendancePanel() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.grey.shade100)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Regional Presence', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 17)),
          const SizedBox(height: 20),
          _attendanceBtn(Icons.login_rounded, 'Branch Arrived', 'Notify General Manager', Colors.green, () => _showToast('Check-in notification sent to GM')),
          const SizedBox(height: 12),
          _attendanceBtn(Icons.logout_rounded, 'Leaving Branch', 'Close daily log', Colors.red, () => _showToast('Clock-out recorded')),
        ],
      ),
    );
  }

  Widget _attendanceBtn(IconData icon, String title, String sub, Color color, VoidCallback onTap) {
    return Material(
      color: color.withOpacity(0.05), borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap, borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: color, size: 24)),
            const SizedBox(width: 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16, color: color)),
              Text(sub, style: TextStyle(color: color.withOpacity(0.5), fontSize: 12)),
            ])),
            Icon(Icons.chevron_right_rounded, color: color.withOpacity(0.3)),
          ]),
        ),
      ),
    );
  }

  Widget _buildFieldVisitTracker() {
    bool isTracking = false;
    return StatefulBuilder(builder: (context, setS) => Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF312E81), Color(0xFF4338CA)]), borderRadius: BorderRadius.circular(24)),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Field Visit Tracker', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
          Text('Live location sharing with GM', style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 11)),
        ])),
        Switch(value: isTracking, onChanged: (v) => setS(() => isTracking = v), activeColor: Colors.cyanAccent),
      ]),
    ));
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
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.indigo.withOpacity(0.1), shape: BoxShape.circle), child: const Icon(Icons.receipt_long_rounded, color: Colors.indigo, size: 20)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(c['user']?['name'] ?? 'Unknown Staff', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
                Text('Type: ${c['type'] ?? "GENERAL"}', style: const TextStyle(fontSize: 10, color: Colors.grey)),
              ])),
              _statusBadgePremium(c['status']),
            ]),
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
               Text('LKR ${_formatCurrency(double.tryParse(c['amount']?.toString() ?? '0') ?? 0.0)}', style: GoogleFonts.outfit(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.indigo)),
               Text(DateFormat('MMM dd').format(DateTime.parse(c['createdAt'])), style: const TextStyle(fontSize: 11, color: Colors.grey)),
            ]),
            const SizedBox(height: 12),
            Text(c['description'] ?? '', style: TextStyle(fontSize: 13, color: Colors.grey[600])),
            const SizedBox(height: 20),
            Row(children: [
               Expanded(child: _actionBtn('Reject', Colors.red, () async {
                 final ok = await Provider.of<AuthProvider>(context, listen: false).updateExpenseStatus(c['id'], 'REJECTED');
                 if (ok) _loadAllData();
               })),
               const SizedBox(width: 12),
               Expanded(child: _actionBtn('Approve', Colors.green, () async {
                 final ok = await Provider.of<AuthProvider>(context, listen: false).updateExpenseStatus(c['id'], 'APPROVED');
                 if (ok) _loadAllData();
               }, isSolid: true)),
            ])
          ]),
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
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.grey.shade100)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              CircleAvatar(backgroundColor: Colors.purple.withOpacity(0.1), child: const Icon(Icons.calendar_today_rounded, color: Colors.purple, size: 18)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l['user']?['name'] ?? 'Staff', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
                Text(l['user']?['role'] ?? 'OFFICER', style: const TextStyle(fontSize: 10, color: Colors.grey)),
              ])),
              _statusBadgePremium(l['status']),
            ]),
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              _dateInfo('Start', DateFormat('MMM dd').format(DateTime.parse(l['startDate']))),
              _dateInfo('End', DateFormat('MMM dd').format(DateTime.parse(l['endDate']))),
            ]),
            const SizedBox(height: 12),
            Text('Reason: ${l['reason'] ?? ""}', style: TextStyle(fontSize: 13, color: Colors.grey[600], fontStyle: FontStyle.italic)),
            if (l['status'] == 'PENDING') ...[
              const SizedBox(height: 20),
              Row(children: [
                 Expanded(child: _actionBtn('Reject', Colors.red, () => _updateLeave(l['id'], 'REJECTED'))),
                 const SizedBox(width: 12),
                 Expanded(child: _actionBtn('Approve', Colors.green, () => _updateLeave(l['id'], 'APPROVED'), isSolid: true)),
              ])
            ]
          ]),
        );
      },
    );
  }

  void _showBroadcastModal() {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    String subject = ''; String message = ''; String priority = 'NORMAL';
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(builder: (context, setModalState) => Container(
        padding: EdgeInsets.all(24).copyWith(bottom: MediaQuery.of(context).viewInsets.bottom + 24),
        decoration: const BoxDecoration(color: Color(0xFFF8FAFC), borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Regional Broadcast', style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold)),
            IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
          ]),
          const SizedBox(height: 16),
          TextField(onChanged: (v) => subject = v, decoration: InputDecoration(labelText: 'Subject', border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)))),
          const SizedBox(height: 12),
          TextField(onChanged: (v) => message = v, maxLines: 4, decoration: InputDecoration(labelText: 'Message Body', border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)))),
          const SizedBox(height: 24),
          Row(children: ['NORMAL', 'IMPORTANT', 'CRITICAL'].map((p) => Expanded(child: GestureDetector(
            onTap: () => setModalState(() => priority = p),
            child: Container(margin: const EdgeInsets.symmetric(horizontal: 4), padding: const EdgeInsets.symmetric(vertical: 10), decoration: BoxDecoration(color: priority == p ? Colors.indigoAccent : Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.indigoAccent.withOpacity(0.2))), child: Center(child: Text(p, style: TextStyle(color: priority == p ? Colors.white : Colors.indigoAccent, fontSize: 10, fontWeight: FontWeight.bold)))),
          ))).toList()),
          const SizedBox(height: 24),
          SizedBox(width: double.infinity, child: ElevatedButton(onPressed: () async {
            if (subject.isEmpty || message.isEmpty) return;
            final ok = await auth.apiService.post('/abm/broadcast', {'subject': subject, 'message': message, 'priority': priority});
            if (ok.statusCode == 200) { Navigator.pop(context); _showToast('Broadcast Sent!'); }
          }, style: ElevatedButton.styleFrom(backgroundColor: Colors.indigoAccent, padding: const EdgeInsets.symmetric(vertical: 20)), child: const Text('Send to All Staff'))),
        ]),
      )),
    );
  }

  void _showActionMenu() {
    showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(28),
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('REGIONAL ACTIONS', style: GoogleFonts.outfit(fontWeight: FontWeight.w900, color: Colors.blueGrey, fontSize: 12, letterSpacing: 1.2)),
          const SizedBox(height: 24),
          _menuItem(Icons.person_add_rounded, 'Add Direct Client', Colors.green, () {
            Navigator.pop(ctx); Navigator.push(context, MaterialPageRoute(builder: (_) => const BranchManagerCustomerAddScreen())).then((_) => _loadAllData());
          }),
          _menuItem(Icons.badge_rounded, 'Register Staff', Colors.orange, () {
            Navigator.pop(ctx); _showToast('Contact GM to register new staff');
          }),
          _menuItem(Icons.campaign_rounded, 'Send Broadcast', Colors.red, () {
            Navigator.pop(ctx); _showBroadcastModal();
          }),
        ]),
      ),
    );
  }

  Widget _menuItem(IconData icon, String label, Color color, VoidCallback onTap) {
    return ListTile(onTap: onTap, leading: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle), child: Icon(icon, color: color, size: 20)), title: Text(label, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14)), trailing: const Icon(Icons.chevron_right_rounded, size: 20, color: Colors.grey));
  }

  void _showStaffDetailModal(dynamic s) {
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.75,
        decoration: const BoxDecoration(color: Color(0xFFF8FAFC), borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
        child: Column(children: [
          Container(padding: const EdgeInsets.all(32), decoration: const BoxDecoration(color: Color(0xFF1E293B), borderRadius: BorderRadius.vertical(top: Radius.circular(32))), child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              IconButton(icon: const Icon(Icons.close_rounded, color: Colors.white), onPressed: () => Navigator.pop(ctx)),
              _statusBadgePremium(s['accountStatus'] ?? 'ACTIVE'),
            ]),
            const CircleAvatar(radius: 35, backgroundColor: Colors.white10, child: Icon(Icons.person_rounded, color: Colors.white, size: 30)),
            const SizedBox(height: 16),
            Text(s['name'] ?? 'Staff', style: GoogleFonts.outfit(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          ])),
          Expanded(child: ListView(padding: const EdgeInsets.all(24), children: [
             ListTile(leading: const Icon(Icons.phone_rounded, color: Colors.green), title: const Text('Call Staff'), onTap: () => launchUrlString('tel:${s['phone']}')),
             ListTile(leading: const Icon(Icons.email_rounded, color: Colors.blue), title: const Text('Email Staff'), onTap: () => launchUrlString('mailto:${s['email']}')),
          ])),
        ]),
      ),
    );
  }

  Widget _buildModernBottomNav() {
    return Container(
      margin: const EdgeInsets.all(20), padding: const EdgeInsets.all(8), height: 64,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(32), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 5))]),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        _navItem(0, Icons.grid_view_rounded, 'Zone'),
        _navItem(1, Icons.groups_rounded, 'Team'),
        _navItem(2, Icons.fact_check_rounded, 'Admin'),
        _navItem(3, Icons.person_rounded, 'Profile'),
      ]),
    );
  }

  Widget _navItem(int index, IconData icon, String label) {
    bool isSel = _tabIndex == index; Color activeColor = const Color(0xFF312E81);
    return InkWell(onTap: () => setState(() => _tabIndex = index), borderRadius: BorderRadius.circular(24), child: AnimatedContainer(duration: const Duration(milliseconds: 300), padding: EdgeInsets.symmetric(horizontal: isSel ? 16 : 12, vertical: 8), decoration: isSel ? BoxDecoration(color: activeColor.withOpacity(0.1), borderRadius: BorderRadius.circular(24)) : null, child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, color: isSel ? activeColor : Colors.grey.shade400, size: 22), if (isSel) ...[const SizedBox(width: 8), Text(label, style: GoogleFonts.outfit(color: activeColor, fontSize: 13, fontWeight: FontWeight.bold))]])));
  }

  Widget _statusBadgePremium(String status) {
    Color color = status == 'APPROVED' || status == 'ACTIVE' ? Colors.green : status == 'PENDING' ? Colors.orange : Colors.red;
    return Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: Text(status, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)));
  }

  Widget _dateInfo(String label, String val) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)), Text(val, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14))]);
  }

  Widget _actionBtn(String label, Color color, VoidCallback onTap, {bool isSolid = false}) {
    return ElevatedButton(onPressed: onTap, style: ElevatedButton.styleFrom(backgroundColor: isSolid ? color : Colors.white, foregroundColor: isSolid ? Colors.white : color, elevation: 0, side: isSolid ? null : BorderSide(color: color), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(vertical: 12)), child: Text(label, style: GoogleFonts.outfit(fontWeight: FontWeight.bold)));
  }

  Future<void> _updateLeave(String id, String status) async {
    final success = await Provider.of<AuthProvider>(context, listen: false).updateLeaveStatus(id, status);
    if (success) { _showToast('Leave $status'); _loadAllData(); }
  }

  void _showToast(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: const Color(0xFF1E293B)));

  Widget _empty(String msg) => Center(child: Text(msg, style: const TextStyle(color: Colors.grey)));

  String _formatCurrency(double val) => NumberFormat.currency(symbol: '', decimalDigits: 0).format(val);
}
