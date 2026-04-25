import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/theme.dart';
import 'package:google_fonts/google_fonts.dart';

class KYCScreen extends StatefulWidget {
  const KYCScreen({super.key});

  @override
  State<KYCScreen> createState() => _KYCScreenState();
}

class _KYCScreenState extends State<KYCScreen> {
  final _nicController = TextEditingController();
  final _addressController = TextEditingController();
  bool _isSubmitting = false;
  String? _nicError;

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text('Account Verification', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.badge_rounded, size: 60, color: AppTheme.primaryColor),
              ),
            ),
            const SizedBox(height: 32),
            Text(
              'Identity Verification (KYC)',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'Please provide your details for account verification as per Central Bank regulations.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
            ),
            const SizedBox(height: 48),
            
            _label('National Identity Card (NIC)'),
            TextField(
              controller: _nicController,
              onChanged: (v) => setState(() => _nicError = null),
              decoration: InputDecoration(
                hintText: 'e.g. 199512345678 or 951234567V',
                errorText: _nicError,
                errorStyle: const TextStyle(color: Colors.red),
              ),
            ),
            const SizedBox(height: 24),
            
            _label('Current Residential Address'),
            TextField(
              controller: _addressController,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'Enter your full address in Sri Lanka'),
            ),
            
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, color: Colors.amber, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Staff will physically verify these details during their next visit.',
                      style: TextStyle(color: Colors.amber[900], fontSize: 12, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 48),
            
            ElevatedButton(
              onPressed: _isSubmitting ? null : _submit,
              style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 18)),
              child: _isSubmitting 
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Submit for Verification'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
    );
  }

  Future<void> _submit() async {
    final nic = _nicController.text.trim();
    final address = _addressController.text.trim();

    if (nic.isEmpty || address.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill all fields')));
      return;
    }

    // NIC Validation: 12 digits OR 9 digits + v/x
    final nicRegex = RegExp(r'^(\d{9}[vVxX]|\d{12})$');
    if (!nicRegex.hasMatch(nic)) {
      setState(() {
        _nicError = "Invalid format. Must be 12 digits or 9 digits followed by V or X (e.g., 199012345678 or 901234567V)";
      });
      return;
    }

    setState(() => _isSubmitting = true);
    final success = await Provider.of<AuthProvider>(context, listen: false).submitKYC(
      nic: _nicController.text.trim(),
      address: _addressController.text.trim(),
    );
    
    if (mounted) {
      setState(() => _isSubmitting = false);
      if (success) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('KYC Submitted! Our staff will verify soon.'), backgroundColor: AppTheme.primaryColor),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to submit. Try again.')));
      }
    }
  }
}
