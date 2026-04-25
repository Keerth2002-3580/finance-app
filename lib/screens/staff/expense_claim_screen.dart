import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../../providers/auth_provider.dart';
import '../../utils/theme.dart';
import '../../services/api_service.dart';

class ExpenseClaimScreen extends StatefulWidget {
  const ExpenseClaimScreen({super.key});

  @override
  State<ExpenseClaimScreen> createState() => _ExpenseClaimScreenState();
}

class _ExpenseClaimScreenState extends State<ExpenseClaimScreen> {
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _selectedType = 'PETROL';
  String? _receiptPath;
  bool _isLoading = false;
  List<dynamic> _claims = [];

  @override
  void initState() {
    super.initState();
    _loadClaims();
  }

  Future<void> _loadClaims() async {
    final claims = await Provider.of<AuthProvider>(context, listen: false).fetchMyExpenseClaims();
    if (mounted) {
      setState(() => _claims = claims);
    }
  }

  Future<void> _pickReceipt() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result != null && result.files.single.path != null) {
      setState(() => _receiptPath = result.files.single.path);
    }
  }

  Future<void> _submit() async {
    if (_amountController.text.isEmpty || _descriptionController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill all fields')));
      return;
    }

    setState(() => _isLoading = true);
    
    String? receiptUrl;
    if (_receiptPath != null) {
      receiptUrl = await ApiService().uploadFile(_receiptPath!);
    }

    final success = await Provider.of<AuthProvider>(context, listen: false).submitExpenseClaim(
      type: _selectedType,
      amount: double.parse(_amountController.text),
      description: _descriptionController.text,
      receiptUrl: receiptUrl,
    );

    if (mounted) {
      setState(() => _isLoading = false);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Expense claim submitted!'), backgroundColor: Colors.green));
        _amountController.clear();
        _descriptionController.clear();
        setState(() => _receiptPath = null);
        _loadClaims();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Submission failed'), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text('Expense Claims', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.black),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildClaimForm(),
            const SizedBox(height: 32),
            Text('Recent Claims', style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            _buildClaimsList(),
          ],
        ),
      ),
    );
  }

  Widget _buildClaimForm() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('New Claim', style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
          const SizedBox(height: 20),
          _buildTypeDropdown(),
          const SizedBox(height: 16),
          _buildTextField('Amount (Rs)', _amountController, isNumber: true),
          const SizedBox(height: 16),
          _buildTextField('Description', _descriptionController, maxLines: 2),
          const SizedBox(height: 20),
          _buildReceiptPicker(),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
              child: _isLoading 
                ? const CircularProgressIndicator(color: Colors.white)
                : Text('Submit Claim', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeDropdown() {
    return DropdownButtonFormField<String>(
      value: _selectedType,
      decoration: InputDecoration(
        labelText: 'Expense Type',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: Colors.white,
      ),
      items: ['PETROL', 'FOOD', 'TRAVEL', 'OTHER']
          .map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
      onChanged: (val) => setState(() => _selectedType = val!),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {bool isNumber = false, int maxLines = 1}) {
    return TextField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: Colors.white,
      ),
    );
  }

  Widget _buildReceiptPicker() {
    return InkWell(
      onTap: _pickReceipt,
      child: Container(
        height: 120,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid),
        ),
        child: _receiptPath != null 
          ? ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(File(_receiptPath!), fit: BoxFit.cover, width: double.infinity),
            )
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.add_a_photo_outlined, color: Colors.grey, size: 32),
                const SizedBox(height: 8),
                Text('Add Receipt Photo', style: GoogleFonts.outfit(color: Colors.grey)),
              ],
            ),
      ),
    );
  }

  Widget _buildClaimsList() {
    if (_claims.isEmpty) {
      return const Center(child: Padding(
        padding: EdgeInsets.all(32.0),
        child: Text('No claims found'),
      ));
    }
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _claims.length,
      itemBuilder: (context, index) {
        final c = _claims[index];
        final isApproved = c['status'] == 'APPROVED';
        final isRejected = c['status'] == 'REJECTED';
        
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.borderColor),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: (isApproved ? Colors.green : (isRejected ? Colors.red : Colors.orange)).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isApproved ? Icons.check_circle_outline : (isRejected ? Icons.cancel_outlined : Icons.pending_outlined),
                  color: isApproved ? Colors.green : (isRejected ? Colors.red : Colors.orange),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c['type'], style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(c['description'], style: const TextStyle(fontSize: 12, color: Colors.grey), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Rs. ${c['amount']}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                  Text(c['status'], style: TextStyle(
                    fontSize: 10, 
                    fontWeight: FontWeight.bold,
                    color: isApproved ? Colors.green : (isRejected ? Colors.red : Colors.orange)
                  )),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
