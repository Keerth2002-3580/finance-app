import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:convert';
import '../providers/auth_provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'profile/profile_screen.dart';
import 'auth/registration_screen.dart';
import 'package:fl_chart/fl_chart.dart';
import '../utils/theme.dart';
import 'package:intl/intl.dart';
import 'withdrawal_screen.dart';
import 'staff/resource_center_screen.dart';
import 'support/support_screen.dart';
import 'staff/document_wallet.dart';
import 'staff/commission_calculator.dart';
import 'branch_manager/customer_onboarding.dart';

class GeneralManagerDashboard extends StatefulWidget {
  const GeneralManagerDashboard({super.key});
  @override
  State<GeneralManagerDashboard> createState() => _GeneralManagerDashboardState();
}

class _GeneralManagerDashboardState extends State<GeneralManagerDashboard> {
  int _tabIndex = 0;
  bool _isLoading = true;
  Map<String, dynamic>? _stats;
  List<dynamic> _managers = [];
  List<dynamic> _announcements = [];
  List<dynamic> _expenseClaims = [];
  List<dynamic> _leaveRequests = [];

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
        auth.apiService.get('/general-manager/dashboard'), 
        auth.apiService.get('/general-manager/zonal-stats'), 
        auth.apiService.get('/promos'),
        auth.apiService.get('/leaves/all-pending'), // GM sees all company pending leaves
        auth.apiService.get('/expenses/pending'),
      ]);

      if (mounted) {
        setState(() {
          _stats = results[0].statusCode == 200 ? jsonDecode(results[0].body) : null;
          _managers = results[1].statusCode == 200 ? jsonDecode(results[1].body) : [];
          _announcements = results[2].statusCode == 200 ? jsonDecode(results[2].body) : [];
          _leaveRequests = results[3].statusCode == 200 ? jsonDecode(results[3].body) : [];
          _expenseClaims = results[4].statusCode == 200 ? jsonDecode(results[4].body) : [];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showAddStaffModal() {
    Navigator.push(context, MaterialPageRoute(builder: (c) => const RegistrationScreen(isStaffMode: true)));
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Color(0xFF1E293B)))
        : IndexedStack(
            index: _tabIndex,
            children: [
              _buildHomeView(auth),
              _buildEnterpriseManagementView(), 
              _buildApprovalsView(),
              const ProfileScreen(),
            ],
          ),
      bottomNavigationBar: _buildModernBottomNav(),
      floatingActionButton: _tabIndex == 0 ? FloatingActionButton.extended(
        onPressed: _showBroadcastModal,
        backgroundColor: const Color(0xFF0F172A),
        icon: const Icon(Icons.campaign_rounded, color: Colors.white),
        label: Text('Enterprise Broadcast', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ) : null,
    );
  }

  Widget _buildHomeView(AuthProvider auth) {
    return SafeArea(
      child: DefaultTabController(
        length: 2,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: _buildHeader(auth),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: TabBar(
                labelColor: const Color(0xFF0F172A),
                labelStyle: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14),
                unselectedLabelColor: Colors.grey,
                indicatorSize: TabBarIndicatorSize.tab,
                indicator: BoxDecoration(
                  color: const Color(0xFF0F172A).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                tabs: const [
                  Tab(text: 'Overview'),
                  Tab(text: 'Workspace'),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _buildOverviewTab(),
                  _buildWorkspaceTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewTab() {
    return RefreshIndicator(
      onRefresh: _loadAllData,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          _buildCompanyRevenueCard(),
          const SizedBox(height: 24),
          _buildEnterpriseStatsGrid(),
          const SizedBox(height: 24),
          _buildEarningsCard(),
          const SizedBox(height: 32),
          _buildWorkingHoursCard(),
          const SizedBox(height: 24),
          _buildAttendancePanel(),
          const SizedBox(height: 24),
          _buildFieldVisitTracker(),
          const SizedBox(height: 32),
          _buildPerformanceChart(),
          const SizedBox(height: 32),
          _buildZonalPerformanceList(),
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildWorkspaceTab() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text('ADMINISTRATIVE TOOLS', style: GoogleFonts.outfit(fontWeight: FontWeight.w900, color: Colors.blueGrey, fontSize: 11, letterSpacing: 1.2)),
        const SizedBox(height: 16),
        _buildModernActionGrid(),
        const SizedBox(height: 100),
      ],
    );
  }

  Widget _buildModernActionGrid() {
    return GridView.count(
      crossAxisCount: 3,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 0.85,
      children: [
        _gridActionCard(Icons.admin_panel_settings_rounded, 'Register ZM', Colors.blueGrey, _showAddStaffModal),
        _gridActionCard(Icons.person_add_alt_1_rounded, 'Register RM', Colors.indigo, _showAddStaffModal),
        _gridActionCard(Icons.business_center_rounded, 'Register BM', Colors.purple, _showAddStaffModal),
        _gridActionCard(Icons.person_add_rounded, 'Add Client', Colors.blue, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BranchManagerCustomerAddScreen()))),
        _gridActionCard(Icons.badge_rounded, 'Add Staff', Colors.teal, _showAddStaffModal),
        _gridActionCard(Icons.calculate_rounded, 'Earnings', Colors.orange, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CommissionCalculator()))),
        _gridActionCard(Icons.folder_shared_rounded, 'Doc Wallet', Colors.indigo, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DocumentWalletScreen()))),
        _gridActionCard(Icons.library_books_rounded, 'Resources', Colors.cyan, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ResourceCenterScreen()))),
        _gridActionCard(Icons.help_center_rounded, 'Help Hub', Colors.pink, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen()))),
      ],
    );
  }

  Widget _gridActionCard(IconData icon, String label, Color color, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          decoration: BoxDecoration(color: color.withOpacity(0.05), borderRadius: BorderRadius.circular(24), border: Border.all(color: color.withOpacity(0.1))),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: color.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4))]), child: Icon(icon, color: color, size: 24)),
              const SizedBox(height: 12),
              Text(label, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 11, color: color.withOpacity(0.8)), textAlign: TextAlign.center),
            ],
          ),
        ),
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
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF2E7D32), Color(0xFF1B5E20)]),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [BoxShadow(color: const Color(0xFF1B5E20).withOpacity(0.3), blurRadius: 30, offset: const Offset(0, 15))],
      ),
      child: Stack(
        children: [
          Positioned(right: -20, top: -20, child: Icon(Icons.stars_rounded, size: 150, color: Colors.white.withOpacity(0.05))),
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
                        Text('COMMISSION DASHBOARD', style: GoogleFonts.outfit(color: Colors.lightGreenAccent, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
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
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.white.withOpacity(0.2))),
                  child: Row(
                    children: [
                      _earningsSubStat('Direct Invest', 'LKR ${_formatCurrency(direct)}', Colors.orangeAccent),
                      Container(height: 30, width: 1, color: Colors.white24),
                      _earningsSubStat('Indirect Override', 'LKR ${_formatCurrency(indirect)}', Colors.cyanAccent),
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

  Widget _earningsAction(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.2))),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 16),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _earningsSubStat(String label, String val, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 10, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(val, style: GoogleFonts.outfit(color: color, fontSize: 14, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildHeader(AuthProvider auth) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xFF0F172A).withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                child: Text('GENERAL MANAGER', style: GoogleFonts.outfit(color: const Color(0xFF0F172A), fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
              ),
              const SizedBox(height: 8),
              Text('Welcome, ${auth.userName?.split(' ')[0] ?? 'GM'}', style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.w900, color: const Color(0xFF1E293B))),
              Text('Overseeing NF Plantation Enterprise Operations', style: TextStyle(color: Colors.blueGrey.withOpacity(0.6), fontSize: 11, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        _profileIcon(),
      ],
    );
  }

  Widget _profileIcon() {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFF0F172A).withOpacity(0.1), width: 3),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      padding: const EdgeInsets.all(6),
      child: Image.asset('assets/images/logo_transparent.png', fit: BoxFit.contain),
    );
  }

  Widget _buildCompanyRevenueCard() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0F172A), Color(0xFF1E293B)]),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [BoxShadow(color: const Color(0xFF0F172A).withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))],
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
                  Text('TOTAL ENTERPRISE REVENUE', style: GoogleFonts.outfit(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
                  const SizedBox(height: 4),
                  Text('LKR ${_formatCurrency(_stats?['totalRevenue'] ?? 0)}', style: GoogleFonts.outfit(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
                ],
              ),
              Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), shape: BoxShape.circle), child: const Icon(Icons.account_balance_rounded, color: Colors.white, size: 28)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEnterpriseStatsGrid() {
    return Row(
      children: [
        _statCardCompact('Zones', _stats?['activeZones'].toString() ?? '0', Icons.public_rounded, Colors.blue),
        const SizedBox(width: 16),
        _statCardCompact('Branches', _stats?['totalBranches'].toString() ?? '0', Icons.store_rounded, Colors.orange),
        const SizedBox(width: 16),
        _statCardCompact('Staff', _stats?['totalStaff'].toString() ?? '0', Icons.people_alt_rounded, Colors.indigo),
      ],
    );
  }

  Widget _statCardCompact(String label, String val, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.grey.shade100)),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 12),
            Text(val, style: GoogleFonts.outfit(fontWeight: FontWeight.w900, fontSize: 18)),
            Text(label, style: TextStyle(color: Colors.grey.shade400, fontSize: 10, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }



  Widget _buildWorkingHoursCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF334155), Color(0xFF0F172A)]), borderRadius: BorderRadius.circular(28)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.access_time_filled_rounded, color: Colors.blueAccent, size: 18),
            const SizedBox(width: 8),
            Text('ENTERPRISE WORKING HOURS', style: GoogleFonts.outfit(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
          ]),
          const SizedBox(height: 20),
          _workHourRow('Mon - Fri', '8:00 AM - 5:00 PM', 'Head Office Operations'),
          const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(color: Colors.white10)),
          _workHourRow('Saturday', '9:00 AM - 1:00 PM', 'Management Review'),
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
        Text(hours, style: GoogleFonts.outfit(color: Colors.blueAccent, fontWeight: FontWeight.bold, fontSize: 15)),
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
          Text('Enterprise Presence', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 17)),
          const SizedBox(height: 20),
          _attendanceBtn(Icons.login_rounded, 'HQ Arrival', 'Log enterprise start time', Colors.green, () => _showToast('Arrival logged')),
          const SizedBox(height: 12),
          _attendanceBtn(Icons.logout_rounded, 'End Day', 'Close enterprise session', Colors.red, () => _showToast('Session closed')),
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
        decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF334155), Color(0xFF1E293B)]), borderRadius: BorderRadius.circular(24)),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Enterprise Audit Tracking', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
            Text('System-wide location logging active', style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 11)),
          ])),
          Switch(value: isTracking, onChanged: (v) => setS(() => isTracking = v), activeColor: Colors.blueAccent),
        ]),
      ),
    );
  }

    final List<dynamic> trend = _stats?['growthTrend'] ?? [0, 0, 0, 0, 0, 0];
    final List<FlSpot> spots = [];
    for (int i = 0; i < trend.length; i++) {
      spots.add(FlSpot(i.toDouble(), double.tryParse(trend[i].toString()) ?? 0.0));
    }

    return Container(
      height: 280, padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(32)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('ENTERPRISE REVENUE GROWTH', style: GoogleFonts.outfit(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
            const Icon(Icons.more_horiz_rounded, color: Colors.white24),
          ]),
          const SizedBox(height: 24),
          Expanded(child: spots.isEmpty || spots.every((s) => s.y == 0)
            ? const Center(child: Text('Insufficient data for enterprise trend', style: TextStyle(color: Colors.white24, fontSize: 12)))
            : LineChart(LineChartData(gridData: FlGridData(show: false), titlesData: FlTitlesData(show: false), borderData: FlBorderData(show: false), lineBarsData: [
                LineChartBarData(spots: spots, isCurved: true, color: Colors.blueAccent, barWidth: 5, dotData: FlDotData(show: false), belowBarData: BarAreaData(show: true, color: Colors.blueAccent.withOpacity(0.1))),
              ]))),
        ],
      ),
    );

  Widget _buildZonalPerformanceList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('ZONAL LEADERSHIP', style: GoogleFonts.outfit(fontWeight: FontWeight.w900, color: Colors.blueGrey, fontSize: 11, letterSpacing: 1.2)),
          Text('See All', style: TextStyle(color: const Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 11)),
        ]),
        const SizedBox(height: 16),
        if (_managers.isEmpty) const Text('No zonal data available', style: TextStyle(fontSize: 12, color: Colors.grey)),
        ..._managers.map((z) => _subordinateItem(z['name'], 'Revenue: LKR ${_formatCurrency(z['revenue'])}', const Color(0xFF1E293B))).toList(),
      ],
    );
  }

  Widget _subordinateItem(String title, String sub, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade100)),
      child: Row(children: [
        Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle), child: Icon(Icons.public_rounded, color: color, size: 20)),
        const SizedBox(width: 16),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          Text(sub, style: TextStyle(color: color.withOpacity(0.7), fontSize: 11, fontWeight: FontWeight.bold)),
        ])),
        const Icon(Icons.chevron_right_rounded, color: Colors.grey, size: 20),
      ]),
    );
  }

  Widget _buildEnterpriseManagementView() {
    return SafeArea(
      child: Column(children: [
        Padding(padding: const EdgeInsets.all(24), child: Text('Enterprise Management', style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold))),
        Expanded(child: ListView(padding: const EdgeInsets.symmetric(horizontal: 24), children: [
          _managementTile(Icons.people_rounded, 'Zonal Managers', 'Manage all ZMs in company', const Color(0xFF1E293B), () => _showToast('Zonal Managers module opening...')),
          _managementTile(Icons.account_balance_rounded, 'All Branches', 'View entire branch network', Colors.teal, () => _showToast('Branch Network opening...')),
          _managementTile(Icons.description_rounded, 'Enterprise Audit', 'Full financial reports', Colors.orange, () => _showToast('Enterprise Audit opening...')),
        ])),
      ]),
    );
  }

  Widget _managementTile(IconData icon, String title, String sub, Color color, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.grey.shade100)),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(children: [
              Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(16)), child: Icon(icon, color: color)),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
                Text(sub, style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ])),
              const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _buildApprovalsView() {
    return DefaultTabController(
      length: 2,
      child: SafeArea(
        child: Column(
          children: [
            Padding(padding: const EdgeInsets.all(24), child: Text('Enterprise Approvals', style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold))),
            TabBar(
              labelColor: const Color(0xFF1E293B), unselectedLabelColor: Colors.grey, indicatorColor: const Color(0xFF1E293B),
              tabs: const [Tab(text: 'Expenses'), Tab(text: 'Leaves')],
            ),
            Expanded(child: TabBarView(children: [_buildExpensesTab(), _buildLeavesTab()])),
          ],
        ),
      ),
    );
  }

  Widget _buildExpensesTab() {
    if (_expenseClaims.isEmpty) return _empty('No pending enterprise expenses.');
    return ListView.builder(
      padding: const EdgeInsets.all(24), itemCount: _expenseClaims.length,
      itemBuilder: (context, i) {
        final c = _expenseClaims[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 16), padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.grey.shade100)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFF1E293B).withOpacity(0.1), shape: BoxShape.circle), child: const Icon(Icons.receipt_long_rounded, color: Color(0xFF1E293B), size: 20)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(c['user']?['name'] ?? 'Staff Member', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
                Text('Branch: ${c['user']?['branch']?['name'] ?? "Unknown"}', style: const TextStyle(fontSize: 10, color: Colors.grey)),
              ])),
              _statusBadge(c['status']),
            ]),
            const SizedBox(height: 16),
            Text('LKR ${c['amount']}', style: GoogleFonts.outfit(fontWeight: FontWeight.w900, fontSize: 18, color: const Color(0xFF1E293B))),
            const SizedBox(height: 8),
            Text(c['description'], style: const TextStyle(fontSize: 13, color: Colors.black54)),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: _actionBtn('Reject', Colors.red, () {})),
              const SizedBox(width: 12),
              Expanded(child: _actionBtn('Approve', Colors.green, () {}, isSolid: true, overrideColor: const Color(0xFF1E293B))),
            ]),
          ]),
        );
      },
    );
  }

  Widget _buildLeavesTab() {
    if (_leaveRequests.isEmpty) return _empty('No pending enterprise leaves.');
    return ListView.builder(
      padding: const EdgeInsets.all(24), itemCount: _leaveRequests.length,
      itemBuilder: (context, i) {
        final l = _leaveRequests[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 16), padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.grey.shade100)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              CircleAvatar(backgroundColor: const Color(0xFF1E293B).withOpacity(0.1), child: const Icon(Icons.calendar_today_rounded, color: Color(0xFF1E293B), size: 18)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l['user']?['name'] ?? 'Staff Member', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
                Text('Leave Request', style: const TextStyle(fontSize: 10, color: Colors.grey)),
              ])),
              _statusBadge(l['status']),
            ]),
            const SizedBox(height: 16),
            Text(l['reason'], style: const TextStyle(fontSize: 13, color: Colors.black87)),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: _actionBtn('Reject', Colors.red, () {})),
              const SizedBox(width: 12),
              Expanded(child: _actionBtn('Approve', Colors.green, () {}, isSolid: true, overrideColor: const Color(0xFF1E293B))),
            ]),
          ]),
        );
      },
    );
  }

  Widget _empty(String msg) => Center(child: Text(msg, style: const TextStyle(color: Colors.grey)));

  Widget _statusBadge(String? status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: Colors.orange.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
      child: Text(status ?? 'PENDING', style: const TextStyle(color: Colors.orange, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  Widget _actionBtn(String label, Color color, VoidCallback onTap, {bool isSolid = false, Color? overrideColor}) {
    Color effectiveColor = isSolid && overrideColor != null ? overrideColor : color;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(color: isSolid ? effectiveColor : Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: effectiveColor)),
        child: Center(child: Text(label, style: TextStyle(color: isSolid ? Colors.white : effectiveColor, fontWeight: FontWeight.bold, fontSize: 12))),
      ),
    );
  }

  void _showBroadcastModal() {
    String _selectedSubject = 'General Announcement';
    final List<String> _subjects = [
      'General Announcement',
      'Holiday / Leave Notice',
      'New Policy Update',
      'System Maintenance',
      'Target & Performance'
    ];
    final _msgCtrl = TextEditingController();

    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setModalState) {
          return Container(
            decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom, left: 24, right: 24, top: 32),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Enterprise Broadcast', style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(16)),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedSubject,
                    isExpanded: true,
                    icon: const Icon(Icons.arrow_drop_down_circle_rounded, color: Color(0xFF1E293B)),
                    items: _subjects.map((s) => DropdownMenuItem(value: s, child: Text(s, style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: const Color(0xFF1E293B))))).toList(),
                    onChanged: (val) {
                      if (val != null) setModalState(() => _selectedSubject = val);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(controller: _msgCtrl, maxLines: 4, decoration: InputDecoration(hintText: 'Type your detailed message here...', filled: true, fillColor: Colors.grey[50], border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none))),
              const SizedBox(height: 32),
              SizedBox(width: double.infinity, height: 56, child: ElevatedButton(onPressed: () {
                Navigator.pop(ctx);
                _showToast('$_selectedSubject broadcast sent successfully!');
              }, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E293B), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), child: const Text('Send to Entire Company', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))),
              const SizedBox(height: 32),
            ]),
          );
        }
      ),
    );
  }

  void _showToast(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  String _formatCurrency(dynamic val) {
    final n = double.tryParse(val.toString()) ?? 0.0;
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return n.toStringAsFixed(0);
  }

  Widget _buildModernBottomNav() {
    return Container(
      margin: const EdgeInsets.all(20), padding: const EdgeInsets.all(8), height: 64,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(32), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20)]),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        _navItem(0, Icons.business_center_rounded, 'Home'),
        _navItem(1, Icons.corporate_fare_rounded, 'Org'),
        _navItem(2, Icons.assignment_turned_in_rounded, 'Approvals'),
        _navItem(3, Icons.person_rounded, 'Profile'),
      ]),
    );
  }

  Widget _navItem(int index, IconData icon, String label) {
    bool isSel = _tabIndex == index;
    return InkWell(
      onTap: () => setState(() => _tabIndex = index), borderRadius: BorderRadius.circular(24),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300), padding: EdgeInsets.symmetric(horizontal: isSel ? 16 : 12, vertical: 8),
        decoration: isSel ? BoxDecoration(color: const Color(0xFF1E293B).withOpacity(0.1), borderRadius: BorderRadius.circular(24)) : null,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: isSel ? const Color(0xFF1E293B) : Colors.grey.shade400, size: 22),
          if (isSel) ...[const SizedBox(width: 8), Text(label, style: GoogleFonts.outfit(color: const Color(0xFF1E293B), fontSize: 13, fontWeight: FontWeight.bold))]
        ]),
      ),
    );
  }
}
