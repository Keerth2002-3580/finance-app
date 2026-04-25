import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import '../../providers/wallet_provider.dart';
import '../../utils/theme.dart';

class AddCashModal extends StatefulWidget {
  const AddCashModal({super.key});

  @override
  State<AddCashModal> createState() => _AddCashModalState();
}

class _AddCashModalState extends State<AddCashModal> {
  int _selectedMethod = 0; // 0 = Bank Transfer, 1 = Card, 2 = Gateway
  PlatformFile? _proofFile;

  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _bankNameController = TextEditingController();
  final TextEditingController _accNameController = TextEditingController();
  final TextEditingController _refController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  bool _isLoading = false; // Added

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

  void _submit() async {
    if (_amountController.text.isEmpty || _proofFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter amount and upload proof'), backgroundColor: Colors.red),
      );
      return;
    }
    
    setState(() => _isLoading = true);
    
    final amount = double.tryParse(_amountController.text) ?? 0;
    final success = await Provider.of<WalletProvider>(context, listen: false)
        .requestAddCash(amount, 'Bank Transfer');

    if (mounted) {
      setState(() => _isLoading = false);
      if (success) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Deposit request submitted. Status: Pending.'), backgroundColor: Colors.green),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to submit request. Please try again.'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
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
              Text('Add Cash', style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.bold)),
              IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
            ],
          ),
          const SizedBox(height: 16),
          // Method selection
          Row(
            children: [
              _buildMethodChip('Bank Transfer', 0, true),
              const SizedBox(width: 8),
              _buildMethodChip('Card / Gateway', 1, false),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildCompanyBankDetails(),
                  const SizedBox(height: 24),
                  const Text('Deposit Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 16),
                  _buildTextField('Transfer Amount', _amountController, isNumber: true),
                  const SizedBox(height: 12),
                  _buildTextField('Transfer Date (YYYY-MM-DD)', _dateController),
                  const SizedBox(height: 12),
                  _buildTextField('Sender Bank Name', _bankNameController),
                  const SizedBox(height: 12),
                  _buildTextField('Sender Account Name', _accNameController),
                  const SizedBox(height: 12),
                  _buildTextField('Reference Number', _refController),
                  const SizedBox(height: 12),
                  _buildTextField('Optional Note', _noteController),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppTheme.borderColor),
                      borderRadius: BorderRadius.circular(16),
                      color: AppTheme.surfaceLight,
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.upload_file_rounded, size: 32, color: Colors.blue),
                        const SizedBox(height: 8),
                        Text(
                          _proofFile == null ? 'Upload PDF or Payment Proof' : _proofFile!.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: _pickFile,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppTheme.primaryColor,
                            elevation: 0,
                            side: const BorderSide(color: AppTheme.borderColor),
                          ),
                          child: const Text('Select File'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: _isLoading 
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Submit Request', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                  ),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildMethodChip(String label, int index, bool active) {
    bool isSelected = _selectedMethod == index;
    return Expanded(
      child: GestureDetector(
        onTap: active 
          ? () => setState(() => _selectedMethod = index) 
          : () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Get Well Soon'), behavior: SnackBarBehavior.floating),
            ),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.primaryColor : (active ? Colors.white : Colors.grey.shade50),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isSelected ? AppTheme.primaryColor : AppTheme.borderColor),
            boxShadow: [
              if (isSelected || !active) BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2))
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : (active ? AppTheme.textPrimary : Colors.grey.shade400),
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  Widget _buildCompanyBankDetails() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryColor.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Transfer to:', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
          const SizedBox(height: 8),
          _detailRow('Bank Name', 'First Bank of Finance'),
          _detailRow('Account Name', 'NF Plantation Pvt Ltd'),
          _detailRow('Account Number', '0492830021'),
          _detailRow('Branch', 'Main HQ Branch'),
          _detailRow('Reference', 'Include your user ID'),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13))),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
        ],
      ),
    );
  }

  Widget _buildTextField(String hint, TextEditingController controller, {bool isNumber = false}) {
    return TextField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.borderColor)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.borderColor)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.primaryColor)),
      ),
    );
  }
}
