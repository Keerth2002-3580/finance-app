import 'package:flutter/material.dart';
import '../utils/theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/wallet_provider.dart';

class WithdrawalScreen extends StatefulWidget {
  const WithdrawalScreen({super.key});
  @override
  State<WithdrawalScreen> createState() => _WithdrawalScreenState();
}

class _WithdrawalScreenState extends State<WithdrawalScreen> {
  final _amountCtrl = TextEditingController();
  final _accountCtrl = TextEditingController();
  final _bankCtrl = TextEditingController();
  String _method = 'Bank Transfer';
  bool _submitted = false;
  bool _loading = false;

  void _submit() async {
    final amountText = _amountCtrl.text.trim();
    if (amountText.isEmpty) return;
    
    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) return;

    setState(() => _loading = true);
    
    final wallet = Provider.of<WalletProvider>(context, listen: false);
    final success = await wallet.requestWithdrawal(amount, _method);
    
    if (mounted) {
      setState(() => _loading = false);
      if (success) {
        setState(() => _submitted = true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to request withdrawal. Check balance.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_submitted) return _successScreen();
    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      appBar: AppBar(title: Text('Withdrawal', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)), backgroundColor: AppTheme.lightBg),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Balance card
            Consumer<WalletProvider>(
              builder: (context, wallet, _) => Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [AppTheme.primaryColor, AppTheme.secondaryColor], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [BoxShadow(color: AppTheme.primaryColor.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))]
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                     Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('AVAILABLE FOR WITHDRAWAL', style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                      const SizedBox(height: 4),
                      Text(AppTheme.formatCurrency(wallet.balance), style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900)),
                    ]),
                    Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), shape: BoxShape.circle), child: const Icon(Icons.wallet_rounded, color: Colors.white, size: 28)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            
            Text('Withdrawal Method', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 16),
            Row(
              children: ['Bank Transfer', 'CEFT / SLIP'].map((m) => Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _method = m),
                  child: Container(
                    margin: EdgeInsets.only(right: m == 'Bank Transfer' ? 12 : 0),
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    decoration: BoxDecoration(
                      color: _method == m ? AppTheme.primaryColor : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _method == m ? AppTheme.primaryColor : AppTheme.borderColor),
                    ),
                    child: Column(children: [
                      Icon(_method == m ? Icons.check_circle_rounded : Icons.radio_button_off_rounded, color: _method == m ? Colors.white : AppTheme.borderColor, size: 20),
                      const SizedBox(height: 8),
                      Text(m, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: _method == m ? Colors.white : AppTheme.textPrimary)),
                    ]),
                  ),
                ),
              )).toList(),
            ),
            
            const SizedBox(height: 32),
            Text('Withdrawal Details', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 16),
            
            TextField(controller: _amountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount to Withdraw (Rs.)', prefixIcon: Icon(Icons.savings_rounded))),
            const SizedBox(height: 16),
            TextField(controller: _bankCtrl, decoration: const InputDecoration(labelText: 'Bank Name', prefixIcon: Icon(Icons.account_balance_rounded))),
            const SizedBox(height: 16),
            TextField(controller: _accountCtrl, decoration: const InputDecoration(labelText: 'Account Number', prefixIcon: Icon(Icons.credit_card_rounded))),
            
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.orange.withOpacity(0.08), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.orange.withOpacity(0.2))),
              child: const Row(children: [
                Icon(Icons.info_outline, color: Colors.orange, size: 18),
                SizedBox(width: 12),
                Expanded(child: Text('Note: Large withdrawals may take up to 2 working days to reflect in your bank account.', style: TextStyle(color: Colors.orange, fontSize: 12, fontWeight: FontWeight.w500))),
              ]),
            ),
            
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loading ? null : _submit,
                child: _loading ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text('Request Withdrawal'),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _successScreen() => Scaffold(
    backgroundColor: Colors.white,
    body: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(padding: const EdgeInsets.all(32), decoration: BoxDecoration(color: AppTheme.primaryColor.withOpacity(0.1), shape: BoxShape.circle), child: const Icon(Icons.verified_rounded, color: AppTheme.primaryColor, size: 80)),
          const SizedBox(height: 32),
          Text('Transfer Initiated!', style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Text('Rs. ${_amountCtrl.text} is on its way to your bank account. It will reflect within 24-48 hours.', textAlign: TextAlign.center, style: TextStyle(color: AppTheme.textSecondary, height: 1.5)),
          const SizedBox(height: 48),
          SizedBox(width: double.infinity, child: ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text('Back to Home'))),
        ],
      ),
    ),
  );
}
