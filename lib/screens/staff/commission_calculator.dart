import 'package:flutter/material.dart';
import '../../utils/theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';

class CommissionCalculator extends StatefulWidget {
  const CommissionCalculator({super.key});

  @override
  State<CommissionCalculator> createState() => _CommissionCalculatorState();
}

class _CommissionCalculatorState extends State<CommissionCalculator> {
  final TextEditingController _amountController = TextEditingController();
  double _result = 0.0;
  String _selectedScenario = 'Staff Direct (6%)';
  
  void _calculate() {
    final amt = double.tryParse(_amountController.text) ?? 0.0;
    double rate = 0.06;
    if (_selectedScenario.contains('10%')) rate = 0.10;
    else if (_selectedScenario.contains('9.75%')) rate = 0.0975;
    else if (_selectedScenario.contains('9%')) rate = 0.09;
    else if (_selectedScenario.contains('8%')) rate = 0.08;
    else if (_selectedScenario.contains('6%')) rate = 0.06;
    else if (_selectedScenario.contains('3%')) rate = 0.03;
    else if (_selectedScenario.contains('2%')) rate = 0.02;
    else if (_selectedScenario.contains('1%')) rate = 0.01;
    else if (_selectedScenario.contains('0.75%')) rate = 0.0075;

    setState(() {
      _result = amt * rate;
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final role = auth.userRole?.toUpperCase() ?? '';
    final isGM = role == 'GENERAL_MANAGER' || role == 'GM';
    final isZM = role == 'ZONAL_MANAGER' || role == 'ZM';
    final isRM = role == 'REGIONAL_MANAGER' || role == 'RM';
    final isBM = role == 'BRANCH_MANAGER' || role == 'MANAGER';
    
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text('Commission Calculator', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        elevation: 0,
        backgroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF1E293B), Color(0xFF0F172A)]),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  const Text('Estimated Earnings', style: TextStyle(color: Colors.white70, fontSize: 14)),
                  const SizedBox(height: 8),
                  Text(
                    AppTheme.formatCurrency(_result),
                    style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                    child: Text('Rate Applied: ${_selectedScenario.split('(').last.replaceAll(')', '')}', style: const TextStyle(color: Colors.cyanAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Text('Select Revenue Type', style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _scenarioSelector(isGM, isZM, isRM, isBM),
            const SizedBox(height: 24),
            Text('Investment Amount', style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              onChanged: (_) => _calculate(),
              decoration: InputDecoration(
                prefixText: 'Rs. ',
                hintText: 'Enter amount (e.g. 500,000)',
                filled: true,
                fillColor: Colors.white,
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.shade200)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF1E293B))),
              ),
            ),
            const SizedBox(height: 40),
            _infoRow(Icons.account_balance_wallet_rounded, 'Commission logic automatically updates based on your hierarchy tier.'),
            const SizedBox(height: 16),
            _infoRow(Icons.bolt_rounded, 'Direct Additions earn up to 9.75% commission based on role.'),
            const SizedBox(height: 16),
            _infoRow(Icons.groups_rounded, 'Team Overrides earn 0.75% - 2.0% from subordinate actions.'),
          ],
        ),
      ),
    );
  }

  Widget _scenarioSelector(bool isGM, bool isZM, bool isRM, bool isBM) {
    List<String> options = isGM
        ? ['Direct Invest (9.75%)', 'Indirect Override (0.75%)']
        : isZM
            ? ['Direct Invest (10%)', 'Indirect Override (2%)']
            : isRM 
                ? ['Direct Invest (9%)', 'Indirect BM (1%)']
                : isBM 
                    ? ['Direct Customer (8%)', 'Staff Indirect (2%)'] 
                    : ['Staff Direct (6%)'];
            
    // Prevent invalid selection state
    if (!options.contains(_selectedScenario)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _selectedScenario = options.first;
            _calculate();
          });
        }
      });
      // Temporarily use the first option to prevent crash before rebuild
      _selectedScenario = options.first; 
    }
        
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedScenario,
          isExpanded: true,
          items: options.map((s) => DropdownMenuItem(value: s, child: Text(s, style: GoogleFonts.outfit()))).toList(),
          onChanged: (v) {
            if (v != null) {
              setState(() => _selectedScenario = v);
              _calculate();
            }
          },
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: const Color(0xFF1E293B)),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: TextStyle(color: Colors.blueGrey[600], fontSize: 13))),
      ],
    );
  }
}
