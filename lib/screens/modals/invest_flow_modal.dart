import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../../providers/wallet_provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/theme.dart';

class InvestFlowModal extends StatefulWidget {
  final Map<String, dynamic>? initialPlan;
  const InvestFlowModal({super.key, this.initialPlan});

  @override
  State<InvestFlowModal> createState() => _InvestFlowModalState();
}

class _InvestFlowModalState extends State<InvestFlowModal> {
  int _step = 0; // 0: Select Plan, 1: Amount, 2: Funding Method, 3: Bank Details
  Map<String, dynamic>? _selectedPlan;
  final TextEditingController _amountController = TextEditingController();
  String _fundingMethod = 'WALLET'; // 'WALLET' or 'BANK_TRANSFER'
  bool _isSubmitting = false;

  // Bank Transfer Fields
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _senderBankController = TextEditingController();
  final TextEditingController _senderAccNameController = TextEditingController();
  final TextEditingController _refController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  PlatformFile? _proofFile;

  @override
  void initState() {
    super.initState();
    _selectedPlan = widget.initialPlan;
    if (_selectedPlan != null) {
      _step = 1; 
      final min = _selectedPlan!['minInvestment'];
      _amountController.text = (min != null ? min.toString() : '100000');
    }
  }

  Future<void> _pickFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );
    if (result != null) {
      setState(() {
        _proofFile = result.files.first;
      });
    }
  }

  void _nextStep() {
    if (_step == 0 && _selectedPlan == null) {
      _showError('Please select a plan');
      return;
    }
    if (_step == 1) {
      final amountStr = _amountController.text.trim();
      final amount = double.tryParse(amountStr) ?? 0;
      
      // Handle minInvestment which could be String or num from API
      double minVal = 100000;
      final rawMin = _selectedPlan?['minInvestment'];
      if (rawMin is num) {
        minVal = rawMin.toDouble();
      } else if (rawMin is String) {
        minVal = double.tryParse(rawMin) ?? 100000;
      }

      if (amount <= 0) {
        _showError('Please enter a valid amount');
        return;
      }
      if (amount < minVal) {
        _showError('Minimum investment for this plan is Rs.$minVal');
        return;
      }
    }
    if (_step == 2) {
      if (_fundingMethod == 'WALLET') {
        _submit();
        return;
      } else {
        setState(() => _step = 3);
        return;
      }
    }
    setState(() => _step++);
  }

  void _prevStep() {
    if (widget.initialPlan != null && _step == 1) {
       Navigator.pop(context);
       return;
    }
    setState(() => _step--);
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  Future<void> _submit() async {
    setState(() => _isSubmitting = true);
    final wallet = Provider.of<WalletProvider>(context, listen: false);
    
    Map<String, dynamic>? bankDetails;
    if (_fundingMethod == 'BANK_TRANSFER') {
      bankDetails = {
        'senderBank': _senderBankController.text,
        'senderAccName': _senderAccNameController.text,
        'reference': _refController.text,
        'transferDate': _dateController.text,
        'note': _noteController.text,
        'receiptUrl': _proofFile?.name,
      };
    }

    final success = await wallet.activateInvestment(
      _selectedPlan!['id'], 
      double.parse(_amountController.text),
      fundingMethod: _fundingMethod,
      bankDetails: bankDetails,
    );

    if (mounted) {
      setState(() => _isSubmitting = false);
      if (success) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Investment request submitted!'), backgroundColor: Colors.green, behavior: SnackBarBehavior.floating),
        );
      } else {
        _showError('Investment failed. Please check your balance or details.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      padding: EdgeInsets.only(
        top: 24,
        left: 24,
        right: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_getTitle(), style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.bold)),
              IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
            ],
          ),
          const SizedBox(height: 8),
          _buildProgressIndicator(),
          const SizedBox(height: 24),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: _buildContent(),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              if (_step > 0)
                Expanded(
                  child: OutlinedButton(
                    onPressed: _prevStep,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      side: const BorderSide(color: AppTheme.borderColor),
                    ),
                    child: const Text('Back', style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.bold)),
                  ),
                ),
              if (_step > 0) const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : (_step == 3 ? _submit : _nextStep),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _isSubmitting 
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Text(_step == 2 && _fundingMethod == 'WALLET' ? 'Confirm Investment' : (_step == 3 ? 'Submit Proof' : 'Continue'), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return Row(
      children: List.generate(4, (index) {
        bool active = index <= _step;
        return Expanded(
          child: Container(
            height: 4,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: active ? AppTheme.primaryColor : AppTheme.borderColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        );
      }),
    );
  }

  String _getTitle() {
    switch (_step) {
      case 0: return 'Select Plan';
      case 1: return 'Investment Amount';
      case 2: return 'Funding Method';
      case 3: return 'Bank Details';
      default: return 'Invest';
    }
  }

  Widget _buildContent() {
    switch (_step) {
      case 0: return _buildPlanSelection();
      case 1: return _buildAmountStep();
      case 2: return _buildFundingStep();
      case 3: return _buildBankStep();
      default: return const SizedBox();
    }
  }

  Widget _buildPlanSelection() {
    final wallet = Provider.of<WalletProvider>(context);
    final plans = wallet.plans;
    if (plans.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()));

    return Column(
      children: plans.map((p) {
        final isSel = _selectedPlan?['id'] == p['id'];
        return GestureDetector(
          onTap: () => setState(() => _selectedPlan = p),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isSel ? AppTheme.primaryColor.withOpacity(0.05) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: isSel ? AppTheme.primaryColor : AppTheme.borderColor),
              boxShadow: isSel ? [BoxShadow(color: AppTheme.primaryColor.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4))] : [],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: isSel ? AppTheme.primaryColor : AppTheme.surfaceLight, shape: BoxShape.circle),
                  child: Icon(Icons.rocket_launch_rounded, color: isSel ? Colors.white : AppTheme.primaryColor, size: 20),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text('${_formatDuration(p['duration'])} | ${p['monthlyReturn']}% Monthly ROI', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                      const SizedBox(height: 8),
                      const Text('• Rules: Monthly profit credit on 15th. 25% penalty on early withdrawal.', style: TextStyle(color: Colors.grey, fontSize: 10, fontStyle: FontStyle.italic)),
                    ],
                  ),
                ),
                if (isSel) const Icon(Icons.check_circle_rounded, color: AppTheme.primaryColor, size: 24),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  String _formatDuration(String d) {
    if (d == 'ONE_YEAR') return '1 Year';
    if (d == 'TWO_YEARS') return '2 Years';
    if (d == 'THREE_YEARS') return '3 Years';
    return d;
  }

  Widget _buildAmountStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildPlanSummaryCard(),
        const SizedBox(height: 32),
        const Text('Enter Investment Amount', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 12),
        _buildTextField('min Rs. ${_selectedPlan?['minInvestment'] ?? 100000}', _amountController, isNumber: true),
        const SizedBox(height: 8),
        const Text('The amount will be deducted from your chosen payment method.', style: TextStyle(color: Colors.grey, fontSize: 12)),
      ],
    );
  }

  Widget _buildFundingStep() {
    final wallet = Provider.of<WalletProvider>(context);
    final amount = double.tryParse(_amountController.text) ?? 0;
    final remaining = wallet.balance - amount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('How would you like to fund?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 16),
        _fundingCard('Wallet Balance', 'Pay instantly from your wallet', Icons.account_balance_wallet_rounded, 'WALLET'),
        const SizedBox(height: 12),
        _fundingCard('Bank Transfer', 'Upload payment proof manually', Icons.account_balance_rounded, 'BANK_TRANSFER'),
        if (_fundingMethod == 'WALLET') ...[
          const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: AppTheme.surfaceLight, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.borderColor)),
            child: Column(
              children: [
                _detailRow('Current Account Balance', AppTheme.formatCurrency(wallet.balance)),
                const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider()),
                _detailRow('Balance After Investment', AppTheme.formatCurrency(remaining), color: remaining < 0 ? Colors.red : AppTheme.primaryColor),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _fundingCard(String title, String sub, IconData icon, String method) {
    final isSel = _fundingMethod == method;
    return GestureDetector(
      onTap: () => setState(() => _fundingMethod = method),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSel ? AppTheme.primaryColor.withOpacity(0.05) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSel ? AppTheme.primaryColor : AppTheme.borderColor),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: isSel ? AppTheme.primaryColor : AppTheme.surfaceLight, shape: BoxShape.circle),
              child: Icon(icon, color: isSel ? Colors.white : Colors.grey, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(sub, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            Icon(isSel ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: isSel ? AppTheme.primaryColor : Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _buildBankStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildCompanyBankDetails(),
        const SizedBox(height: 32),
        const Text('Enter Transaction Proof Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 16),
        _buildTextField('Transfer Date (e.g. 17-03-2024)', _dateController),
        const SizedBox(height: 12),
        _buildTextField('Sender Bank Name', _senderBankController),
        const SizedBox(height: 12),
        _buildTextField('Sender Account Name', _senderAccNameController),
        const SizedBox(height: 12),
        _buildTextField('Reference No / Transaction ID', _refController),
        const SizedBox(height: 12),
        _buildTextField('Note (Optional)', _noteController),
        const SizedBox(height: 20),
        _buildUploadSection(),
      ],
    );
  }

  Widget _buildCompanyBankDetails() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.primaryColor.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [Icon(Icons.info_outline, size: 16, color: AppTheme.primaryColor), SizedBox(width: 8), Text('Transfer to:', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor))]),
          const SizedBox(height: 12),
          _detailRow('Bank Name', 'Bank of Ceylon (BOC)'),
          _detailRow('Account Name', 'NF Plantation (Pvt) Ltd'),
          _detailRow('Account Number', '88273400192'),
          _detailRow('Branch', 'Colombo Fort'),
          _detailRow('Account Type', 'Business Current'),
          const Divider(height: 24),
          const Text('Instruction: Please use your User ID as the reference for faster verification.', style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildUploadSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        border: Border.all(color: AppTheme.borderColor),
        borderRadius: BorderRadius.circular(20),
        color: AppTheme.surfaceLight,
      ),
      child: Column(
        children: [
          const Icon(Icons.cloud_upload_outlined, size: 36, color: AppTheme.primaryColor),
          const SizedBox(height: 12),
          Text(_proofFile == null ? 'Upload Payment Proof (Image/PDF)' : _proofFile!.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _pickFile,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppTheme.primaryColor, elevation: 0, side: const BorderSide(color: AppTheme.borderColor), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: const Text('Choose File'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppTheme.primaryColor.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          const Icon(Icons.rocket_launch_rounded, color: AppTheme.primaryColor),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_selectedPlan?['name'] ?? 'Premium Growth', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text('${_formatDuration(_selectedPlan?['duration'] ?? '')} | ${_selectedPlan?['monthlyReturn']}% Monthly ROI', style: const TextStyle(color: AppTheme.primaryColor, fontSize: 13, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value, {Color? color}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
        Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: color)),
      ],
    );
  }

  Widget _buildTextField(String hint, TextEditingController controller, {bool isNumber = false}) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: const TextStyle(fontWeight: FontWeight.bold),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontWeight: FontWeight.normal, color: Colors.grey),
        filled: true,
        fillColor: AppTheme.surfaceLight,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2)),
      ),
    );
  }
}
