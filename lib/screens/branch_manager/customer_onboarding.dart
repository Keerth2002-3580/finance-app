import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/wallet_provider.dart';
import '../../utils/theme.dart';
import '../auth/registration_screen.dart';

class BranchManagerCustomerAddScreen extends StatefulWidget {
  const BranchManagerCustomerAddScreen({super.key});

  @override
  State<BranchManagerCustomerAddScreen> createState() => _BranchManagerCustomerAddScreenState();
}

class _BranchManagerCustomerAddScreenState extends State<BranchManagerCustomerAddScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  final _nameC = TextEditingController();
  final _phoneC = TextEditingController();
  final _nicC = TextEditingController();
  final _addressC = TextEditingController();
  
  String? _selectedPlanId;
  final _amountC = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final wallet = Provider.of<WalletProvider>(context);
    final branchName = auth.branchName ?? 'Your Branch';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text('New Customer Onboarding', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppTheme.textPrimary), onPressed: () => Navigator.pop(context)),
      ),
      body: _isLoading ? const Center(child: CircularProgressIndicator()) : SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppTheme.primaryColor.withOpacity(0.1)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.account_balance_rounded, color: AppTheme.primaryColor, size: 28),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Branch Location', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
                          Text(branchName, style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              Text('Core Information', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold)),
              const Text('Basic details to initialize the account', style: TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 24),
              _inputField('Customer Full Name', _nameC, Icons.person_outline_rounded),
              _inputField('NIC / Passport Number', _nicC, Icons.badge_outlined),
              _inputField('Contact Number', _phoneC, Icons.phone_android_rounded, prefix: '+94 '),
              _inputField('Permanent Address', _addressC, Icons.home_work_outlined),
              
              const SizedBox(height: 32),
              Text('Initial Investment', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold)),
              const Text('Open the account with a starting deposit', style: TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 20),
              
              _planSelector(wallet),
              const SizedBox(height: 20),
              _inputField('Investment Amount (LKR)', _amountC, Icons.account_balance_wallet_outlined, isNumeric: true),
              
              const SizedBox(height: 48),
              
              ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(64),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  elevation: 8,
                  shadowColor: AppTheme.primaryColor.withOpacity(0.4),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.check_circle_rounded),
                    const SizedBox(width: 12),
                    Text('Finalize Registration', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: TextButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegistrationScreen(isStaffMode: true))),
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text('Switch to Detailed Registration'),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _inputField(String label, TextEditingController controller, IconData icon, {String? prefix, bool isNumeric = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextFormField(
        controller: controller,
        keyboardType: isNumeric ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(fontSize: 13, color: Colors.grey),
          prefixIcon: Icon(icon, color: AppTheme.primaryColor.withOpacity(0.7)),
          prefixText: prefix,
          prefixStyle: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
          filled: true,
          fillColor: Colors.grey.shade50,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5)),
        ),
        validator: (v) => v == null || v.isEmpty ? 'Field required' : null,
      ),
    );
  }

  Widget _planSelector(WalletProvider wallet) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Select Savings Plan', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
        const SizedBox(height: 12),
        SizedBox(
          height: 100,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: wallet.plans.length,
            itemBuilder: (context, i) {
              final p = wallet.plans[i];
              final isSel = _selectedPlanId == p['id'];
              return GestureDetector(
                onTap: () => setState(() => _selectedPlanId = p['id']),
                child: Container(
                  width: 160,
                  margin: const EdgeInsets.only(right: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isSel ? AppTheme.primaryColor : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: isSel ? AppTheme.primaryColor : Colors.grey.shade200),
                    boxShadow: isSel ? [BoxShadow(color: AppTheme.primaryColor.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))] : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(p['name'], style: TextStyle(color: isSel ? Colors.white : Colors.black, fontWeight: FontWeight.bold, fontSize: 13)),
                      const SizedBox(height: 4),
                      Text('${p['monthlyReturn']}% p.m.', style: TextStyle(color: isSel ? Colors.white70 : Colors.blueGrey, fontSize: 11)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()){
       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill all required fields')));
       return;
    }
    if (_selectedPlanId == null) {
       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select an investment plan')));
       return;
    }

    setState(() => _isLoading = true);
    
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final wallet = Provider.of<WalletProvider>(context, listen: false);

    try {
      // 1. Register logic (Quick Mode - essentially like a draft but auto-finalized if enough info)
      final regRes = await auth.fullRegister(
        name: _nameC.text,
        phone: '+94${_phoneC.text}',
        nic: _nicC.text,
        address: _addressC.text,
        branchCode: auth.branchCode ?? 'NG01',
        isStaffMode: true,
        // We use a simplified registration here
        email: '${_nicC.text}@temp.lkrfinance.com',
        dob: '2000-01-01', // Placeholder for quick mode
      );

      if (regRes['success']) {
        final userId = regRes['userId'];
        // 2. Initial Investment
        await wallet.staffCreateInvestment(
          userId: userId,
          planId: _selectedPlanId!,
          amount: double.parse(_amountC.text),
          paymentMethod: 'CASH',
        );
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Customer Onboarded Successfully!', style: TextStyle(color: Colors.white)), backgroundColor: Colors.green));
          Navigator.pop(context);
        }
      } else {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(regRes['message'] ?? 'Failed to register')));
      }

    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}
