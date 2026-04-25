import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/wallet_provider.dart';
import '../utils/theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'profile/profile_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> with SingleTickerProviderStateMixin {
  bool _isLoading = false;
  Map<String, dynamic>? _stats;
  List<dynamic> _allCustomers = [];
  String _searchQuery = '';
  List<dynamic> _pendingUsers = [];
  List<dynamic> _pendingKYC = [];
  List<dynamic> _investments = [];
  List<dynamic> _transactions = [];
  List<dynamic> _staff = [];
  List<dynamic> _announcements = [];
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final wallet = Provider.of<WalletProvider>(context, listen: false);
    
    try {
      final results = await Future.wait([
        auth.adminFetchStats(),
        auth.fetchAllCustomers(),
        wallet.adminGetAllInvestments(),
        auth.adminFetchTransactions(),
        auth.adminFetchStaffPerformance(),
        auth.fetchAnnouncements(),
      ]);

      if (mounted) {
        setState(() {
          _stats = results[0] as Map<String, dynamic>?;
          _allCustomers = results[1] as List<dynamic>;
          _pendingUsers = _allCustomers.where((u) => u['accountStatus'] == 'PENDING').toList();
          _pendingKYC = _allCustomers.where((u) => u['kycStatus'] == 'PENDING').toList();
          _investments = results[2] as List<dynamic>;
          _transactions = results[3] as List<dynamic>;
          _staff = results[4] as List<dynamic>;
          _announcements = results[5] as List<dynamic>;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Admin Dashboard Error: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final wallet = Provider.of<WalletProvider>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        title: Text('Admin Console', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded, color: AppTheme.primaryColor), onPressed: _loadAllData),
          IconButton(icon: const Icon(Icons.picture_as_pdf_outlined, color: Colors.blue), onPressed: _generateAndDownloadReport),
          GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
            child: CircleAvatar(
              radius: 14,
              backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
              child: Text((auth.userName ?? 'A')[0].toUpperCase(), style: const TextStyle(fontSize: 12, color: AppTheme.primaryColor, fontWeight: FontWeight.bold)),
            ),
          ),
          IconButton(icon: const Icon(Icons.logout_rounded, color: AppTheme.errorColor), onPressed: () => auth.logout()),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton.small(
            onPressed: () => _showAnnouncementDialog(context, auth),
            heroTag: 'announce',
            backgroundColor: Colors.orange,
            child: const Icon(Icons.campaign_outlined, color: Colors.white),
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            onPressed: () => _showCreatePlanDialog(context, wallet),
            heroTag: 'plan',
            label: const Text('New Plan'),
            icon: const Icon(Icons.add_rounded),
            backgroundColor: AppTheme.primaryColor,
            foregroundColor: Colors.white,
          ),
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) => [
              SliverToBoxAdapter(child: _buildDashboardHead()),
              SliverPersistentHeader(
                pinned: true,
                delegate: _SliverAppBarDelegate(
                  TabBar(
                    controller: _tabController,
                    isScrollable: true,
                    labelColor: AppTheme.primaryColor,
                    unselectedLabelColor: AppTheme.textSecondary,
                    indicatorColor: AppTheme.primaryColor,
                    indicatorWeight: 3,
                    tabs: const [
                      Tab(text: 'Users'),
                      Tab(text: 'KYC'),
                      Tab(text: 'Investments'),
                      Tab(text: 'Cash Queue'),
                      Tab(text: 'Announcements'),
                      Tab(text: 'Staff'),
                    ],
                  ),
                ),
              ),
            ],
            body: TabBarView(
              controller: _tabController,
              children: [
                _buildUserQueue(),
                _buildKYCQueue(),
                _buildInvestmentQueue(),
                _buildCashQueue(auth),
                _buildAnnouncementsList(),
                _buildStaffList(),
              ],
            ),
          ),
    );
  }

  Widget _buildDashboardHead() {
    if (_stats == null) return const SizedBox.shrink();
    
    double currentMonth = double.tryParse(_stats!['currentMonthInvested'].toString()) ?? 0;
    double lastMonth = double.tryParse(_stats!['lastMonthInvested'].toString()) ?? 0;
    
    return Container(
      padding: const EdgeInsets.all(24),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
        Row(
          children: [
            Expanded(
              child: _statCard('Total Users', '${_stats!['totalUsers']}', Icons.people_alt_rounded, Colors.blue),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _statCard('Active (Investing)', '${_stats!['activeCustomers'] ?? 0}', Icons.check_circle_rounded, Colors.green),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _statCard('Inactive Users', '${_stats!['inactiveCustomers'] ?? 0}', Icons.person_off_rounded, Colors.red),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _statCard('Pending Inv.', '${_stats!['pendingInvestments']}', Icons.history_rounded, Colors.orange),
            ),
          ],
        ),
          const SizedBox(height: 24),
          Text('Investment Analytics', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 130,
                width: 130,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 4,
                    centerSpaceRadius: 30,
                    sections: [
                      PieChartSectionData(
                        value: lastMonth == 0 && currentMonth == 0 ? 1 : (lastMonth == 0 ? 0.1 : lastMonth),
                        color: Colors.grey[200]!,
                        radius: 20,
                        showTitle: false,
                      ),
                      PieChartSectionData(
                        value: currentMonth,
                        color: AppTheme.primaryColor,
                        radius: 25,
                        showTitle: false,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _legendItem('This Month', AppTheme.formatCurrency(currentMonth), AppTheme.primaryColor),
                    const SizedBox(height: 12),
                    _legendItem('Last Month', AppTheme.formatCurrency(lastMonth), Colors.grey[300]!),
                    const Divider(height: 24),
                    Text(
                      currentMonth >= lastMonth ? '📈 Growing' : '📉 Decreasing',
                      style: TextStyle(
                        color: currentMonth >= lastMonth ? Colors.green : Colors.red,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _generateAndDownloadReport() async {
    final pdf = pw.Document();
    final logoBytes = await rootBundle.load('assets/images/logo.png');
    final logoImage = pw.MemoryImage(logoBytes.buffer.asUint8List());

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) => [
          pw.Row(
            children: [
              pw.Container(width: 50, height: 50, child: pw.Image(logoImage, fit: pw.BoxFit.contain)),
              pw.SizedBox(width: 10),
              pw.Header(level: 0, child: pw.Text("NF Plantation - Admin Summary Report", style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold))),
            ]
          ),
          pw.SizedBox(height: 20),
          pw.Text("Generated on: ${DateTime.now().toString()}"),
          pw.SizedBox(height: 20),
          
          pw.Text("Financial Summary", style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
          pw.Divider(),
          pw.Text("Total Users: ${_stats?['totalUsers']}"),
          pw.Text("Total Invested: ${AppTheme.formatCurrency(double.parse(_stats?['totalInvested'].toString() ?? '0'))}"),
          pw.Text("Active Today: ${_stats?['activeToday']}"),
          pw.SizedBox(height: 30),

          pw.Text("Recent Transactions", style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
          pw.Table.fromTextArray(
            context: context,
            data: <List<String>>[
              <String>['User', 'Type', 'Amount', 'Date', 'Status'],
              ..._transactions.take(15).map((t) => [
                t['user']['name'].toString(),
                t['type'].toString(),
                AppTheme.formatCurrency(double.parse(t['amount'].toString())),
                t['createdAt'].toString().substring(0, 10),
                t['status'].toString()
              ])
            ],
          ),
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save());
  }

  void _showAnnouncementDialog(BuildContext context, AuthProvider auth) {
    final titleCtrl = TextEditingController();
    final msgCtrl = TextEditingController();
    String priority = 'NORMAL';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Create Announcement'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Title')),
              TextField(controller: msgCtrl, decoration: const InputDecoration(labelText: 'Message'), maxLines: 3),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: priority,
                items: const [
                  DropdownMenuItem(value: 'NORMAL', child: Text('Normal')),
                  DropdownMenuItem(value: 'URGENT', child: Text('Urgent')),
                ],
                onChanged: (v) => setState(() => priority = v!),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final ok = await auth.adminCreateAnnouncement(titleCtrl.text, msgCtrl.text, priority);
                if (mounted) {
                  Navigator.pop(context);
                  _loadAllData();
                }
              },
              child: const Text('Post'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnnouncementsList() {
    if (_announcements.isEmpty) return _empty('No announcements');
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: _announcements.length,
      itemBuilder: (context, i) {
        final a = _announcements[i];
        final isUrgent = a['priority'] == 'URGENT';
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isUrgent ? Colors.red.withOpacity(0.3) : AppTheme.borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(isUrgent ? Icons.warning_rounded : Icons.info_outline_rounded, color: isUrgent ? Colors.red : Colors.blue, size: 20),
                  const SizedBox(width: 8),
                  Text(a['title'], style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 8),
              Text(a['message'], style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
              const SizedBox(height: 12),
              Text(a['createdAt'].toString().substring(0, 10), style: TextStyle(color: AppTheme.textSecondary.withOpacity(0.5), fontSize: 11)),
            ],
          ),
        );
      },
    );
  }

  Widget _legendItem(String label, String value, Color color) {
    return Row(
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
              Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
              Text(value, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUserQueue() {
    if (_allCustomers.isEmpty) return _empty('No customers found');
    
    final filtered = _allCustomers.where((u) {
      final q = _searchQuery.toLowerCase();
      return u['name'].toString().toLowerCase().contains(q) ||
             u['id'].toString().toLowerCase().contains(q) ||
             (u['phone'] ?? '').toString().contains(q) ||
             (u['nicNumber'] ?? '').toString().toLowerCase().contains(q);
    }).toList();

    final direct = filtered.where((u) => u['staffId'] == null).toList();
    final managed = filtered.where((u) => u['staffId'] != null).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _searchBar(),
          const SizedBox(height: 24),
          _buildMaturitySummary(),
          const SizedBox(height: 32),
          _sectionHeader('Direct Registrations (Admin Only)', Colors.blue),
          if (direct.isEmpty) _emptySmall('No direct registrations match')
          else ...direct.map((u) => _customerManagementCard(u, isDirect: true)),
          
          const SizedBox(height: 32),
          
          _sectionHeader('Staff Onboarded Customers', Colors.orange),
          if (managed.isEmpty) _emptySmall('No staff onboarded customers match')
          else ...managed.map((u) => _customerManagementCard(u, isDirect: false)),
        ],
      ),
    );
  }

  Widget _searchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: TextField(
        onChanged: (v) => setState(() => _searchQuery = v),
        decoration: InputDecoration(
          hintText: 'Search by Name, ID, NIC or Phone...',
          hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
          prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.primaryColor),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        ),
      ),
    );
  }

  Widget _buildMaturitySummary() {
    final now = DateTime.now();
    final next30Days = now.add(const Duration(days: 30));
    
    final maturing = _investments.where((inv) {
      if (inv['status'] != 'ADMIN_APPROVED') return false;
      final endDate = DateTime.tryParse(inv['endDate'] ?? '');
      return endDate != null && endDate.isAfter(now) && endDate.isBefore(next30Days);
    }).toList();

    if (maturing.isEmpty) return const SizedBox.shrink();

    double totalPayout = maturing.fold(0, (sum, inv) => sum + (double.tryParse(inv['amount'].toString()) ?? 0));

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.red.shade100),
      ),
      child: Row(
        children: [
          const Icon(Icons.history_toggle_off_rounded, color: Colors.red, size: 28),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${maturing.length} Investments Maturing Soon', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red, fontSize: 15)),
                Text('Estimated payout liability: ${AppTheme.formatCurrency(totalPayout)}', style: TextStyle(color: Colors.red.shade700, fontSize: 12)),
              ],
            ),
          ),
          TextButton(
             onPressed: () { _tabController.animateTo(2); }, // Go to Investments tab
             child: const Text('View List', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
          )
        ],
      ),
    );
  }

  Widget _sectionHeader(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(width: 4, height: 20, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 8),
          Text(title, style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _emptySmall(String msg) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Center(child: Text(msg, style: TextStyle(color: AppTheme.textSecondary.withOpacity(0.5)))),
    );
  }

  Widget _customerManagementCard(Map<String, dynamic> u, {required bool isDirect}) {
    final status = u['accountStatus'];
    final kyc = u['kycStatus'];
    final staffName = u['registeredBy']?['name'] ?? 'Unknown';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: isDirect ? Colors.blue.shade50 : Colors.orange.shade50,
                child: Icon(isDirect ? Icons.person_rounded : Icons.person_add_rounded, color: isDirect ? Colors.blue : Colors.orange),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(u['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text('ID: ${u['id']} • Phone: ${u['phone']}', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                   _statusBadge(status),
                   const SizedBox(height: 4),
                   Text('KYC: $kyc', style: TextStyle(fontSize: 10, color: kyc == 'VERIFIED' ? Colors.green : Colors.orange)),
                ],
              )
            ],
          ),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isDirect ? Colors.blue.withOpacity(0.08) : Colors.orange.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(isDirect ? Icons.admin_panel_settings_outlined : Icons.person_search_rounded, size: 14, color: isDirect ? Colors.blue : Colors.orange),
                    const SizedBox(width: 6),
                    Text(
                      isDirect ? 'Direct (ADMIN)' : 'Onboarded by: $staffName',
                      style: TextStyle(
                        color: isDirect ? Colors.blue : Colors.orange,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  if (status == 'PENDING' && isDirect)
                    TextButton(
                      onPressed: () => _handleUserAction(u['id'], 'ACTIVE'),
                      child: const Text('Approve Access'),
                    ),
                  if (status == 'PENDING' && !isDirect)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Text('Staff Action Req.', style: TextStyle(color: Colors.grey[400], fontSize: 10, fontStyle: FontStyle.italic)),
                    ),
                  IconButton(
                    icon: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                    onPressed: () => _showCustomerDetailsModal(u),
                  ),
                ],
              )
            ],
          )
        ],
      ),
    );
  }

  Widget _statusBadge(String status) {
    Color color = Colors.orange;
    if (status == 'ACTIVE') color = Colors.green;
    if (status == 'INACTIVE' || status == 'REJECTED') color = Colors.red;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
      child: Text(status, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildKYCQueue() {
    if (_pendingKYC.isEmpty) return _empty('No KYC pending');
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: _pendingKYC.length,
      itemBuilder: (context, i) => _approvalCard(
        title: _pendingKYC[i]['name'],
        subtitle: 'NIC: ${_pendingKYC[i]['nicNumber'] ?? 'N/A'}',
        onApprove: () => _handleKYCAction(_pendingKYC[i]['id'], 'VERIFIED'),
        onReject: () => _handleKYCAction(_pendingKYC[i]['id'], 'REJECTED'),
      ),
    );
  }

  Widget _buildInvestmentQueue() {
    final pending = _investments.where((inv) => inv['status'] == 'PENDING' || inv['status'] == 'STAFF_VERIFIED').toList();
    if (pending.isEmpty) return _empty('No pending investments');
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: pending.length,
      itemBuilder: (context, i) {
        final inv = pending[i];
        return _approvalCard(
          title: '${inv['user']['name']} - ${inv['plan']['name']}',
          subtitle: 'Amount: ${AppTheme.formatCurrency(double.parse(inv['amount']))}\nStatus: ${inv['status']}',
          onApprove: () => _handleInvestmentAction(inv['id'], 'ADMIN_APPROVED'),
          onReject: () => _handleInvestmentAction(inv['id'], 'REJECTED'),
        );
      },
    );
  }

  Widget _buildCashQueue(AuthProvider auth) {
    final pending = _transactions.where((t) => t['status'] == 'PENDING').toList();
    if (pending.isEmpty) return _empty('No cash requests');
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: pending.length,
      itemBuilder: (context, i) {
        final t = pending[i];
        final isAdd = t['type'] == 'ADD_CASH';
        return _approvalCard(
          title: '${t['user']['name']} (${isAdd ? "Add Cash" : "Withdraw"})',
          subtitle: 'Amt: ${AppTheme.formatCurrency(double.parse(t['amount']))} • Method: ${t['paymentMethod']}',
          onApprove: () async {
            final ok = await auth.adminUpdateTransactionStatus(t['id'], 'APPROVED');
            if (ok) _loadAllData();
          },
          onReject: () async {
            final ok = await auth.adminUpdateTransactionStatus(t['id'], 'REJECTED');
            if (ok) _loadAllData();
          },
        );
      },
    );
  }

  Widget _buildStaffList() {
    if (_staff.isEmpty) return _empty('No staff members');
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: _staff.length,
      itemBuilder: (context, i) {
        final st = _staff[i];
        return InkWell(
          onTap: () => _showStaffOnboardingDetails(st),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
                  child: const Icon(Icons.person, color: AppTheme.primaryColor),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(st['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text('ID: ${st['id']} • ${st['email']}', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                      const SizedBox(height: 4),
                      Text(
                        'Mapped Customers: ${st['customerCount']} • Commission: ${AppTheme.formatCurrency(st['totalCommission'])}',
                        style: const TextStyle(color: AppTheme.primaryColor, fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Colors.grey),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showStaffOnboardingDetails(Map<String, dynamic> staff) {
    // Find all customers managed by this staffId
    final staffCustomers = _allCustomers.where((u) => u['staffId'] == staff['id']).toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.8,
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300])),
            const SizedBox(height: 24),
            Row(
              children: [
                CircleAvatar(backgroundColor: AppTheme.primaryColor, foregroundColor: Colors.white, child: Text(staff['name'].isNotEmpty ? staff['name'][0].toUpperCase() : '?')),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(staff['name'], style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold)),
                      Text('Managed Onboarding History', style: TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
                    ],
                  ),
                )
              ],
            ),
            const Divider(height: 40),
            Expanded(
              child: staffCustomers.isEmpty
                  ? _emptySmall('No onboarded customers yet')
                  : ListView.builder(
                      itemCount: staffCustomers.length,
                      itemBuilder: (context, i) {
                        final u = staffCustomers[i];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(backgroundColor: Color(0xFFF1F5F9), child: Icon(Icons.person, size: 18, color: Colors.blue)),
                          title: Text(u['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          subtitle: Text('ID: ${u['id']} • Joined: ${u['createdAt'].toString().substring(0, 10)}', style: const TextStyle(fontSize: 11)),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: u['accountStatus'] == 'ACTIVE' ? Colors.green.withOpacity(0.1) : Colors.orange.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                            child: Text(u['accountStatus'], style: TextStyle(color: u['accountStatus'] == 'ACTIVE' ? Colors.green : Colors.orange, fontSize: 9, fontWeight: FontWeight.bold)),
                          ),
                          onTap: () {
                            Navigator.pop(context);
                            _showCustomerDetailsModal(u);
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

  Widget _approvalCard({required String title, required String subtitle, required VoidCallback onApprove, required VoidCallback onReject}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(backgroundColor: Color(0xFFF1F5F9), child: Icon(Icons.account_balance_wallet_outlined, color: Colors.blue, size: 20)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onReject,
                  style: OutlinedButton.styleFrom(foregroundColor: AppTheme.errorColor, side: const BorderSide(color: Color(0xFFFEE2E2)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: const Text('Reject'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: onApprove,
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor, foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: const Text('Approve'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _handleUserAction(String id, String status) async {
    final success = await Provider.of<AuthProvider>(context, listen: false).approveUser(id, status);
    if (success) _loadAllData();
  }

  Future<void> _handleKYCAction(String id, String status) async {
    final success = await Provider.of<AuthProvider>(context, listen: false).verifyKYC(id, status);
    if (success) _loadAllData();
  }

  Future<void> _handleInvestmentAction(String id, String status) async {
    final success = await Provider.of<WalletProvider>(context, listen: false).adminUpdateInvestmentStatus(id, status);
    if (success) _loadAllData();
  }

  Widget _empty(String msg) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle_outline_rounded, size: 48, color: Colors.green.withOpacity(0.3)),
          const SizedBox(height: 16),
          Text(msg, style: TextStyle(color: AppTheme.textSecondary, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  void _showCreatePlanDialog(BuildContext context, WalletProvider wallet) {
    final nameController = TextEditingController();
    final descController = TextEditingController();
    final returnController = TextEditingController();
    final minInvController = TextEditingController();
    final durationController = TextEditingController(text: '1 Year');
    String selectedRisk = 'LOW';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.8,
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 24),
            Text('Create New Investment Plan', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            Expanded(
              child: ListView(
                children: [
                  _inputField('Plan Name', nameController, Icons.label_important_outline),
                  _inputField('Description', descController, Icons.description_outlined),
                  _inputField('Monthly Return %', returnController, Icons.percent_rounded, isNum: true),
                  _inputField('Min Investment', minInvController, Icons.monetization_on_outlined, isNum: true),
                  const SizedBox(height: 16),
                  _inputField('Duration (e.g., 1 Year, 6 Months)', durationController, Icons.timer_outlined),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: selectedRisk,
                    decoration: InputDecoration(labelText: 'Risk Level', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                    items: const [
                      DropdownMenuItem(value: 'LOW', child: Text('Low')),
                      DropdownMenuItem(value: 'MEDIUM', child: Text('Medium')),
                      DropdownMenuItem(value: 'HIGH', child: Text('High')),
                    ],
                    onChanged: (v) => selectedRisk = v!,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: () async {
                  final success = await wallet.createInvestmentPlan(
                    name: nameController.text,
                    description: descController.text,
                    duration: durationController.text,
                    monthlyReturn: double.tryParse(returnController.text) ?? 0,
                    minInvestment: double.tryParse(minInvController.text) ?? 0,
                    riskLevel: selectedRisk,
                  );
                  if (context.mounted) {
                    Navigator.pop(context);
                    _loadAllData();
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                child: const Text('Publish Plan', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCustomerDetailsModal(Map<String, dynamic> u) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Customer Profile', style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.bold)),
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
              ],
            ),
            const Divider(height: 32),
            Expanded(
              child: ListView(
                children: [
                  _header('Personal Information'),
                  _tile('Full Name', u['name'], Icons.person_outline),
                  _tile('Email Address', u['email'], Icons.email_outlined),
                  _tile('Phone Number', u['phone'] ?? 'Not Set', Icons.phone_android_rounded),
                  _tile('NIC Number', u['nicNumber'] ?? 'Not Set', Icons.badge_outlined),
                  _tile('Address', u['address'] ?? 'Not Provided', Icons.location_on_outlined),
                  _tile('Birthday', u['birthday']?.toString().substring(0, 10) ?? 'Not Set', Icons.calendar_today_outlined),
                  
                  const SizedBox(height: 24),
                  _header('Bank Details'),
                  _tile('Bank Name', u['bankName'] ?? 'N/A', Icons.account_balance_outlined),
                  _tile('Branch', u['bankBranch'] ?? 'N/A', Icons.location_city_outlined),
                  _tile('Account Name', u['accountName'] ?? 'N/A', Icons.badge_rounded),
                  _tile('Account Number', u['accountNumber'] ?? 'N/A', Icons.numbers_rounded),
                  
                  const SizedBox(height: 24),
                  _header('Management'),
                  _tile('Managed By', u['staffId'] == null ? 'ADMIN (Direct)' : (u['registeredBy']?['name'] ?? 'Unknown'), Icons.admin_panel_settings_outlined),
                  _tile('Status', u['accountStatus'], Icons.info_outline),
                  _tile('Wallet Balance', AppTheme.formatCurrency(double.parse(u['wallet']['balance'].toString())), Icons.wallet_rounded),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _generateCustomerProfilePDF(u),
                    icon: const Icon(Icons.picture_as_pdf, color: Colors.white),
                    label: const Text('Export Profile PDF', style: TextStyle(color: Colors.white)),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, padding: const EdgeInsets.symmetric(vertical: 16)),
                  ),
                ),
                const SizedBox(width: 12),
                if (u['accountStatus'] == 'PENDING')
                   Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                         _handleUserAction(u['id'], 'ACTIVE');
                         Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor, padding: const EdgeInsets.symmetric(vertical: 16)),
                      child: const Text('Approve Customer', style: TextStyle(color: Colors.white)),
                    ),
                  ),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _header(String t) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(t, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.primaryColor)));
  Widget _tile(String l, String v, IconData i) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(i, size: 20, color: Colors.grey),
    title: Text(l, style: const TextStyle(fontSize: 11, color: Colors.grey)),
    subtitle: Text(v, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
  );

  Future<void> _generateCustomerProfilePDF(Map<String, dynamic> u) async {
    final pdf = pw.Document();
    final logoBytes = await rootBundle.load('assets/images/logo.png');
    final logoImage = pw.MemoryImage(logoBytes.buffer.asUint8List());

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) => pw.Padding(
          padding: const pw.EdgeInsets.all(32),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                children: [
                  pw.Container(width: 50, height: 50, child: pw.Image(logoImage, fit: pw.BoxFit.contain)),
                  pw.SizedBox(width: 10),
                  pw.Header(level: 0, child: pw.Text("NF Plantation - Customer Summary")),
                ]
              ),
              pw.SizedBox(height: 20),
              pw.SizedBox(height: 30),
              pw.Text("Personal Details", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16)),
              pw.Divider(),
              pw.Text("Name: ${u['name']}"),
              pw.Text("ID: ${u['id']}"),
              pw.Text("Email: ${u['email']}"),
              pw.Text("Phone: ${u['phone'] ?? 'N/A'}"),
              pw.Text("NIC: ${u['nicNumber'] ?? 'N/A'}"),
              pw.Text("Address: ${u['address'] ?? 'N/A'}"),
              pw.SizedBox(height: 20),
              
              pw.Text("Bank Information", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16)),
              pw.Divider(),
              pw.Text("Bank: ${u['bankName'] ?? 'N/A'}"),
              pw.Text("Branch: ${u['bankBranch'] ?? 'N/A'}"),
              pw.Text("Account Name: ${u['accountName'] ?? 'N/A'}"),
              pw.Text("Account Number: ${u['accountNumber'] ?? 'N/A'}"),
              pw.SizedBox(height: 20),

              pw.Text("Account Meta", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16)),
              pw.Divider(),
              pw.Text("Managed By: ${u['staffId'] == null ? 'ADMIN' : (u['registeredBy']?['name'] ?? 'Unknown')}"),
              pw.Text("KYC Status: ${u['kycStatus']}"),
              pw.Text("Account Status: ${u['accountStatus']}"),
              pw.Text("Registration Date: ${u['createdAt'].toString().substring(0, 10)}"),
              
              pw.Spacer(),
              pw.Divider(),
              pw.Text("Generated from Finance App Admin Console", style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
            ],
          ),
        ),
      ),
    );
    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }

  Widget _inputField(String label, TextEditingController ctrl, IconData icon, {bool isNum = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: ctrl,
        keyboardType: isNum ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, size: 20),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          filled: true,
          fillColor: Colors.grey[50],
        ),
      ),
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverAppBarDelegate(this._tabBar);
  final TabBar _tabBar;
  @override double get minExtent => _tabBar.preferredSize.height;
  @override double get maxExtent => _tabBar.preferredSize.height;
  @override Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(color: Colors.white, child: _tabBar);
  }
  @override bool shouldRebuild(_SliverAppBarDelegate oldDelegate) => false;
}
