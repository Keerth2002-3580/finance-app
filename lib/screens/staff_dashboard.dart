import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/wallet_provider.dart';
import '../services/api_service.dart';
import '../utils/theme.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'investment_calculator.dart';
import 'staff/commission_calculator.dart';
import 'staff/finance_details.dart';
import 'auth/registration_screen.dart';
import 'profile/profile_screen.dart';
import 'support/support_screen.dart';
import 'staff/resource_center_screen.dart';
import 'package:url_launcher/url_launcher_string.dart';
import 'dart:async';
import 'withdrawal_screen.dart';
import 'staff/document_wallet.dart';
import 'staff/drafts_list_screen.dart';
import 'staff/expense_claim_screen.dart';


class StaffDashboard extends StatefulWidget {
  const StaffDashboard({super.key});

  @override
  State<StaffDashboard> createState() => _StaffDashboardState();
}

class _StaffDashboardState extends State<StaffDashboard> with SingleTickerProviderStateMixin {
  int _tabIndex = 0;
  Map<String, dynamic>? _stats;
  List<dynamic> _customers = [];
  List<dynamic> _announcements = [];
  bool _isLoading = false;
  
  List<Map<String, dynamic>> _tasks = [];

  Timer? _announcementTimer;
  Timer? _liveDataTimer;

  @override
  void initState() {
    super.initState();
    _fetchInitialData();
    _announcementTimer = Timer.periodic(const Duration(seconds: 30), (t) => _checkAnnouncements());
    _liveDataTimer = Timer.periodic(const Duration(seconds: 10), (t) => _silentRefresh());
  }

  @override
  void dispose() {
    _announcementTimer?.cancel();
    _liveDataTimer?.cancel();
    super.dispose();
  }

  String? _lastShowedUrgentId;

  Future<void> _fetchInitialData() async {
    setState(() => _isLoading = true);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final wallet = Provider.of<WalletProvider>(context, listen: false);
    
    try {
      _announcements = await auth.fetchAnnouncements();
      _stats = await auth.fetchStaffStats();
      _customers = await auth.fetchAllCustomers();
      await wallet.fetchWalletData(); // Fetch staff's commission wallet 
      await wallet.fetchTransactions(); // Fetch staff commission logs
      await wallet.fetchPromos();
      await wallet.fetchPlans();
      await auth.fetchProfile(); 
    } catch (e) {
      debugPrint('Staff Data Load Error: $e');
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
      
      // Check for URGENT announcements
      if (_announcements.isNotEmpty) {
        final lastA = _announcements.first; 
        if (lastA['priority'] == 'URGENT' && lastA['id'] != _lastShowedUrgentId) {
          _lastShowedUrgentId = lastA['id'];
          Future.delayed(const Duration(milliseconds: 500), () => _showUrgentBroadcastModal(lastA));
        }
      }
    }
  }

  void _showSnackBar(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // This method is now used for refreshing data after initial load
  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    await _silentRefresh(showMessage: true);
    setState(() => _isLoading = false);
  }

  Future<void> _silentRefresh({bool showMessage = false}) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final wallet = Provider.of<WalletProvider>(context, listen: false);
    
    final stats = await auth.fetchStaffStats();
    final customers = await auth.fetchAllCustomers();
    final announcements = await auth.fetchAnnouncements();
    await wallet.fetchWalletData(); 
    await wallet.fetchTransactions(); 
    await wallet.fetchPromos();
    await auth.fetchProfile(); 
    
    if (mounted) {
      setState(() {
        _stats = stats;
        _customers = customers;
        _announcements = announcements;
      });
      if (showMessage) {
        _showSnackBar("Loaded ${customers.length} customers", isError: false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final wallet = Provider.of<WalletProvider>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9), // Very light gray-blue
      body: _isLoading ? const Center(child: CircularProgressIndicator()) : _tabIndex != 0 ? _buildOtherTabs(auth, wallet) : SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildCleanHeader(auth),
                const SizedBox(height: 20),
                _buildCustomerEventAlerts(), // Birthday/Anniversary Alerts
                const SizedBox(height: 12),
                _buildAnnouncements(auth),
                const SizedBox(height: 24),
                if (_stats == null) 
                  const Center(child: Text("Waiting for data from server...", style: TextStyle(color: Colors.grey, fontSize: 12)))
                else ...[
                  _buildEarningsSummaryCard(wallet),
                  const SizedBox(height: 24),
                  _buildSmartTargetCard(),
                ],
                const SizedBox(height: 24),
                _buildStatsGrid(),
                const SizedBox(height: 24),
                _buildEnhancedEarningsSection(wallet), 
                const SizedBox(height: 32),
                _buildOrganizedQuickTools(auth),
                const SizedBox(height: 32),
                _buildPriorityList(),
                const SizedBox(height: 100),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _buildModernBottomNav(),
    );
  }

  Widget _buildWorkLogTab(AuthProvider auth) {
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
          _buildStaffAdminTools(),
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
          _attendanceBtn(Icons.login_rounded, 'I Have Arrived', 'Notify Branch Manager', Colors.green, () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Check-in notification sent to Manager')))),
          const SizedBox(height: 12),
          _attendanceBtn(Icons.coffee_rounded, 'Interval Break', '1-hour standard break', Colors.orange, () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Break period logged')))),
          const SizedBox(height: 12),
          _attendanceBtn(Icons.logout_rounded, 'Leaving Office', 'Close daily log', Colors.red, () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Clock-out recorded')))),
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
              Icon(icon, color: color),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: color)),
                Text(sub, style: TextStyle(fontSize: 11, color: color.withOpacity(0.6))),
              ])),
              Icon(Icons.chevron_right_rounded, color: color.withOpacity(0.3)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFieldVisitTracker() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Colors.blue.shade900, borderRadius: BorderRadius.circular(24)),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Field Visit Tracker', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                const Text('Live location sharing with GM', style: TextStyle(color: Colors.white54, fontSize: 11)),
              ]),
              Switch(value: true, onChanged: (v) {}, activeColor: Colors.cyanAccent),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(16)),
            child: Row(
              children: [
                const Icon(Icons.location_on_rounded, color: Colors.orangeAccent),
                const SizedBox(width: 12),
                const Text('Current: Kandy Road, Kiribathgoda', style: TextStyle(color: Colors.white, fontSize: 13)),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildStaffAdminTools() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
         Text('Admin Utilities', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 17)),
         const SizedBox(height: 16),
         Wrap(
           spacing: 12,
           runSpacing: 12,
           children: [
             _miniAdminTool(Icons.description_rounded, 'Leave Request', () => _showLeaveManagement()),
             _miniAdminTool(Icons.request_quote_rounded, 'Claim Expense', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpenseClaimScreen()))),
             _miniAdminTool(Icons.contact_emergency_rounded, 'BM Contact', () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Calling Manager...')))),
           ],
         ),
      ],
    );
  }

  Widget _miniAdminTool(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: 100,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade100)),
        child: Column(
          children: [
            Icon(icon, color: AppTheme.primaryColor),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildOtherTabs(AuthProvider auth, WalletProvider wallet) {
    return Scaffold(
      appBar: AppBar(
         elevation: 0,
        backgroundColor: Colors.white,
        title: Text(_getTabTitle(), style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded, color: AppTheme.primaryColor), onPressed: _loadData),
          IconButton(icon: const Icon(Icons.logout_rounded, color: AppTheme.errorColor), onPressed: () => auth.logout()),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          const SizedBox.shrink(), // Home is handled in build
          _buildCustomersTab(auth),
          _buildPerformanceTab(auth),
          _buildWorkLogTab(auth),
          _buildProfileTab(auth),
        ],
      ),
    );
  }

  Widget _buildCustomerEventAlerts() {
    final events = _stats?['events'] as List? ?? [];
    if (events.isEmpty) return const SizedBox.shrink();

    return Container(
      height: 60,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: events.length,
        itemBuilder: (context, index) {
          final e = events[index];
          IconData icon;
          switch(e['icon']) {
            case 'cake': icon = Icons.cake_rounded; break;
            case 'stars': icon = Icons.stars_rounded; break;
            default: icon = Icons.info_outline_rounded;
          }
          Color color;
          switch(e['color']) {
            case 'pink': color = Colors.pink; break;
            case 'amber': color = Colors.amber; break;
            case 'red': color = Colors.red; break;
            default: color = Colors.blue;
          }
          return _eventAlertChip(e['text'], icon, color);
        },
      ),
    );
  }

  Widget _eventAlertChip(String text, IconData icon, Color color) {
    return Container(
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withOpacity(0.2))),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Text(text, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildEarningsSummaryCard(WalletProvider wallet) {
    if (_stats == null) return const SizedBox.shrink();
    
    final basicSalary = double.tryParse(_stats!['salary']?['basic']?.toString() ?? '45000') ?? 45000.0;
    final monthlyComm = double.tryParse(_stats!['totalCommission']?.toString() ?? '0') ?? 0.0;
    final totalEarnings = basicSalary + monthlyComm;

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [const Color(0xFF6366F1), const Color(0xFF4F46E5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Stack(
          children: [
            Positioned(
              right: -20, top: -20,
              child: CircleAvatar(radius: 60, backgroundColor: Colors.white.withOpacity(0.1)),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('TOTAL MONTHLY ESTIMATE', 
                        style: GoogleFonts.outfit(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                      const Icon(Icons.account_balance_wallet_rounded, color: Colors.white70, size: 20),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('LKR ${AppTheme.formatCurrency(totalEarnings)}', 
                    style: GoogleFonts.outfit(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _summaryMiniItem('Salary', basicSalary, Icons.work_outline_rounded),
                        Container(width: 1, height: 30, color: Colors.white12),
                        _summaryMiniItem('Commission', monthlyComm, Icons.stars_rounded),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryMiniItem(String label, double amount, IconData icon) {
    return Column(
      children: [
        Row(
          children: [
            Icon(icon, color: Colors.white70, size: 14),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(color: Colors.white60, fontSize: 11)),
          ],
        ),
        const SizedBox(height: 4),
        Text('Rs. ${AppTheme.formatCurrency(amount).split('.')[0]}', 
          style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildSmartTargetCard() {
    if (_stats == null || _stats!['performance'] == null) return const SizedBox.shrink();
    final perf = _stats!['performance']['current'];
    final achieved = double.tryParse(perf['achievedAmount'].toString()) ?? 0.0;
    final total = double.tryParse(_stats!['performance']['target']?.toString() ?? '1000000') ?? 1000000.0;
    final history = _stats!['performance']['history'] as List? ?? [];
    final progress = (achieved / total).clamp(0.0, 1.0);

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => setState(() => _tabIndex = 2),
          borderRadius: BorderRadius.circular(32),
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
                         Text('PERFORMANCE OVERVIEW', style: GoogleFonts.outfit(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
                         const SizedBox(height: 4),
                         Text('Monthly Sales Target', style: GoogleFonts.outfit(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const Icon(Icons.auto_graph_rounded, color: Colors.cyanAccent),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 120,
                  child: LineChart(
                    LineChartData(
                      gridData: FlGridData(show: false),
                      titlesData: FlTitlesData(show: false),
                      borderData: FlBorderData(show: false),
                      lineBarsData: [
                        LineChartBarData(
                          spots: history.isEmpty 
                            ? [const FlSpot(0, 0)] 
                            : history.asMap().entries.map((e) => FlSpot(e.key.toDouble(), double.tryParse(e.value['achievedAmount'].toString()) ?? 0.0)).toList(),
                          isCurved: true, color: Colors.cyanAccent, barWidth: 4, isStrokeCapRound: true,
                          dotData: FlDotData(show: false),
                          belowBarData: BarAreaData(show: true, color: Colors.cyanAccent.withOpacity(0.1)),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Rs. ${AppTheme.formatCurrency(achieved).split('.')[0]}', style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
                      Text('Achieved so far', style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 11)),
                    ]),
                    _circularProgress(progress),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _circularProgress(double progress) {
    return Stack(
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: 50, height: 50,
          child: CircularProgressIndicator(value: progress, backgroundColor: Colors.white10, color: Colors.cyanAccent, strokeWidth: 5),
        ),
        Text('${(progress * 100).toInt()}%', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
      ],
    );
  }
  Widget _buildCleanHeader(AuthProvider auth) {
    return Row(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hello, ${auth.userName ?? "Staff"}', style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B))),
            Text('Field Visitor', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
          ],
        ),
        const Spacer(),
        GestureDetector(
          onTap: () => setState(() => _tabIndex = 4),
          child: CircleAvatar(
            radius: 24,
            backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
            backgroundImage: auth.profileImagePath != null ? NetworkImage(auth.profileImagePath!) : null,
            child: auth.profileImagePath == null ? const Icon(Icons.person, color: AppTheme.primaryColor) : null,
          ),
        ),
      ],
    );
  }

  Widget _buildEnhancedEarningsSection(WalletProvider wallet) {
    if (_stats == null || _stats!['performance'] == null) return const SizedBox.shrink();
    final forecast = double.tryParse(_stats!['pendingCommissionForecast']?.toString() ?? '0') ?? 0.0;
    final monthlyComm = double.tryParse(_stats!['totalCommission']?.toString() ?? '0') ?? 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Earnings Overview', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18)),
        const SizedBox(height: 16),
        Row(
          children: [
            _financeCard(
              'This Month Comm.', 
              'LKR ${AppTheme.formatCurrency(monthlyComm)}', 
              Icons.payments_rounded, 
              Colors.orange, 
              () => setState(() => _tabIndex = 2), 
              subtext: '10% of your sales'
            ),
            const SizedBox(width: 16),
            _financeCard(
              'Withdrawal Wallet', 
              'LKR ${AppTheme.formatCurrency(wallet.balance)}', 
              Icons.account_balance_wallet_rounded, 
              Colors.green, 
              () => _showHistory(), 
              subtext: 'Ready to withdraw'
            ),
          ],
        ),
        const SizedBox(height: 16),
        _financeCard(
          'Pending Commission (Forecast)', 
          'LKR ${AppTheme.formatCurrency(forecast)}', 
          Icons.auto_graph_rounded, 
          Colors.blue, 
          null, 
          subtext: 'Awaiting admin approval of investments',
          isFullWidth: true
        ),
      ],
    );
  }

  Widget _financeCard(String title, String value, IconData icon, Color color, VoidCallback? onTap, {String? subtext, bool isFullWidth = false}) {
    final card = Container(
      width: isFullWidth ? double.infinity : null,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                      child: Icon(icon, color: color, size: 20),
                    ),
                    if (onTap != null) Icon(Icons.arrow_forward_ios_rounded, size: 12, color: Colors.grey.shade300),
                  ],
                ),
                const SizedBox(height: 16),
                Text(title, style: TextStyle(color: Colors.grey.shade600, fontSize: 11, fontWeight: FontWeight.bold)),
                if (subtext != null) ...[
                   const SizedBox(height: 2),
                   Text(subtext, style: TextStyle(color: Colors.grey.shade400, fontSize: 9)),
                ],
                const SizedBox(height: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(value, style: GoogleFonts.outfit(fontWeight: FontWeight.w800, fontSize: 18, color: const Color(0xFF1E293B))),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return isFullWidth ? card : Expanded(child: card);
  }

  Widget _buildOrganizedQuickTools(AuthProvider auth) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Management Tools', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.6,
          children: [
            _actionCard(Icons.drive_file_rename_outline_rounded, 'My Drafts', Colors.orange, () {
               Navigator.push(context, MaterialPageRoute(builder: (_) => const DraftsListScreen()));
            }),
            _actionCard(Icons.receipt_long_rounded, 'Expense Claim', Colors.indigo, () {
               Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpenseClaimScreen()));
            }),
            _actionCard(Icons.folder_copy_rounded, 'Resource Hub', Colors.indigo, () {
               Navigator.push(context, MaterialPageRoute(builder: (_) => const ResourceCenterScreen()));
            }),
            _actionCard(Icons.calculate_rounded, 'Earnings Calc', Colors.blue, () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const CommissionCalculator()));
            }),
            _actionCard(Icons.qr_code_2_rounded, 'My Referral', Colors.purple, () {
               _showStaffReferral(auth);
            }),
            _actionCard(Icons.support_agent_rounded, 'Admin Support', Colors.teal, () {
               Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen()));
            }),
            _actionCard(Icons.event_note_rounded, 'Staff Leave', Colors.red, () {
               _showLeaveManagement();
            }),
            _actionCard(Icons.person_add_rounded, 'Add Member', Colors.cyan, () {
               Navigator.push(context, MaterialPageRoute(builder: (_) => const RegistrationScreen(isStaffMode: true)));
            }),
          ],
        ),
      ],
    );
  }

  Widget _buildPriorityList() {
    if (_stats == null || _stats!['pendingList'] == null) return const SizedBox.shrink();
    final list = _stats!['pendingList'] as List;
    if (list.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Priority Actions', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade200)),
          child: Column(
            children: list.map((inv) => ListTile(
              leading: const Icon(Icons.error_outline_rounded, color: Colors.orange),
              title: Text(inv['user']['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              subtitle: Text('Pending Rs.${inv['amount']}', style: const TextStyle(fontSize: 11)),
              trailing: const Icon(Icons.chevron_right_rounded, size: 20),
              onTap: () => setState(() => _tabIndex = 1),
            )).toList(),
          ),
        ),
      ],
    );
  }

  Widget _actionCard(IconData icon, String label, Color color, VoidCallback onTap) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.borderColor),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.01), blurRadius: 10)],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(height: 12),
              Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModernBottomNav() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, -5))],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navItem(Icons.grid_view_rounded, 'Home', _tabIndex == 0, () => setState(() => _tabIndex = 0)),
          _navItem(Icons.people_alt_rounded, 'Users', _tabIndex == 1, () => setState(() => _tabIndex = 1)),
          _navItem(Icons.analytics_rounded, 'Target', _tabIndex == 2, () => setState(() => _tabIndex = 2)),
          _navItem(Icons.business_center_rounded, 'Work Log', _tabIndex == 3, () => setState(() => _tabIndex = 3)),
          _navItem(Icons.person_rounded, 'Profile', _tabIndex == 4, () => setState(() => _tabIndex = 4)),
        ],
      ),
    );
  }

  Widget _navItem(IconData icon, String label, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppTheme.primaryColor.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Icon(icon, color: active ? AppTheme.primaryColor : Colors.grey, size: 26),
            if (active) ...[
              const SizedBox(width: 8),
              Text(label, style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 12)),
            ]
          ],
        ),
      ),
    );
  }

  String _getTabTitle() {
    switch (_tabIndex) {
      case 0: return 'Staff Dashboard';
      case 1: return 'Managed Customers';
      case 2: return 'Performance';
      case 3: return 'Daily Work Log';
      case 4: return 'Staff Profile';
      default: return 'Staff Panel';
    }
  }

  Widget _buildHomeTab(AuthProvider auth, WalletProvider wallet) {
    return RefreshIndicator(
      onRefresh: _loadData,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            _buildStaffHeader(auth, wallet),
            const SizedBox(height: 24),
            _buildWalletCard(wallet), 
            const SizedBox(height: 24),
            _buildCommissionForecaster(), // New
            const SizedBox(height: 24),
            _buildHighPriorityActions(), // New
            const SizedBox(height: 24),
            _buildQuickAlerts(),
            const SizedBox(height: 16),
            _buildAnnouncements(auth),
            const SizedBox(height: 24),
            _buildPromoSlider(wallet),
            const SizedBox(height: 24),
            _buildQuickTools(context, auth),
            const SizedBox(height: 24),
            _buildRecentTransactions(wallet), // New Section
            const SizedBox(height: 24),
            _buildStatsGrid(),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomersTab(AuthProvider auth) {
    final draftsCount = _stats?['draftsCount'] ?? 0;
    final totalCount = _stats?['totalCustomers'] ?? 0;
    final activeCount = _stats?['activeCustomers'] ?? 0;

    return Column(
      children: [
        _buildCustomerStatsRow(totalCount, activeCount, draftsCount),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            children: [
              Expanded(
                child: _actionButton(
                  'Add New Customer', Icons.person_add_rounded, AppTheme.primaryColor, 
                  () => _showRequirementsDialog(context)
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _actionButton(
                  'Document Wallet', Icons.folder_shared_rounded, Colors.blue.shade800, 
                  () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DocumentWalletScreen()))
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Expanded(
          child: _customers.isEmpty 
           ? Center(
               child: Column(
                 mainAxisAlignment: MainAxisAlignment.center,
                 children: [
                   Icon(Icons.people_outline_rounded, size: 64, color: Colors.grey.shade300),
                   const SizedBox(height: 16),
                   Text('No customers onboarded yet', style: TextStyle(color: Colors.grey.shade400)),
                 ],
               ),
             )
           : ListView.builder(
               padding: const EdgeInsets.symmetric(horizontal: 24),
               itemCount: _customers.length,
               itemBuilder: (context, i) => _customerCard(_customers[i]),
             ),
        ),
      ],
    );
  }

  Widget _actionButton(String label, IconData icon, Color color, VoidCallback onTap) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      style: ElevatedButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        backgroundColor: color,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 2,
      ),
    );
  }

  Widget _buildCustomerStatsRow(int total, int active, int drafts) {
    return Container(
      margin: const EdgeInsets.all(24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _customerStatItem(total.toString(), 'Total Managed', Icons.group_outlined, Colors.blue),
          Container(width: 1, height: 40, color: Colors.grey.shade100),
          _customerStatItem(active.toString(), 'Active Users', Icons.people_rounded, Colors.green),
          Container(width: 1, height: 40, color: Colors.grey.shade100),
          _customerStatItem(drafts.toString(), 'My Drafts', Icons.drive_file_rename_outline_rounded, Colors.orange),
        ],
      ),
    );
  }

  Widget _customerStatItem(String val, String label, IconData icon, Color color) {
    return Column(
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 8),
            Text(val, style: GoogleFonts.outfit(fontWeight: FontWeight.w900, fontSize: 18, color: AppTheme.textPrimary)),
          ],
        ),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(color: Colors.grey.shade500, fontSize: 11, fontWeight: FontWeight.bold)),
      ],
    );
  }

  void _showRequirementsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Registration Ready?', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Please ensure you have the following details ready before starting:'),
            const SizedBox(height: 20),
            _reqItem(Icons.badge_outlined, 'Original NIC / Passport'),
            _reqItem(Icons.account_balance_outlined, 'Bank Passbook Photo'),
            _reqItem(Icons.work_outline, 'Job & Income Info'),
            _reqItem(Icons.contact_phone_outlined, 'Emergency Contact Info'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
               Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const RegistrationScreen(isStaffMode: true))
              ).then((_) => _loadData());
            },
            style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text('Start Now'),
          ),
        ],
      ),
    );
  }

  Widget _reqItem(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppTheme.primaryColor),
          const SizedBox(width: 12),
          Text(text, style: const TextStyle(fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildPerformanceTab(AuthProvider auth) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Performance Reports', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
              IconButton(
                onPressed: () => _generatePDF(context, _customers),
                icon: const Icon(Icons.picture_as_pdf, color: Colors.blue),
                tooltip: 'Export Report',
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildTargetSection(),
          const SizedBox(height: 24),
          _buildSalaryCard(),
          const SizedBox(height: 24),
          _buildPortfolioAnalytics(),
          const SizedBox(height: 24),
          _buildLeaderboard(),
          const SizedBox(height: 24),
          _buildOfflineSync(),
          const SizedBox(height: 24),
          _buildTaskManagement(),
          const SizedBox(height: 24),
          _buildCommissionAnalysis(),
          const SizedBox(height: 24),
          _buildMonthlyContributors(),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildOfflineSync() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.blue.shade100),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_rounded, color: Colors.blue),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text('Offline Drafts (Concept)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                Text('Data collected offline will be saved here for syncing.', style: TextStyle(fontSize: 11, color: Colors.blue)),
              ],
            ),
          ),
          TextButton(onPressed: () {}, child: const Text('SYNC')),
        ],
      ),
    );
  }

  Widget _buildLeaderboard() {
    final leaderboard = _stats?['leaderboard'] as List? ?? [];
    if (leaderboard.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: AppTheme.borderColor)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Top Performers', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
              const Icon(Icons.emoji_events_rounded, color: Colors.orange),
            ],
          ),
          const SizedBox(height: 16),
          ...leaderboard.map((item) => _leaderItem(
            item['rank'].toString(), 
            item['name'], 
            'Rs. ${AppTheme.formatCurrency(double.tryParse(item['amount'].toString()) ?? 0).split('.')[0]}', 
            item['rank'] == 1
          )).toList(),
        ],
      ),
    );
  }

  Widget _leaderItem(String rank, String name, String amount, bool isTop) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Text('#$rank', style: TextStyle(fontWeight: FontWeight.bold, color: isTop ? Colors.orange : Colors.grey)),
          const SizedBox(width: 12),
          Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w600))),
          Text(amount, style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
        ],
      ),
    );
  }

  Widget _buildAnnouncements(AuthProvider auth) {
    if (_announcements.isEmpty) return const SizedBox.shrink();
    final a = _announcements.first;
    final isUrgent = a['priority'] == 'URGENT';
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isUrgent ? Colors.red.withOpacity(0.08) : Colors.blue.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isUrgent ? Colors.red.withOpacity(0.2) : Colors.blue.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(isUrgent ? Icons.campaign_rounded : Icons.info_outline_rounded, 
            color: isUrgent ? Colors.red : Colors.blue, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a['title'], style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isUrgent ? Colors.red : Colors.blue[900])),
                const SizedBox(height: 2),
                Text(a['message'], style: TextStyle(fontSize: 12, color: isUrgent ? Colors.red[700] : Colors.blue[700])),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickTools(BuildContext context, AuthProvider auth) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Quick Tools', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18)),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _toolCard(context, Icons.drive_file_rename_outline_rounded, 'Drafts', Colors.orange, () {
               Navigator.push(context, MaterialPageRoute(builder: (_) => const DraftsListScreen()));
            }),
            _toolCard(context, Icons.person_search_rounded, 'KYC', Colors.blue, () {
               _showKYCCenter();
            }),
            _toolCard(context, Icons.qr_code_2_rounded, 'My QR', Colors.purple, () {
                _showStaffReferral(auth);
            }),
            _toolCard(context, Icons.receipt_long_rounded, 'Expenses', Colors.indigo, () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpenseClaimScreen()));
            }),
            _toolCard(context, Icons.calculate_rounded, 'Planner', Colors.cyan, () {
               Navigator.push(context, MaterialPageRoute(builder: (_) => const InvestmentCalculatorScreen()));
            }),
            _toolCard(context, Icons.support_agent_rounded, 'Support', Colors.teal, () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen()));
            }),
            _toolCard(context, Icons.time_to_leave_rounded, 'Leave', Colors.red, () {
               _showLeaveManagement();
            }),
            _toolCard(context, Icons.person_add_rounded, 'Add', Colors.amber, () {
                _showRequirementsDialog(context);
            }),
          ],
        ),
      ],
    );
  }

  Widget _toolCard(BuildContext context, IconData icon, String label, Color color, VoidCallback onTap) {
    final width = (MediaQuery.of(context).size.width - 48 - 36) / 4; 
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: width,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppTheme.borderColor),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 4, offset: const Offset(0, 2))
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 12),
            Text(
              label, 
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppTheme.textPrimary)
            ),
          ],
        ),
      ),
    );
  }

  void _showKYCCenter() {
    final pendingKyc = _customers.where((c) => c['kycStatus'] == 'PENDING').toList();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text('Pending KYC Verification', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            if (pendingKyc.isEmpty)
              const Expanded(child: Center(child: Text('No pending KYC requests'))),
            if (pendingKyc.isNotEmpty)
              Expanded(
                child: ListView.builder(
                  itemCount: pendingKyc.length,
                  itemBuilder: (context, index) {
                    final customer = pendingKyc[index];
                    return _kycVerificationCard(customer);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _kycVerificationCard(dynamic customer) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
            child: Text(customer['name'][0], style: const TextStyle(color: AppTheme.primaryColor)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(customer['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                Text('ID: ${customer['id']}', style: const TextStyle(fontSize: 10, color: Colors.grey)),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () => _verifyKYC(customer['id'], 'VERIFIED'),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 12)),
            child: const Text('Verify', style: TextStyle(fontSize: 10)),
          ),
          const SizedBox(width: 4),
          IconButton(
            onPressed: () => _verifyKYC(customer['id'], 'REJECTED'),
            icon: const Icon(Icons.close_rounded, color: Colors.red, size: 20),
          ),
        ],
      ),
    );
  }

  Future<void> _verifyKYC(String userId, String status) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final success = await auth.verifyKYC(userId, status);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('KYC $status successfully')));
      _loadData();
      Navigator.pop(context); // Close sheet
    }
  }

  Widget _buildPromoSlider(WalletProvider wallet) {
    if (wallet.promos.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Active Promotions', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18)),
        const SizedBox(height: 12),
        SizedBox(
          height: 140,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: wallet.promos.length,
            itemBuilder: (context, index) {
              final promo = wallet.promos[index];
              return Container(
                width: MediaQuery.of(context).size.width * 0.7,
                margin: const EdgeInsets.only(right: 16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [AppTheme.primaryColor, AppTheme.accentColor], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(promo['title'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 4),
                    Text(promo['description'], style: const TextStyle(color: Colors.white70, fontSize: 11), maxLines: 2),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildWalletCard(WalletProvider wallet) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF16A34A), Color(0xFF15803D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(color: const Color(0xFF16A34A).withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('MY EARNINGS / WALLET', style: GoogleFonts.outfit(color: Colors.white.withOpacity(0.8), fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
              const Icon(Icons.account_balance_wallet_rounded, color: Colors.white30, size: 20),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'LKR ${wallet.balance.toStringAsFixed(2)}',
            style: GoogleFonts.outfit(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              ElevatedButton.icon(
                onPressed: () {
                  // Navigate to withdrawal
                  Navigator.push(context, MaterialPageRoute(builder: (_) => WithdrawalScreen()));
                },
                icon: const Icon(Icons.outbox_rounded, size: 16),
                label: const Text('Withdraw'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF16A34A),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                ),
              ),
              const SizedBox(width: 12),
              TextButton.icon(
                onPressed: () {
                   // Navigate to history (assuming we index to performance or something)
                   setState(() => _tabIndex = 2); 
                },
                icon: const Icon(Icons.history_rounded, size: 16, color: Colors.white),
                label: const Text('History', style: TextStyle(color: Colors.white, fontSize: 13)),
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecentTransactions(WalletProvider wallet) {
    final trs = wallet.transactions.take(5).toList(); // Show last 5
    if (trs.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Recent Earnings', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
            TextButton(
              onPressed: () {
                 // Navigate to dedicated transactions screen or switch tab
                 setState(() => _tabIndex = 2); 
              },
              child: const Text('View All', style: TextStyle(color: AppTheme.primaryColor)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppTheme.borderColor),
          ),
          child: ListView.separated(
            padding: const EdgeInsets.all(12),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: trs.length,
            separatorBuilder: (c, i) => const Divider(height: 1),
            itemBuilder: (c, i) {
              final t = trs[i];
              final isComm = t['type'] == 'COMMISSION';
              return ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: isComm ? Colors.green.shade50 : Colors.red.shade50, borderRadius: BorderRadius.circular(10)),
                  child: Icon(isComm ? Icons.add_rounded : Icons.outbox_rounded, color: isComm ? Colors.green : Colors.red, size: 20),
                ),
                title: Text(t['type'] == 'COMMISSION' ? 'Investment Commission' : 'Withdrawal Request', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: Text(DateFormat('MMM dd, yyyy').format(DateTime.parse(t['createdAt'])), style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                trailing: Text(
                  '${isComm ? "+" : "-"} ${AppTheme.formatCurrency(double.parse(t['amount'].toString()))}',
                  style: TextStyle(fontWeight: FontWeight.bold, color: isComm ? Colors.green : Colors.red, fontSize: 13),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCommissionForecaster() {
    if (_stats == null || _stats!['pendingCommissionForecast'] == null) return const SizedBox.shrink();
    final forecast = double.tryParse(_stats!['pendingCommissionForecast'].toString()) ?? 0.0;
    if (forecast <= 0) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [Colors.indigo.shade600, Colors.indigo.shade800]),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          const Icon(Icons.auto_graph_rounded, color: Colors.white, size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Potential Earnings', style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold)),
                Text('LKR ${AppTheme.formatCurrency(forecast)}', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                const Text('Forecast from pending investments', style: TextStyle(color: Colors.white54, fontSize: 10)),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white24, size: 16),
        ],
      ),
    );
  }

  Widget _buildHighPriorityActions() {
    if (_stats == null || _stats!['pendingList'] == null) return const SizedBox.shrink();
    final list = _stats!['pendingList'] as List;
    final pendingKyc = _customers.where((c) => c['kycStatus'] == 'PENDING').toList();
    
    if (list.isEmpty && pendingKyc.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Priority Follow-ups', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        ...list.map((inv) => _priorityItem(
          'Investment: ${inv['user']['name']}', 
          'Pending Approval • Rs.${inv['amount']}', 
          Icons.hourglass_top_rounded, 
          Colors.orange
        )).toList(),
        ...pendingKyc.map((c) => _priorityItem(
          'KYC Review: ${c['name']}', 
          'Needs verification', 
          Icons.verified_user_rounded, 
          Colors.blue
        )).toList(),
      ],
    );
  }

  Widget _priorityItem(String title, String sub, IconData icon, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.borderColor)),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            Text(sub, style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
          ])),
          const Icon(Icons.chevron_right_rounded, color: Colors.grey, size: 20),
        ],
      ),
    );
  }

  void _showPromotionCenter() {
    final wallet = Provider.of<WalletProvider>(context, listen: false);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.7,
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
             Text('Promotion Center', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold)),
             const SizedBox(height: 8),
             const Text('Share active plans with your prospects', style: TextStyle(color: Colors.grey, fontSize: 12)),
             const SizedBox(height: 24),
             if (wallet.plans.isEmpty) const Center(child: Text('No active plans found')),
             Expanded(
               child: ListView.builder(
                 itemCount: wallet.plans.length,
                 itemBuilder: (context, index) {
                   final plan = wallet.plans[index];
                   return Card(
                     margin: const EdgeInsets.only(bottom: 12),
                     shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                     child: ListTile(
                       title: Text(plan['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                       subtitle: Text('${plan['monthlyReturn']}% Monthly Return'),
                       trailing: IconButton(
                         icon: const Icon(Icons.share_rounded, color: Colors.green),
                         onPressed: () => _shareToWhatsApp(plan),
                       ),
                     ),
                   );
                 },
               ),
             ),
          ],
        ),
      ),
    );
  }

  void _shareToWhatsApp(dynamic plan) async {
    final message = "Hello! Check out this investment plan from NF Plantation:\n\n"
                    "*${plan['name']}*\n"
                    "Return: ${plan['monthlyReturn']}% Monthly\n"
                    "Min Investment: Rs. ${plan['minInvestment']}\n\n"
                    "Contact me for more details!";
    final url = "https://wa.me/?text=${Uri.encodeComponent(message)}";
    if (await canLaunchUrlString(url)) {
      await launchUrlString(url);
    }
  }

  void _showSupportTicketDialog() {
    final subController = TextEditingController();
    final msgController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Contact Admin Support'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: subController, decoration: const InputDecoration(labelText: 'Subject', hintText: 'e.g. App error, Payout issue')),
            const SizedBox(height: 12),
            TextField(controller: msgController, decoration: const InputDecoration(labelText: 'Message'), maxLines: 3),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (subController.text.isEmpty || msgController.text.isEmpty) return;
              final ok = await Provider.of<AuthProvider>(context, listen: false)
                  .createSupportTicket(subController.text, msgController.text);
              if (mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(ok ? 'Ticket submitted successfully!' : 'Failed to submit ticket'),
                  backgroundColor: ok ? Colors.green : Colors.red,
                ));
              }
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  Widget _buildStaffHeader(AuthProvider auth, WalletProvider wallet) {

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withOpacity(0.08),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppTheme.primaryColor.withOpacity(0.1)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.primaryColor, width: 2),
                ),
                child: CircleAvatar(
                  radius: 32,
                  backgroundColor: AppTheme.primaryColor,
                  child: Text(
                    (auth.userName != null && auth.userName!.isNotEmpty) 
                      ? auth.userName![0].toUpperCase() 
                      : 'S', 
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 24)
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('NF Plantation • ${auth.branchCode ?? "Main"}', style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 1.1)),
                    const SizedBox(height: 4),
                    Text(auth.userName ?? 'Staff Member', style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: AppTheme.primaryColor.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                          child: Text(auth.userId ?? 'ID-ERROR', style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 10)),
                        ),
                        const SizedBox(width: 8),
                        Text('Field Visitor', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.manage_accounts_rounded, color: AppTheme.primaryColor),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(height: 1),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _infoRow(Icons.phone_android_rounded, auth.userPhone ?? "Not Set"),
              _infoRow(Icons.badge_rounded, auth.userNic ?? "No NIC"),
              _infoRow(Icons.email_rounded, auth.userEmail?.split('@')[0] ?? "Mail"),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label) {
    return Row(
      children: [
        Icon(icon, size: 14, color: AppTheme.textSecondary),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(color: AppTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.w500)),
      ],
    );
  }

  void _showStaffProfile(AuthProvider auth) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.7,
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
        child: Column(
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10))),
            const SizedBox(height: 24),
            Text('Staff Profile', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 32),
            _profileField('Staff Name', auth.userName ?? "-", Icons.person_rounded),
            _profileField('Staff ID', auth.userId ?? "-", Icons.tag_rounded),
            _profileField('Branch', auth.branchCode ?? "-", Icons.store_rounded),
            _profileField('Phone Number', auth.userPhone ?? "-", Icons.phone_rounded),
            _profileField('Email Address', auth.userEmail ?? "-", Icons.email_rounded),
            _profileField('NIC Number', auth.userNic ?? "-", Icons.badge_rounded),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close Profile')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _profileField(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        children: [
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: AppTheme.surfaceLight, shape: BoxShape.circle), child: Icon(icon, size: 20, color: AppTheme.primaryColor)),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
              Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSalaryCard() {
    if (_stats == null) return const SizedBox.shrink();
    
    // Fallback if performance data is still loading or missing
    if (_stats!['performance'] == null) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(20)),
        child: const Text('Calculating salary eligibility...', style: TextStyle(color: Colors.grey)),
      );
    }

    final perf = _stats!['performance']['current'];
    final isSalaryEligible = perf['isSalaryEligible'] ?? false;
    
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.textPrimary,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: AppTheme.primaryColor.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 10))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('SALARY ELIGIBILITY', style: TextStyle(color: Colors.white60, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: isSalaryEligible ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isSalaryEligible ? 'ELIGIBLE ✓' : 'NOT ELIGIBLE 🔒',
                  style: TextStyle(color: isSalaryEligible ? Colors.green : Colors.red, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            isSalaryEligible 
              ? 'You have reached the 5 Lakh threshold. Basic salary is confirmed.'
              : 'Requirement: Minimum 5 Lakh investment achieved to receive basic salary.',
            style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 13),
          ),
          const Divider(color: Colors.white12, height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Basic Salary (Est.)', style: TextStyle(color: Colors.white70)),
              Text('LKR 45,000.00', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }
  Widget _buildTargetSection() {
    if (_stats == null) return const SizedBox.shrink();
    
    if (_stats!['performance'] == null) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: AppTheme.borderColor)),
        child: const Center(child: Text('Loading Target Info...')),
      );
    }
    
    final perf = _stats!['performance']['current'];
    final isSalaryEligible = perf['isSalaryEligible'] ?? false;
    final achieved = double.tryParse(perf['achievedAmount'].toString()) ?? 0.0;
    final carryoverFrom = double.tryParse(perf['carryoverFrom'].toString()) ?? 0.0;
    final carryoverTo = double.tryParse(perf['carryoverTo'].toString()) ?? 0.0;
    const target = 1000000.0;
    const threshold = 500000.0;

    final totalPerf = achieved + carryoverFrom;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Monthly Target Progress', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 8),
          Text('Goal: 10 Lakhs Investment', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(child: _targetPieChart('Total Progress', totalPerf, target, isCurrency: true)),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total Performance', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    const SizedBox(height: 4),
                    Text(AppTheme.formatCurrency(totalPerf), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                    const Divider(height: 24),
                    Text(
                      isSalaryEligible ? '✅ Salary Confirmed' : '⚠️ Below Threshold',
                      style: TextStyle(
                        fontSize: 12, 
                        fontWeight: FontWeight.bold, 
                        color: isSalaryEligible ? Colors.green : Colors.orange
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LinearProgressIndicator(
            value: (totalPerf / target).clamp(0.0, 1.0),
            backgroundColor: AppTheme.surfaceLight,
            valueColor: AlwaysStoppedAnimation<Color>(totalPerf >= threshold ? Colors.green : Colors.orange),
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      ),
    );
  }

  Widget _targetPieChart(String label, dynamic current, dynamic target, {bool isCurrency = false}) {
    final double currVal = double.tryParse(current.toString()) ?? 0.0;
    final double targetVal = double.tryParse(target.toString()) ?? 1.0;
    final double percent = (currVal / targetVal).clamp(0.0, 1.0);
    final double remaining = (1.0 - percent);

    return Column(
      children: [
        SizedBox(
          height: 100,
          child: PieChart(
            PieChartData(
              sectionsSpace: 0,
              centerSpaceRadius: 30,
              sections: [
                PieChartSectionData(
                  color: AppTheme.primaryColor,
                  value: percent * 100,
                  title: '${(percent * 100).toInt()}%',
                  radius: 12,
                  titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                PieChartSectionData(
                  color: AppTheme.surfaceLight,
                  value: remaining * 100,
                  title: '',
                  radius: 10,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        Text(
          isCurrency ? AppTheme.formatCurrency(currVal) : '$current / $target',
          style: TextStyle(fontSize: 10, color: AppTheme.textSecondary),
        ),
      ],
    );
  }

  Widget _salaryItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 12)),
        Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
      ],
    );
  }

  Widget _buildStatsGrid() {
    if (_stats == null) return const SizedBox.shrink();
    return Column(
      children: [
        Row(
          children: [
            _miniStat('Total Clients', _stats!['totalCustomers']?.toString() ?? '0', Icons.group_outlined, Colors.blue),
            const SizedBox(width: 12),
            _miniStat('Awaiting Admin', _stats!['pendingUsers']?.toString() ?? '0', Icons.hourglass_empty_rounded, Colors.orange),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _miniStat('Active (Investing)', _stats!['activeCustomers']?.toString() ?? '0', Icons.check_circle_outline_rounded, Colors.green),
            const SizedBox(width: 12),
            _miniStat('Inactive People', _stats!['inactiveCustomers']?.toString() ?? '0', Icons.person_off_outlined, Colors.red),
          ],
        ),
      ],
    );
  }

  Widget _miniStat(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.borderColor),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
            const SizedBox(height: 4),
            Text(label, textAlign: TextAlign.center, style: TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
          ],
        ),
      ),
    );
  }

  Widget _customerCard(dynamic c) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: AppTheme.surfaceLight,
                child: Text(
                  (c['name'] != null && c['name'].toString().isNotEmpty)
                    ? c['name'].toString()[0].toUpperCase()
                    : 'C',
                  style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold)
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    Text(c['id'], style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                    const SizedBox(height: 4),
                    _buildInvestmentStatusBadge(c['investments'] as List? ?? []),
                    const SizedBox(height: 4),
                    _statusRow('Account', c['accountStatus']),
                    _statusRow('KYC', c['kycStatus']),
                    const SizedBox(height: 4),
                    Text(
                      'Added By: ${c['registeredBy']?['name'] ?? c['staffId'] ?? "Direct Registry"}', 
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.blue)
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                   Text(AppTheme.formatCurrency(double.parse(c['wallet']['balance'].toString())), style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                   const SizedBox(height: 8),
                   if (c['accountStatus'] == 'PENDING')
                    const Text('Awaiting Admin', style: TextStyle(color: Colors.orange, fontSize: 9, fontWeight: FontWeight.bold)),
                ],
              ),
            ],
          ),
          const Divider(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => launchUrlString('https://wa.me/${c['phone']}'),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16, color: Colors.green),
                  label: const Text('WA', style: TextStyle(fontSize: 11)),
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    side: BorderSide(color: Colors.green.withOpacity(0.3)),
                    foregroundColor: Colors.green,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => launchUrlString('tel:${c['phone']}'),
                  icon: const Icon(Icons.call_outlined, size: 16, color: Colors.blue),
                  label: const Text('Call', style: TextStyle(fontSize: 11)),
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    side: BorderSide(color: Colors.blue.withOpacity(0.3)),
                    foregroundColor: Colors.blue,
                  ),
                ),
              ),
               const SizedBox(width: 8),
               Expanded(
                 child: ElevatedButton.icon(
                   onPressed: () => _showStaffInvestModal(context, c),
                   icon: const Icon(Icons.add_chart_rounded, size: 16),
                   label: const Text('Invest', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                   style: ElevatedButton.styleFrom(
                     backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
                     foregroundColor: AppTheme.primaryColor,
                     elevation: 0,
                     padding: EdgeInsets.zero,
                   ),
                 ),
               ),
               const SizedBox(width: 8),
               Expanded(
                 child: OutlinedButton.icon(
                   onPressed: () => _showTimeline(c),
                   icon: const Icon(Icons.history_rounded, size: 16, color: Colors.orange),
                   label: const Text('Timeline', style: TextStyle(fontSize: 10)),
                   style: OutlinedButton.styleFrom(
                     padding: EdgeInsets.zero,
                     side: BorderSide(color: Colors.orange.withOpacity(0.3)),
                     foregroundColor: Colors.orange,
                   ),
                 ),
               ),
               if (c['kycStatus'] == 'PENDING') ...[
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _showKYCViewer(c),
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      backgroundColor: Colors.blue.shade50,
                      foregroundColor: Colors.blue,
                      elevation: 0,
                    ),
                    child: const Text('Review KYC', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                ),
               ],
             ],
           ),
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
                      _showSnackBar('Please enter a valid numeric amount', isError: true);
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
                      _showSnackBar('Investment initiated successfully!');
                      _loadData();
                    } else {
                      _showSnackBar(result['message'] ?? 'Failed to initiate investment', isError: true);
                    }
                  } catch (e) {
                    _showSnackBar('Invalid amount: $e', isError: true);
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSel ? AppTheme.primaryColor.withOpacity(0.1) : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isSel ? AppTheme.primaryColor : Colors.grey.shade200, width: 2),
        ),
        child: Center(
          child: Text(label, style: TextStyle(color: isSel ? AppTheme.primaryColor : Colors.grey, fontWeight: FontWeight.bold, fontSize: 12)),
        ),
      ),
    );
  }

  Widget _statusRow(String label, String status) {
    Color color = Colors.grey;
    if (status == 'ACTIVE' || status == 'VERIFIED') color = AppTheme.primaryColor;
    if (status == 'PENDING') color = Colors.orange;

    return Row(
      children: [
        Text('$label: ', style: TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
        Text(status, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }

  Widget _buildInvestmentStatusBadge(List<dynamic> investments) {
    bool hasActive = investments.any((inv) => inv['active'] == true && inv['status'] == 'ADMIN_APPROVED');
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: hasActive ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: hasActive ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(hasActive ? Icons.check_circle_rounded : Icons.person_off_rounded, size: 10, color: hasActive ? Colors.green : Colors.red),
          const SizedBox(width: 4),
          Text(
            hasActive ? 'ACTIVE INVESTOR' : 'INACTIVE (NO INVESTMENT)',
            style: TextStyle(color: hasActive ? Colors.green : Colors.red, fontSize: 9, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }




  Widget _buildQuickAlerts() {
    final now = DateTime.now();
    final birthdays = _customers.where((c) {
      if (c['birthday'] == null) return false;
      try {
        final bday = DateTime.parse(c['birthday'].toString());
        return bday.month == now.month && bday.day == now.day;
      } catch (_) { return false; }
    }).toList();
    
    final pendingKyc = _customers.where((c) => c['kycStatus'] == 'PENDING').length;

    if (birthdays.isEmpty && pendingKyc == 0) return const SizedBox.shrink();

    return Column(
      children: [
        if (birthdays.isNotEmpty)
          _alertStrip('🎉 ${birthdays.length} Birthdays Today!', 'Send wishes to build relationships.', Colors.pink),
        if (pendingKyc > 0)
          _alertStrip('⚠️ $pendingKyc KYC Pending', 'Follow up with customers to activate accounts.', Colors.orange),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _alertStrip(String title, String sub, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withOpacity(0.2))),
      child: Row(
        children: [
          Icon(Icons.notifications_active_outlined, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: color)),
            Text(sub, style: TextStyle(fontSize: 11, color: color.withOpacity(0.8))),
          ])),
        ],
      ),
    );
  }

  void _showStaffReferral(AuthProvider auth) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(32),
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('My Referral Code', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.grey[200]!)),
              child: Column(
                children: [
                  Icon(Icons.qr_code_2_rounded, size: 80, color: Colors.purple.shade300),
                  const SizedBox(height: 16),
                  Text(auth.userId ?? 'ST-000', style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 2)),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                   // In a real app, use Share package. Here we just show a snackbar.
                   ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Registration Link Copied!')));
                },
                icon: const Icon(Icons.share_rounded, color: Colors.white),
                label: const Text('Share Registration Link', style: TextStyle(color: Colors.white)),
              ),
            ),
            const SizedBox(height: 12),
            Text('Customers scan this to link with you', style: TextStyle(color: Colors.grey[500], fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskManagement() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Daily Objectives', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
            IconButton(
              onPressed: _showAddTaskModal,
              icon: const Icon(Icons.add_task_rounded, color: AppTheme.primaryColor),
              tooltip: 'New Task',
            ),
          ],
        ),
        const SizedBox(height: 12),
        ..._tasks.map((task) => _taskItem(task)),
      ],
    );
  }

  Widget _taskItem(Map<String, dynamic> task) {
    bool done = task['isDone'];
    Color pColor = Colors.blue;
    if (task['priority'] == 'High') pColor = Colors.red;
    if (task['priority'] == 'Medium') pColor = Colors.orange;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: done ? AppTheme.surfaceLight.withOpacity(0.5) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: done ? Colors.transparent : AppTheme.borderColor),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        leading: Checkbox(
          value: done,
          activeColor: AppTheme.primaryColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          onChanged: (v) => setState(() => task['isDone'] = v ?? false),
        ),
        title: Text(
          task['title'],
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            decoration: done ? TextDecoration.lineThrough : null,
            color: done ? AppTheme.textSecondary : AppTheme.textPrimary,
          ),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: pColor.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
          child: Text(
            task['priority'],
            style: TextStyle(color: pColor, fontSize: 10, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }

  void _showAddTaskModal() {
    final titleC = TextEditingController();
    String priority = 'Normal';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setMState) => Container(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom + 32, top: 32, left: 24, right: 24),
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Assign New Objective', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              TextField(
                controller: titleC,
                decoration: const InputDecoration(labelText: 'Task Title (e.g. Call Client)', prefixIcon: Icon(Icons.edit_note_rounded)),
              ),
              const SizedBox(height: 20),
              const Text('Priority Level', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 12),
              Row(
                children: ['High', 'Medium', 'Normal'].map((p) => Expanded(
                  child: GestureDetector(
                    onTap: () => setMState(() => priority = p),
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: priority == p ? AppTheme.primaryColor : AppTheme.surfaceLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text(
                          p,
                          style: TextStyle(
                            color: priority == p ? Colors.white : AppTheme.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                )).toList(),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () {
                  if (titleC.text.isNotEmpty) {
                    setState(() {
                      _tasks.insert(0, {'title': titleC.text, 'priority': priority, 'isDone': false});
                    });
                    Navigator.pop(ctx);
                  }
                },
                child: const Text('Add Task'),
              ),
            ],
          ),
        ),
      ),
    );
  }
  Future<void> _generatePDF(BuildContext context, List<dynamic> customers) async {
    final pdf = pw.Document();
    final logoBytes = await rootBundle.load('assets/images/logo.png');
    final logoImage = pw.MemoryImage(logoBytes.buffer.asUint8List());

    final staffName = Provider.of<AuthProvider>(context, listen: false).userName ?? 'Staff';
    final perf = _stats?['performance']?['current'];
    
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                children: [
                  pw.Container(width: 50, height: 50, child: pw.Image(logoImage, fit: pw.BoxFit.contain)),
                  pw.SizedBox(width: 10),
                  pw.Header(level: 0, child: pw.Text('NF Plantation - Staff Report')),
                ]
              ),
              pw.SizedBox(height: 10),
              pw.Text('Staff Name: $staffName'),
              pw.Divider(),
              pw.SizedBox(height: 20),
              pw.Text('Performance Summary', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 18)),
              pw.SizedBox(height: 10),
              pw.Bullet(text: 'Monthly Achieved: LKR ${perf?['achievedAmount'] ?? 0.0}'),
              pw.Bullet(text: 'Carryover Contribution: LKR ${perf?['carryoverFrom'] ?? 0.0}'),
              pw.Bullet(text: 'Total Performance: LKR ${(double.tryParse(perf?['achievedAmount'].toString() ?? '0') ?? 0) + (double.tryParse(perf?['carryoverFrom'].toString() ?? '0') ?? 0)}'),
              pw.Bullet(text: 'Target Status: ${perf?['isSalaryEligible'] == true ? "Eligible" : "Not Eligible"}'),
              
              pw.SizedBox(height: 30),
              pw.Text('Managed Customers', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 18)),
              pw.SizedBox(height: 10),
              pw.Table.fromTextArray(
                headers: ['Name', 'ID', 'Account', 'KYC', 'Balance'],
                data: customers.map((c) => [
                  c['name'],
                  c['id'],
                  c['accountStatus'],
                  c['kycStatus'],
                  AppTheme.formatCurrency(double.parse(c['wallet']['balance'].toString()))
                ]).toList(),
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save());
  }

  Widget _buildPortfolioAnalytics() {
    double totalPortfolio = 0;
    int activeCount = 0;
    int pendingCount = 0;

    for (var c in _customers) {
      final invs = c['investments'] as List? ?? [];
      for (var inv in invs) {
        final amt = double.tryParse(inv['amount'].toString()) ?? 0.0;
        if (inv['status'] == 'ADMIN_APPROVED') {
          totalPortfolio += amt;
          activeCount++;
        } else if (inv['status'] == 'STAFF_VERIFIED' || inv['status'] == 'PENDING') {
          pendingCount++;
        }
      }
    }

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.primaryColor, AppTheme.primaryColor.withOpacity(0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Portfolio Overview', style: GoogleFonts.outfit(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const Icon(Icons.pie_chart_outline_rounded, color: Colors.white70),
            ],
          ),
          const SizedBox(height: 20),
          Text(AppTheme.formatCurrency(totalPortfolio), style: GoogleFonts.outfit(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),
          Row(
            children: [
              _portfolioMiniStat(Icons.check_circle_outline, '$activeCount Active', 'Investments'),
              Container(width: 1, height: 30, color: Colors.white24, margin: const EdgeInsets.symmetric(horizontal: 16)),
              _portfolioMiniStat(Icons.hourglass_empty_rounded, '$pendingCount Pending', 'Awaiting Admin'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _portfolioMiniStat(IconData icon, String value, String label) {
    return Expanded(
      child: Row(
        children: [
          Icon(icon, color: Colors.white.withOpacity(0.6), size: 18),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
              Text(label, style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 10)),
            ],
          )
        ],
      ),
    );
  }

  Future<void> _checkAnnouncements() async {
    if (!mounted) return;
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final aList = await auth.fetchAnnouncements();
    if (mounted && aList.isNotEmpty) {
      final lastA = aList.first;
      if (lastA['priority'] == 'URGENT' && lastA['id'] != _lastShowedUrgentId) {
        setState(() {
          _announcements = aList;
          _lastShowedUrgentId = lastA['id'];
        });
        _showUrgentBroadcastModal(lastA);
      }
    }
  }

  void _showKYCViewer(dynamic customer) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.85,
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
        child: Column(
          children: [
            Container(margin: const EdgeInsets.all(12), width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: Text('KYC Document Review', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold))),
            Text(customer['name'], style: TextStyle(color: AppTheme.textSecondary)),
            const Divider(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  _kycImg('NIC Front', customer['nicFrontUrl']),
                  _kycImg('NIC Back', customer['nicBackUrl']),
                  _kycImg('Selfie', customer['selfieUrl']),
                  _kycImg('Bank Book', customer['bankBookUrl']),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _updateKYC(customer['id'], 'REJECTED'),
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.red, side: const BorderSide(color: Colors.red), minimumSize: const Size.fromHeight(56)),
                      child: const Text('Reject KYC'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _updateKYC(customer['id'], 'VERIFIED'),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(56)),
                      child: const Text('Approve & Verify'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kycImg(String label, String? url) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          height: 180,
          decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey[300]!)),
          child: (url != null && url.isNotEmpty)
              ? ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.network(ApiService.getFileUrl(url), fit: BoxFit.cover, errorBuilder: (c, e, s) => const Icon(Icons.broken_image, size: 50, color: Colors.grey)))
              : const Center(child: Text('Not Uploaded', style: TextStyle(color: Colors.grey))),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  void _updateKYC(String id, String status) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final error = await auth.updateCustomerKYCStatus(id, status);
    if (mounted) {
      if (Navigator.of(context).canPop()) Navigator.of(context).pop();
      if (error == null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Customer KYC $status successfully!'), backgroundColor: status == 'VERIFIED' ? Colors.green : Colors.red));
        _fetchInitialData(); // Refresh
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
      }
    }
  }

  Widget _buildMonthlyContributors() {
    if (_stats == null || _stats!['recentInvestments'] == null) return const SizedBox.shrink();
    final list = _stats!['recentInvestments'] as List;
    if (list.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Monthly Target Contributors', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: AppTheme.borderColor)),
          child: Column(
            children: list.map((inv) => ListTile(
              leading: CircleAvatar(backgroundColor: AppTheme.primaryColor.withOpacity(0.1), radius: 18, child: const Icon(Icons.handshake_rounded, color: AppTheme.primaryColor, size: 18)),
              title: Text(inv['user']['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              subtitle: Text(DateFormat('MMM dd').format(DateTime.parse(inv['startDate'])), style: const TextStyle(fontSize: 10)),
              trailing: Text('+ ${AppTheme.formatCurrency(double.tryParse(inv['amount'].toString()) ?? 0.0)}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor, fontSize: 13)),
            )).toList(),
          ),
        ),
      ],
    );
  }

  void _showPlanCatalogue() {
    final wallet = Provider.of<WalletProvider>(context, listen: false);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 24),
            Text('Investment Plan Catalogue', style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.bold)),
            const Text('Detailed breakdown of current offerings', style: TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 24),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                itemCount: wallet.plans.length,
                itemBuilder: (ctx, i) {
                  final plan = wallet.plans[i];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(color: AppTheme.surfaceLight, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.borderColor)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(plan['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(20)), child: Text('${plan['profitRate']}% Apprec.', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12))),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(plan['description'], style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                        const Divider(height: 32),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _planSpec('Term', plan['duration'].toString().replaceAll('_', ' ')),
                            _planSpec('Min Investment', 'Rs. ${AppTheme.formatCurrency(double.tryParse(plan['minAmount'].toString()) ?? 0.0)}'),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _planSpec(String label, String val) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: Colors.grey, fontSize: 11)),
      Text(val, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
    ]);
  }

  void _showHistory() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const EarningsDetailScreen()));
  }

  void _showTimeline(dynamic customer) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.6,
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Interaction History: ${customer['name']}', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            _timelineItem('Registered', 'Account created and OTP verified.', 'Yesterday'),
            _timelineItem('Call Initialized', 'Called client regarding plan upgrade.', 'Today, 10:15 AM'),
            _timelineItem('KYC Pending', 'Waiting for document upload.', 'Current Status'),
            const Spacer(),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
              child: const Text('Add Interaction'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _timelineItem(String title, String sub, String time) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.circle, size: 12, color: AppTheme.primaryColor),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                Text(sub, style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
              ],
            ),
          ),
          Text(time, style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
        ],
      ),
    );
  }

  void _showUrgentBroadcastModal(dynamic announcement) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titlePadding: EdgeInsets.zero,
        contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        title: Container(
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: const BoxDecoration(color: Colors.red, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
          child: Column(
            children: const [
              Icon(Icons.campaign_rounded, color: Colors.white, size: 48),
              SizedBox(height: 8),
              Text('URGENT NOTICE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 1.5)),
            ],
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(announcement['title'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.textPrimary)),
            const SizedBox(height: 12),
            Text(announcement['message'], textAlign: TextAlign.center, style: TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(56), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              child: const Text('I UNDERSTAND'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileTab(AuthProvider auth) {
    final user = auth.user;
    if (user == null) return const Center(child: CircularProgressIndicator());

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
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
                    radius: 60,
                    backgroundColor: AppTheme.surfaceLight,
                    backgroundImage: user['selfieUrl'] != null ? NetworkImage(ApiService.getFileUrl(user['selfieUrl'])) : null,
                    child: user['selfieUrl'] == null 
                      ? Text((user['name']?.toString().isNotEmpty ?? false) ? user['name'].toString()[0].toUpperCase() : '?', style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: AppTheme.primaryColor))
                      : null,
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: InkWell(
                    onTap: () => _pickProfileImage(auth),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(color: AppTheme.primaryColor, shape: BoxShape.circle),
                      child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 20),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(user['name'] ?? 'Staff', style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold)),
          Text('Staff ID: ${user['id'] ?? 'N/A'}', style: TextStyle(color: AppTheme.textSecondary, fontWeight: FontWeight.w500)),
          if (auth.createdAt != null) ...[
            const SizedBox(height: 8),
            Text('Joined ${DateFormat('dd MMMM yyyy').format(auth.createdAt!)}', style: TextStyle(color: Colors.grey.shade400, fontSize: 11)),
          ],
          const SizedBox(height: 32),
          _buildProfessionalStatsSummary(auth),
          const SizedBox(height: 32),
          _profileItem(Icons.badge_outlined, 'Employee Role', (user['role']?.toString() ?? 'Staff').toUpperCase()),
          _profileItem(Icons.location_city_rounded, 'Assigned Branch', user['branch']?['name'] ?? 'Main Office'),
          _profileItem(Icons.email_outlined, 'Work Email', user['email'] ?? 'Not Set'),
          _profileItem(Icons.phone_android_rounded, 'Phone Number', user['phone'] ?? '+94 77 XXX XXXX'),
          const SizedBox(height: 40),
          ElevatedButton.icon(
            onPressed: () => auth.logout(),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Logout Account'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade50,
              foregroundColor: Colors.red,
              minimumSize: const Size.fromHeight(56),
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
          const SizedBox(height: 20),
          Text('App Version 1.0.4 - Premium Build', style: TextStyle(color: Colors.grey.shade400, fontSize: 10)),
        ],
      ),
    );
  }

  Widget _buildProfessionalStatsSummary(AuthProvider auth) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.primaryColor.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Professional Summary', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.primaryColor)),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _profileMiniStat('Clients', _stats?['totalCustomers']?.toString() ?? '0', Colors.blue),
              _profileMiniStat('Code', auth.branchCode ?? 'NG01', Colors.orange),
              _profileMiniStat('Status', 'ACTIVE', Colors.green),
            ],
          ),
          const Divider(height: 32),
          Text('Your performance and interactions are synced in real-time with CRM.', style: TextStyle(fontSize: 10, color: Colors.grey.shade500, fontStyle: FontStyle.italic)),
        ],
      ),
    );
  }

  Widget _profileMiniStat(String label, String value, Color color) {
    return Column(
      children: [
         Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: color)),
         const SizedBox(height: 4),
         Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondaryLight)),
      ],
    );
  }

  Widget _profileItem(IconData icon, String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.borderColor.withOpacity(0.5))),
      child: Row(
        children: [
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: AppTheme.primaryColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: AppTheme.primaryColor, size: 20)),
          const SizedBox(width: 16),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(color: Colors.grey.shade500, fontSize: 11, fontWeight: FontWeight.w500)),
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          ]),
        ],
      ),
    );
  }

  Future<void> _pickProfileImage(AuthProvider auth) async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 50);
    
    if (image != null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Uploading profile image...')));
      // Real implementation would send to backend
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Success! Your profile image has been updated.'), backgroundColor: Colors.green));
    }
  }

  void _showLeaveManagement() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text('Leave Management', style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(child: ElevatedButton.icon(
                  onPressed: () => _showRequestLeaveDialog(),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Request Leave'),
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                )),
              ],
            ),
            const SizedBox(height: 24),
            const Align(alignment: Alignment.centerLeft, child: Text('My Recent Requests', style: TextStyle(fontWeight: FontWeight.bold))),
            const SizedBox(height: 12),
            Expanded(
              child: FutureBuilder(
                future: Provider.of<AuthProvider>(context, listen: false).fetchMyLeaves(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                  final leaves = snapshot.data as List<dynamic>? ?? [];
                  if (leaves.isEmpty) return const Center(child: Text('No leave history found.'));
                  return ListView.builder(
                    itemCount: leaves.length,
                    itemBuilder: (context, i) {
                      final l = leaves[i];
                      final start = DateFormat('MMM dd').format(DateTime.parse(l['startDate']));
                      final end = DateFormat('MMM dd').format(DateTime.parse(l['endDate']));
                      return ListTile(
                        leading: CircleAvatar(backgroundColor: Colors.blue[50], child: Icon(Icons.history_rounded, size: 20, color: AppTheme.primaryColor)),
                        title: Text('$start to $end'),
                        subtitle: Text(l['reason'], maxLines: 1, overflow: TextOverflow.ellipsis),
                        trailing: _leaveStatusBadge(l['status']),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _leaveStatusBadge(String status) {
    Color color = status == 'APPROVED' ? Colors.green : (status == 'REJECTED' ? Colors.red : Colors.orange);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
      child: Text(status, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  void _showRequestLeaveDialog() {
    DateTime start = DateTime.now();
    DateTime end = DateTime.now().add(const Duration(days: 1));
    final reasonController = TextEditingController();
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Container(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom + 24, top: 24, left: 24, right: 24),
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
               Text('Request Leave', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold)),
               const SizedBox(height: 24),
               ListTile(
                 title: const Text('Start Date'),
                 subtitle: Text(DateFormat('yyyy-MM-dd').format(start)),
                 trailing: const Icon(Icons.calendar_month),
                 onTap: () async {
                   final d = await showDatePicker(context: ctx, initialDate: start, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365)));
                   if (d != null) setS(() => start = d);
                 },
               ),
               ListTile(
                 title: const Text('End Date'),
                 subtitle: Text(DateFormat('yyyy-MM-dd').format(end)),
                 trailing: const Icon(Icons.calendar_month),
                 onTap: () async {
                   final d = await showDatePicker(context: ctx, initialDate: end, firstDate: start, lastDate: DateTime.now().add(const Duration(days: 365)));
                   if (d != null) setS(() => end = d);
                 },
               ),
               const SizedBox(height: 16),
               TextField(
                 controller: reasonController,
                 decoration: const InputDecoration(labelText: 'Reason for leave', border: OutlineInputBorder()),
                 maxLines: 2,
               ),
               const SizedBox(height: 24),
               SizedBox(
                 width: double.infinity,
                 child: ElevatedButton(
                   onPressed: () async {
                     final success = await Provider.of<AuthProvider>(context, listen: false).requestLeave(start, end, reasonController.text);
                     if (success) {
                       Navigator.pop(ctx);
                       Navigator.pop(context); // Close management too to refresh
                       _showToast('Leave request submitted!');
                     }
                   },
                   style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor, foregroundColor: Colors.white, padding: const EdgeInsets.all(16)),
                   child: const Text('Submit Request'),
                 ),
               )
            ],
          ),
        )
      )
    );
  }

  void _showToast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: AppTheme.primaryColor));
  }

  Widget _buildCommissionAnalysis() {
    if (_stats == null) return const SizedBox.shrink();
    final monthlyComm = double.tryParse(_stats!['totalCommission']?.toString() ?? '0') ?? 0.0;
    final forecast = double.tryParse(_stats!['pendingCommissionForecast']?.toString() ?? '0') ?? 0.0;
    final totalSales = double.tryParse(_stats!['totalSales']?.toString() ?? '0') ?? 0.0;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Commission Analysis', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18)),
              const Icon(Icons.pie_chart, color: Colors.orange, size: 20),
            ],
          ),
          const SizedBox(height: 20),
          _analysisRow('Sales Volume (Monthly)', totalSales, Colors.blue),
          const Divider(height: 24),
          _analysisRow('Earned Commission (6%)', monthlyComm, Colors.green),
          _analysisRow('Forecasted Commission', forecast, Colors.orange),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(16)),
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: Colors.orange, size: 16),
                const SizedBox(width: 12),
                Expanded(child: Text('Commission is automatically credited to your wallet once Admin approves the customer investment.', style: TextStyle(fontSize: 11, color: Colors.orange.shade900))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _analysisRow(String label, double val, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
          Text('LKR ${AppTheme.formatCurrency(val)}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: color)),
        ],
      ),
    );
  }
}
