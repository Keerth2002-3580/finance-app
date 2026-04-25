import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/auth_provider.dart';
import '../../providers/wallet_provider.dart';
import '../../utils/theme.dart';

class InvestmentApplicationScreen extends StatefulWidget {
  final Map<String, dynamic>? plan;
  const InvestmentApplicationScreen({super.key, this.plan});

  @override
  State<InvestmentApplicationScreen> createState() => _InvestmentApplicationScreenState();
}

class _InvestmentApplicationScreenState extends State<InvestmentApplicationScreen> {
  final _formKey = GlobalKey<FormState>();
  int _step = 0; // 0=Personal, 1=Investment, 2=Bank, 3=Notice, 4=Review
  bool _submitting = false;
  bool _noticeAccepted = false;

  // Personal Details
  late TextEditingController _nameCtrl;
  late TextEditingController _nicCtrl;
  late TextEditingController _dobCtrl;
  late TextEditingController _addressCtrl;
  late TextEditingController _phoneCtrl;

  // Investment Details
  late TextEditingController _amountCtrl;
  String _selectedPeriod = '1 Year';
  late TextEditingController _depositDateCtrl;
  late TextEditingController _terminationDateCtrl;

  // Bank Details
  late TextEditingController _bankNameCtrl;
  late TextEditingController _bankBranchCtrl;
  late TextEditingController _accountNumberCtrl;
  late TextEditingController _accountHolderCtrl;
  late TextEditingController _profitBankCtrl;
  late TextEditingController _profitBranchCtrl;
  late TextEditingController _profitAccountCtrl;
  late TextEditingController _profitHolderCtrl;
  late TextEditingController _nicBankCtrl;
  late TextEditingController _relationshipCtrl;
  late TextEditingController _wtNoCtrl;
  late TextEditingController _branchCtrl;

  bool _isReturningCustomer = false;

  @override
  void initState() {
    super.initState();
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final wallet = Provider.of<WalletProvider>(context, listen: false);

    // Check if returning customer (has previous investments)
    _isReturningCustomer = wallet.investments.isNotEmpty;

    // Pre-fill from auth provider
    _nameCtrl       = TextEditingController(text: auth.userName ?? '');
    _nicCtrl        = TextEditingController(text: auth.userNic ?? '');
    _dobCtrl        = TextEditingController(text: auth.userDob ?? '');
    _addressCtrl    = TextEditingController(text: auth.userAddress ?? '');
    _phoneCtrl      = TextEditingController(text: auth.userPhone ?? '');

    // Investment
    _amountCtrl     = TextEditingController(text: widget.plan != null ? '' : '');
    _depositDateCtrl     = TextEditingController(text: '15th of every month');
    _terminationDateCtrl = TextEditingController();
    _selectedPeriod = _planToperiod(widget.plan?['duration']);

    // Bank
    _bankNameCtrl      = TextEditingController(text: auth.bankName ?? '');
    _bankBranchCtrl    = TextEditingController(text: auth.bankBranch ?? '');
    _accountNumberCtrl = TextEditingController(text: auth.accountNumber ?? '');
    _accountHolderCtrl = TextEditingController(text: auth.userName ?? '');
    _profitBankCtrl    = TextEditingController(text: auth.bankName ?? '');
    _profitBranchCtrl  = TextEditingController(text: auth.bankBranch ?? '');
    _profitAccountCtrl = TextEditingController(text: auth.accountNumber ?? '');
    _profitHolderCtrl  = TextEditingController(text: auth.userName ?? '');
    _nicBankCtrl       = TextEditingController(text: auth.userNic ?? '');
    _relationshipCtrl  = TextEditingController(text: auth.relationship ?? '');
    _wtNoCtrl          = TextEditingController();
    _branchCtrl        = TextEditingController(text: auth.branchCode ?? '');
  }

  String _planToperiod(String? duration) {
    switch (duration) {
      case 'TWO_YEARS': return '2 Year';
      case 'THREE_YEARS': return '3 Year';
      default: return '1 Year';
    }
  }

  double get _rateOfReturn {
    switch (_selectedPeriod) {
      case '2 Year': return 3.5;
      case '3 Year': return 4.0;
      default: return 3.0;  // 1 Year
    }
  }

  @override
  void dispose() {
    for (final c in [_nameCtrl, _nicCtrl, _dobCtrl, _addressCtrl, _phoneCtrl,
      _amountCtrl, _depositDateCtrl, _terminationDateCtrl, _bankNameCtrl,
      _bankBranchCtrl, _accountNumberCtrl, _accountHolderCtrl, _profitBankCtrl,
      _profitBranchCtrl, _profitAccountCtrl, _profitHolderCtrl, _nicBankCtrl,
      _relationshipCtrl, _wtNoCtrl, _branchCtrl]) { c.dispose(); }
    super.dispose();
  }

  void _next() {
    if (_step == 0 || _step == 1 || _step == 2) {
      if (!_formKey.currentState!.validate()) return;
    }
    if (_step == 3 && !_noticeAccepted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please accept the terms to continue'),
        backgroundColor: AppTheme.errorColor,
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }
    setState(() => _step++);
  }

  void _back() => setState(() => _step--);

  Future<void> _submit() async {
    setState(() => _submitting = true);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final wallet = Provider.of<WalletProvider>(context, listen: false);

    try {
      // 1. Update KYC/Profile with latest details
      await auth.submitKYC(
        nic: _nicCtrl.text,
        address: _addressCtrl.text,
      );

      // 2. Trigger Investment Activation
      final amount = double.parse(_amountCtrl.text);
      final planId = widget.plan?['id'] ?? 'p1';
      final success = await wallet.activateInvestment(planId, amount);

      if (success) {
        await _generateAndShowPdf();
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('✅ Investment Request Submitted for NF Plantation!'),
            backgroundColor: AppTheme.primaryColor,
            behavior: SnackBarBehavior.floating,
          ));
        }
      } else {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to activate investment. Check balance.')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _generateAndShowPdf() async {
    final pdf = pw.Document();

    // Load fonts
    final font     = await PdfGoogleFonts.notoSansRegular();
    final boldFont = await PdfGoogleFonts.notoSansBold();
    final italicFont = await PdfGoogleFonts.notoSansItalic();

    // Load NF Plantation logo from assets
    final logoBytes = await rootBundle.load('assets/images/logo.png');
    final logoImage = pw.MemoryImage(logoBytes.buffer.asUint8List());

    // ── Helper widgets ──
    pw.Widget fieldRow(String label, String value) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3.5),
      child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
        pw.Text(label, style: pw.TextStyle(font: font, fontSize: 9.5)),
        pw.SizedBox(width: 6),
        pw.Expanded(
          child: pw.Container(
            height: 17,
            decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(width: 0.8))),
            child: pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 2, left: 4),
              child: pw.Text(value, style: pw.TextStyle(font: font, fontSize: 9.5)),
            ),
          ),
        ),
      ]),
    );

    pw.Widget checkRow(String label, bool checked) => pw.Row(children: [
      pw.Container(
        width: 13, height: 13,
        decoration: pw.BoxDecoration(border: pw.Border.all(width: 0.8)),
        child: checked
            ? pw.Center(child: pw.Text('✓', style: pw.TextStyle(font: boldFont, fontSize: 10, color: PdfColors.black)))
            : pw.SizedBox(),
      ),
      pw.SizedBox(width: 5),
      pw.Text(label, style: pw.TextStyle(font: font, fontSize: 9.5)),
    ]);

    pw.Widget bulletPoint(String text) => pw.Padding(
      padding: const pw.EdgeInsets.only(left: 10, bottom: 3),
      child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text('• ', style: pw.TextStyle(font: boldFont, fontSize: 9)),
        pw.Expanded(child: pw.Text(text, style: pw.TextStyle(font: font, fontSize: 9))),
      ]),
    );

    pw.Widget sectionTitle(String t) => pw.Padding(
      padding: const pw.EdgeInsets.only(top: 6, bottom: 3),
      child: pw.Text(t, style: pw.TextStyle(font: boldFont, fontSize: 10)),
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(35, 32, 35, 32),
        build: (ctx) => [

          // ════════════════ HEADER ════════════════
          pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
            // Logo box
            pw.Container(
              width: 65, height: 65,
              decoration: pw.BoxDecoration(border: pw.Border.all(width: 1)),
              child: pw.Image(logoImage, fit: pw.BoxFit.contain),
            ),
            pw.SizedBox(width: 16),
            pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
              pw.Text('NF PLANTATION',
                  style: pw.TextStyle(font: boldFont, fontSize: 18)),
              pw.SizedBox(height: 2),
              pw.Text('Investment Application Form',
                  style: pw.TextStyle(font: font, fontSize: 12)),
              pw.SizedBox(height: 2),
              pw.Text('Reg. No :00303425',
                  style: pw.TextStyle(font: italicFont, fontSize: 10)),
            ]),
          ]),
          pw.SizedBox(height: 8),
          pw.Divider(thickness: 1),
          pw.SizedBox(height: 6),

          // Branch & WT No
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Row(children: [
                pw.Text('Branch:', style: pw.TextStyle(font: boldFont, fontSize: 9.5)),
                pw.SizedBox(width: 4),
                pw.Container(width: 140, height: 17,
                    decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(width: 0.8))),
                    child: pw.Padding(padding: const pw.EdgeInsets.only(bottom: 2, left: 4),
                        child: pw.Text(_branchCtrl.text, style: pw.TextStyle(font: font, fontSize: 9.5)))),
              ]),
              pw.Row(children: [
                pw.Text('WT No:', style: pw.TextStyle(font: boldFont, fontSize: 9.5)),
                pw.SizedBox(width: 4),
                pw.Container(width: 140, height: 17,
                    decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(width: 0.8))),
                    child: pw.Padding(padding: const pw.EdgeInsets.only(bottom: 2, left: 4),
                        child: pw.Text(_wtNoCtrl.text, style: pw.TextStyle(font: font, fontSize: 9.5)))),
              ]),
            ],
          ),
          pw.SizedBox(height: 8),

          // ════════════════ PERSONAL DETAILS ════════════════
          fieldRow('Full Name', _nameCtrl.text),
          fieldRow('NIC No', _nicCtrl.text),
          fieldRow('Date of Birth', _dobCtrl.text),
          fieldRow('Address', _addressCtrl.text),
          fieldRow('Telephone No.', _phoneCtrl.text),
          fieldRow('Date of deposit of monthly profit', _depositDateCtrl.text),
          fieldRow('Date of Termination of Contract', _terminationDateCtrl.text),
          fieldRow('Investment Amount', 'Rs. ${_amountCtrl.text}'),
          pw.SizedBox(height: 8),

          // Investment Period (checkboxes)
          pw.Row(children: [
            pw.Text('Investment Period', style: pw.TextStyle(font: font, fontSize: 9.5)),
            pw.SizedBox(width: 12),
            checkRow('1 Year', _selectedPeriod == '1 Year'),
            pw.SizedBox(width: 20),
            checkRow('2 Year', _selectedPeriod == '2 Year'),
            pw.SizedBox(width: 20),
            checkRow('3 Year', _selectedPeriod == '3 Year'),
          ]),
          pw.SizedBox(height: 6),

          fieldRow('Rate of Return on Investment', '$_rateOfReturn% per month'),
          fieldRow('Name entered in the bank book in English', _accountHolderCtrl.text),
          fieldRow('Name of the bank to which the investment is to be disinvested', _bankNameCtrl.text),
          fieldRow('Bank Branch', _bankBranchCtrl.text),
          fieldRow('Account Number', _accountNumberCtrl.text),
          fieldRow('Name of the bank in which it wants to receive investment profits', _profitBankCtrl.text),
          fieldRow('A branch of a bank that wants to receive investment profits', _profitBranchCtrl.text),
          fieldRow('Name of the person receiving the investment profit', _profitHolderCtrl.text),
          fieldRow('Bank Account Number', _profitAccountCtrl.text),
          fieldRow('NIC No', _nicBankCtrl.text),
          fieldRow('Relationship mode', _relationshipCtrl.text),

          pw.SizedBox(height: 10),
          pw.Divider(thickness: 0.8),
          pw.SizedBox(height: 8),

          // ════════════════ NOTICE ════════════════
          pw.Text('Notice', style: pw.TextStyle(font: boldFont, fontSize: 12)),
          pw.SizedBox(height: 4),
          pw.Text(
            'If it is a holiday of the office on the date of the monthly profit, the day of the office Profit will be deposited in days.\n'
            'Foreclosure is necessary in cases where the contract is suspended.\n'
            'According to the time limit set by the customer in the event of termination of the contract\n'
            'The profits will be deducted from their investment.',
            style: pw.TextStyle(font: font, fontSize: 9),
          ),
          pw.Text('.', style: pw.TextStyle(font: font, fontSize: 9)),
          pw.SizedBox(height: 6),

          sectionTitle('For 12 Months Plan'),
          bulletPoint('75% of the profit will be deducted in the event of pause in 3 months.'),
          bulletPoint('50% of the profit will be deducted at the time of suspension in 6 months.'),
          bulletPoint('In case of discontinuation before 12 months, 25% of the profit will be deducted.'),

          sectionTitle('For 24 Months Plan'),
          bulletPoint('75% of the profit will be deducted in the event of a break in 6 months.'),
          bulletPoint('In the event of a 12-month pause, 50% of the profit will be deducted.'),
          bulletPoint('25% of the profit will be deducted in case of termination before 24 months.'),

          sectionTitle('For 36 Months Plan'),
          bulletPoint('In the event of a 12-month pause, 75% of the profit will be deducted.'),
          bulletPoint('50% of the profit will be deducted in the event of a break in 24 months.'),
          bulletPoint('25% of the profit will be deducted in case of termination before 36 months.'),

          pw.SizedBox(height: 14),

          // ════════════════ SIGNATURES ════════════════
          pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
            pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Container(width: 150, height: 38, decoration: pw.BoxDecoration(border: pw.Border.all(width: 0.8))),
              pw.SizedBox(height: 3),
              pw.Text("Authorized Officer's Signature", style: pw.TextStyle(font: font, fontSize: 8.5)),
            ]),
            pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Container(width: 150, height: 38, decoration: pw.BoxDecoration(border: pw.Border.all(width: 0.8))),
              pw.SizedBox(height: 3),
              pw.Text('Date: ${DateFormat('dd/MM/yyyy').format(DateTime.now())}', style: pw.TextStyle(font: font, fontSize: 8.5)),
            ]),
          ]),
          pw.SizedBox(height: 10),

          fieldRow('Name of the person who introduced the Agent to the Company:', ''),
          fieldRow('Signature of the person who introduced the Agent to the Company:', ''),
          pw.SizedBox(height: 4),
          pw.Row(children: [
            pw.Expanded(child: fieldRow('NIC Number', '')),
            pw.SizedBox(width: 12),
            pw.Expanded(child: fieldRow('Bank Name', '')),
          ]),
          pw.SizedBox(height: 4),
          pw.Row(children: [
            pw.Expanded(child: fieldRow('Account Number', '')),
            pw.SizedBox(width: 12),
            pw.Expanded(child: fieldRow('Signature', '')),
          ]),
          pw.SizedBox(height: 10),

          // ════════════════ FOR OFFICE USE ONLY ════════════════
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(border: pw.Border.all(width: 0.8), color: PdfColors.grey100),
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text('For Office Use Only', style: pw.TextStyle(font: boldFont, fontSize: 10)),
              pw.SizedBox(height: 28),
            ]),
          ),
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }

  pw.Widget _pdfRow(String label, String value, pw.Font font, pw.Font bold) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(children: [
        pw.SizedBox(width: 200, child: pw.Text(label, style: pw.TextStyle(font: bold, fontSize: 9))),
        pw.Expanded(child: pw.Container(
          height: 18,
          decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide())),
          child: pw.Text(value, style: pw.TextStyle(font: font, fontSize: 9)),
        )),
      ]),
    );
  }

  pw.Widget _pdfCheckbox(String label, bool checked, pw.Font font) {
    return pw.Row(children: [
      pw.Container(
        width: 14, height: 14,
        decoration: pw.BoxDecoration(border: pw.Border.all()),
        child: checked ? pw.Center(child: pw.Text('✓', style: pw.TextStyle(font: font, fontSize: 10))) : pw.SizedBox(),
      ),
      pw.SizedBox(width: 4),
      pw.Text(label, style: pw.TextStyle(font: font, fontSize: 10)),
    ]);
  }

  pw.Widget _pdfBullet(String text, pw.Font font) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(left: 12, top: 2),
      child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text('• ', style: pw.TextStyle(font: font, fontSize: 9)),
        pw.Expanded(child: pw.Text(text, style: pw.TextStyle(font: font, fontSize: 9))),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      appBar: AppBar(
        backgroundColor: AppTheme.lightBg,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Investment Application'),
          Text(_stepTitle(), style: const TextStyle(fontSize: 12, color: AppTheme.textSecondaryLight)),
        ]),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppTheme.primaryColor),
          onPressed: _step == 0 ? () => Navigator.pop(context) : _back,
        ),
      ),
      body: Column(
        children: [
          // Progress indicator
          _buildProgressBar(),

          if (_isReturningCustomer && _step == 0)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.primaryColor.withOpacity(0.2)),
              ),
              child: Row(children: [
                const Icon(Icons.auto_awesome, color: AppTheme.primaryColor, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Welcome back! Your details are pre-filled. Just verify and continue.',
                    style: const TextStyle(color: AppTheme.primaryColor, fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                ),
              ]),
            ),

          Expanded(
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: _buildStepContent(),
              ),
            ),
          ),

          // Bottom buttons
          _buildBottomBar(),
        ],
      ),
    );
  }

  String _stepTitle() {
    const titles = ['Personal Details', 'Investment Details', 'Bank Details', 'Terms & Notice', 'Review & Submit'];
    return titles[_step.clamp(0, 4)];
  }

  Widget _buildProgressBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: List.generate(5, (i) => Expanded(
          child: Container(
            height: 4,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: i <= _step ? AppTheme.primaryColor : AppTheme.borderColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        )),
      ),
    );
  }

  Widget _buildStepContent() {
    switch (_step) {
      case 0: return _buildPersonalStep();
      case 1: return _buildInvestmentStep();
      case 2: return _buildBankStep();
      case 3: return _buildNoticeStep();
      case 4: return _buildReviewStep();
      default: return const SizedBox();
    }
  }

  Widget _buildPersonalStep() {
    return Column(children: [
      _sectionLabel('Personal Information'),
      _field(_nameCtrl, 'Full Name', Icons.person_outline, required: true),
      _field(_nicCtrl, 'NIC Number', Icons.badge_outlined, required: true),
      _field(_dobCtrl, 'Date of Birth', Icons.calendar_today_outlined, hint: 'DD/MM/YYYY', required: true),
      _field(_addressCtrl, 'Address', Icons.home_outlined, maxLines: 2, required: true),
      _field(_phoneCtrl, 'Telephone No.', Icons.phone_outlined, keyboard: TextInputType.phone, required: true),
      _field(_branchCtrl, 'Branch Code', Icons.location_on_outlined),
      _field(_wtNoCtrl, 'WT No.', Icons.confirmation_number_outlined),
    ]);
  }

  Widget _buildInvestmentStep() {
    return Column(children: [
      _sectionLabel('Investment Details'),
      _field(
        _amountCtrl, 'Investment Amount (Rs.)', Icons.currency_rupee_rounded,
        keyboard: TextInputType.number, required: true,
        validator: (v) => (v == null || v.isEmpty) ? 'Amount required' : null,
      ),
      const SizedBox(height: 8),

      // Period selector
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.borderColor),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Investment Period', style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textSecondaryLight, fontSize: 13)),
          const SizedBox(height: 12),
          Row(children: ['1 Year', '2 Year', '3 Year'].map((p) {
            final selected = _selectedPeriod == p;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedPeriod = p),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: selected ? AppTheme.primaryColor : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: selected ? AppTheme.primaryColor : AppTheme.borderColor),
                  ),
                  child: Center(child: Text(p, style: TextStyle(
                    color: selected ? Colors.white : AppTheme.textPrimaryLight,
                    fontWeight: FontWeight.bold,
                  ))),
                ),
              ),
            );
          }).toList()),
        ]),
      ),
      const SizedBox(height: 12),

      // Rate of return display
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.primaryColor.withOpacity(0.2)),
        ),
        child: Row(children: [
          const Icon(Icons.trending_up_rounded, color: AppTheme.primaryColor),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Rate of Return', style: TextStyle(color: AppTheme.textSecondaryLight, fontSize: 12)),
            Text('$_rateOfReturn% per month', style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 18)),
          ]),
        ]),
      ),
      const SizedBox(height: 12),
      _field(_depositDateCtrl, 'Date of Deposit of Monthly Profit', Icons.date_range_outlined),
      _field(_terminationDateCtrl, 'Date of Termination of Contract', Icons.event_outlined, hint: 'DD/MM/YYYY'),
    ]);
  }

  Widget _buildBankStep() {
    return Column(children: [
      _sectionLabel('Investment Bank Account'),
      _field(_accountHolderCtrl, 'Name in Bank Book (English)', Icons.person_outline),
      _field(_bankNameCtrl, 'Bank Name', Icons.account_balance_outlined, required: true),
      _field(_bankBranchCtrl, 'Bank Branch', Icons.location_city_outlined),
      _field(_accountNumberCtrl, 'Account Number', Icons.numbers_outlined, keyboard: TextInputType.number, required: true),
      const SizedBox(height: 8),
      _sectionLabel('Profit Receiving Account'),
      _field(_profitHolderCtrl, 'Name of Person Receiving Profit', Icons.person_outlined),
      _field(_profitBankCtrl, 'Bank Name for Profits', Icons.account_balance_outlined),
      _field(_profitBranchCtrl, 'Branch for Profits', Icons.location_city_outlined),
      _field(_profitAccountCtrl, 'Profit Account Number', Icons.numbers_outlined, keyboard: TextInputType.number),
      _field(_nicBankCtrl, 'NIC No.', Icons.badge_outlined),
      _field(_relationshipCtrl, 'Relationship Mode', Icons.people_outline),
    ]);
  }

  Widget _buildNoticeStep() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.borderColor),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.info_outline, color: AppTheme.warningColor),
            const SizedBox(width: 8),
            Text('Important Notice', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textPrimaryLight)),
          ]),
          const Divider(height: 24, color: AppTheme.borderColor),
          const Text(
            'If it is a holiday of the office on the date of the monthly profit, the day of the office Profit will be deposited in days. Foreclosure is necessary in cases where the contract is suspended. According to the time limit set by the customer in the event of termination of the contract, the profits will be deducted from their investment.',
            style: TextStyle(fontSize: 13, color: AppTheme.textSecondaryLight, height: 1.5),
          ),
          const SizedBox(height: 16),
          _noticePlan('12 Months Plan', [
            '75% of the profit will be deducted in the event of pause in 3 months.',
            '50% of the profit will be deducted at the time of suspension in 6 months.',
            'In case of discontinuation before 12 months, 25% of the profit will be deducted.',
          ]),
          _noticePlan('24 Months Plan', [
            '75% of the profit will be deducted in the event of a break in 6 months.',
            'In the event of a 12-month pause, 50% of the profit will be deducted.',
            '25% of the profit will be deducted in case of termination before 24 months.',
          ]),
          _noticePlan('36 Months Plan', [
            'In the event of a 12-month pause, 75% of the profit will be deducted.',
            '50% of the profit will be deducted in the event of a break in 24 months.',
            '25% of the profit will be deducted in case of termination before 36 months.',
          ]),
        ]),
      ),
      const SizedBox(height: 16),
      GestureDetector(
        onTap: () => setState(() => _noticeAccepted = !_noticeAccepted),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _noticeAccepted ? AppTheme.primaryColor.withOpacity(0.08) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _noticeAccepted ? AppTheme.primaryColor : AppTheme.borderColor),
          ),
          child: Row(children: [
            Icon(_noticeAccepted ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
              color: _noticeAccepted ? AppTheme.primaryColor : AppTheme.textSecondaryLight, size: 24),
            const SizedBox(width: 12),
            const Expanded(child: Text(
              'I have read and accept all the terms and conditions mentioned above.',
              style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
            )),
          ]),
        ),
      ),
    ]);
  }

  Widget _noticePlan(String title, List<String> points) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 12),
      Text('For $title', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textPrimaryLight)),
      const SizedBox(height: 6),
      ...points.map((p) => Padding(
        padding: const EdgeInsets.only(left: 8, bottom: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('• ', style: TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold)),
          Expanded(child: Text(p, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondaryLight, height: 1.4))),
        ]),
      )),
    ]);
  }

  Widget _buildReviewStep() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _reviewCard('Personal Details', [
        _reviewRow('Full Name', _nameCtrl.text),
        _reviewRow('NIC No', _nicCtrl.text),
        _reviewRow('Date of Birth', _dobCtrl.text),
        _reviewRow('Address', _addressCtrl.text),
        _reviewRow('Phone', _phoneCtrl.text),
      ]),
      const SizedBox(height: 16),
      _reviewCard('Investment Details', [
        _reviewRow('Amount', 'Rs. ${_amountCtrl.text}'),
        _reviewRow('Period', _selectedPeriod),
        _reviewRow('Rate of Return', '$_rateOfReturn% per month'),
        _reviewRow('Monthly Profit Date', _depositDateCtrl.text),
      ]),
      const SizedBox(height: 16),
      _reviewCard('Bank Details', [
        _reviewRow('Bank', _bankNameCtrl.text),
        _reviewRow('Branch', _bankBranchCtrl.text),
        _reviewRow('Account No', _accountNumberCtrl.text),
        _reviewRow('Account Holder', _accountHolderCtrl.text),
      ]),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.primaryColor.withOpacity(0.3)),
        ),
        child: Row(children: [
          const Icon(Icons.picture_as_pdf_rounded, color: AppTheme.primaryColor),
          const SizedBox(width: 12),
          const Expanded(child: Text('A PDF copy of your application will be generated for download/print.', style: TextStyle(fontSize: 13, color: AppTheme.primaryColor, fontWeight: FontWeight.w500))),
        ]),
      ),
    ]);
  }

  Widget _reviewCard(String title, List<Widget> rows) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor, fontSize: 14)),
        const Divider(color: AppTheme.borderColor, height: 16),
        ...rows,
      ]),
    );
  }

  Widget _reviewRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        SizedBox(width: 120, child: Text(label, style: const TextStyle(color: AppTheme.textSecondaryLight, fontSize: 13))),
        Expanded(child: Text(value.isNotEmpty ? value : '—', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
      ]),
    );
  }

  Widget _buildBottomBar() {
    final isLast = _step == 4;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppTheme.borderColor)),
      ),
      child: Row(children: [
        if (_step > 0) ...[
          OutlinedButton(
            onPressed: _back,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              side: const BorderSide(color: AppTheme.borderColor),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('Back', style: TextStyle(color: AppTheme.textPrimaryLight)),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: ElevatedButton(
            onPressed: _submitting ? null : (isLast ? _submit : _next),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: _submitting
                ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                : Text(isLast ? '📄 Submit & Generate PDF' : 'Continue →',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          ),
        ),
      ]),
    );
  }

  Widget _sectionLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 12, top: 4),
    child: Text(text, style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimaryLight)),
  );

  Widget _field(TextEditingController ctrl, String label, IconData icon, {
    TextInputType? keyboard, int maxLines = 1, String? hint, bool required = false,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: ctrl,
        keyboardType: keyboard,
        maxLines: maxLines,
        validator: validator ?? (required ? (v) => (v == null || v.isEmpty) ? '$label is required' : null : null),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon, color: AppTheme.primaryColor, size: 20),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppTheme.borderColor)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppTheme.borderColor)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5)),
          errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppTheme.errorColor)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }
}
