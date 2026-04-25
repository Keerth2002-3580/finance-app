import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../../providers/auth_provider.dart';
import '../../providers/wallet_provider.dart';
import '../../utils/theme.dart';
import '../../services/api_service.dart';
import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:signature/signature.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path_pkg;

class RegistrationScreen extends StatefulWidget {
  final bool isStaffMode;
  final Map<String, dynamic>? initialData;
  const RegistrationScreen({super.key, this.isStaffMode = false, this.initialData});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  int _currentStep = 0;
  bool _isLoading = false;
  bool _isReviewing = false;
  bool _isConfirmed = false;
  
  // Error messages
  String? _nicError;
  String? _phoneError;
  String? _emergencyPhoneError;
  String? _accNumError;

  // Step 1: Personal Details
  final _nameController = TextEditingController();
  final _nicController = TextEditingController();
  final _dobController = TextEditingController();
  String? _selectedGender;
  final _referralController = TextEditingController(); 
  
  // New details
  final _occupationController = TextEditingController();
  String? _incomeRange;
  final _emergencyNameController = TextEditingController();
  final _emergencyPhoneController = TextEditingController();

  // Step 2: Contact & Address
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController(); 
  final _addressController = TextEditingController();
  String? _selectedProvince;
  String? _selectedDistrict;

  // Step 3: Security Verification (OTP)
  final _emailOtpController = TextEditingController();
  final _phoneOtpController = TextEditingController();
  bool _emailVerified = false;
  bool _phoneVerified = false;
  bool _emailOtpSent = false;
  bool _phoneOtpSent = false;

  // Step 4: Application & Banking
  String? _selectedBranchCode;
  final _bankNameController = TextEditingController();
  final _branchNameController = TextEditingController();
  final _accNameController = TextEditingController();
  final _accNumController = TextEditingController();

  // Step 5: Upload Documents
  String? _nicFrontPath;
  String? _nicBackPath;
  String? _bankBookPath;
  String? _selfiePath;
  
  // Step 5.5: Digital Signature
  final SignatureController _signatureController = SignatureController(
    penStrokeWidth: 3,
    penColor: Colors.black,
    exportBackgroundColor: Colors.white,
  );

  // Step 7 (Staff Mode): Plan
  String? _selectedPlanId;
  final _investmentAmountController = TextEditingController();
  String _selectedRole = 'CUSTOMER';

  List<Map<String, dynamic>> _branches = [];

  @override
  void initState() {
    super.initState();
    _loadBranches();
    if (widget.isStaffMode) {
      Provider.of<WalletProvider>(context, listen: false).fetchPlans();
    }
    
    if (widget.initialData != null) {
      final d = widget.initialData!;
      _nameController.text = d['name'] ?? '';
      _nicController.text = d['nicNumber'] ?? '';
      _phoneController.text = (d['phone'] != null && d['phone'].startsWith('+94')) 
          ? d['phone'].substring(3) 
          : (d['phone'] ?? '');
      _emailController.text = (d['email'] != null && d['email'].endsWith('@gmail.com'))
          ? d['email'].split('@').first
          : (d['email'] ?? '');
      _addressController.text = d['address'] ?? '';
      _selectedBranchCode = d['branch']?['code'] ?? d['branchCode'];
    }
  }

  Future<void> _loadBranches() async {
    final branches = await Provider.of<AuthProvider>(context, listen: false).getBranches();
    if (mounted) {
      setState(() {
        _branches = branches;
        if (_branches.isNotEmpty) {
          _selectedBranchCode = _branches.first['code'];
        }
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nicController.dispose();
    _dobController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _referralController.dispose(); 
    _emailOtpController.dispose();
    _phoneOtpController.dispose();
    _accNameController.dispose();
    _bankNameController.dispose();
    _branchNameController.dispose();
    _accNumController.dispose();
    _addressController.dispose();
    _signatureController.dispose();
    _occupationController.dispose();
    _emergencyNameController.dispose();
    _emergencyPhoneController.dispose();
    super.dispose();
  }

  void _showSnackBar(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppTheme.errorColor : AppTheme.successColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  bool _validatePersonalDetails() {
    setState(() {
      _nicError = null;
    });

    if (_nameController.text.isEmpty || _nicController.text.isEmpty || _dobController.text.isEmpty || _selectedGender == null || _occupationController.text.isEmpty || _incomeRange == null) {
      _showSnackBar("Please fill all personal and professional details", isError: true);
      return false;
    }

    // NIC Validation
    final nic = _nicController.text.trim();
    final nicRegex = RegExp(r'^(\d{9}[vVxX]|\d{12})$');
    if (!nicRegex.hasMatch(nic)) {
      setState(() {
        _nicError = "Invalid format. Must be 12 digits or 9 digits followed by V or X (e.g., 199012345678 or 901234567V)";
      });
      _showSnackBar("Invalid NIC format", isError: true);
      return false;
    }

    return true;
  }

  bool _validateEmergencyContact() {
    setState(() {
      _emergencyPhoneError = null;
    });

    if (_emergencyNameController.text.isEmpty || _emergencyPhoneController.text.isEmpty) {
      _showSnackBar("Please provide emergency contact details", isError: true);
      return false;
    }

    // Phone Validation
    final phone = _emergencyPhoneController.text.trim();
    final phoneRegex = RegExp(r'^07\d{8}$');
    if (!phoneRegex.hasMatch(phone)) {
      setState(() {
        _emergencyPhoneError = "Invalid format. Must be 10 digits starting with 07 (e.g., 0771234567)";
      });
      _showSnackBar("Invalid Emergency Phone format", isError: true);
      return false;
    }

    return true;
  }

  // --- Step 2: Contact & Address ---
  bool _validateContactAddress() {
    setState(() {
      _phoneError = null;
    });

    if (_emailController.text.isEmpty || _phoneController.text.isEmpty || _addressController.text.isEmpty || _selectedProvince == null || _selectedDistrict == null) {
      _showSnackBar("Please fill all contact & address details", isError: true);
      return false;
    }

    // Phone Validation
    final phone = _phoneController.text.trim();
    final phoneRegex = RegExp(r'^07\d{8}$');
    if (!phoneRegex.hasMatch(phone)) {
      setState(() {
        _phoneError = "Invalid format. Must be 10 digits starting with 07 (e.g., 0771234567)";
      });
      _showSnackBar("Invalid Phone format", isError: true);
      return false;
    }

    return true;
  }

  // --- Step 3: Security Verification ---
  bool _validateSecurityVerification() {
    if (!_emailVerified) {
      _showSnackBar("Email verification is mandatory", isError: true);
      return false;
    }
    return true;
  }

  // --- Step 4: Application & Banking ---
  bool _validateBankingDetails() {
    setState(() {
      _accNumError = null;
    });

    if (_selectedBranchCode == null || _bankNameController.text.isEmpty || _branchNameController.text.isEmpty || _accNameController.text.isEmpty || _accNumController.text.isEmpty) {
      _showSnackBar("Please fill all banking details", isError: true);
      return false;
    }

    // Account Number Validation (7-15 digits)
    final accNum = _accNumController.text.trim();
    final accRegex = RegExp(r'^\d{7,15}$');
    if (!accRegex.hasMatch(accNum)) {
      setState(() {
        _accNumError = "Invalid account number. Must be between 7 and 15 digits.";
      });
      _showSnackBar("Invalid Bank Account Number", isError: true);
      return false;
    }

    return true;
  }

  // --- Step 5: Upload Documents & Signature ---
  bool _validateDocuments() {
    if (_nicFrontPath == null || _nicBackPath == null || _bankBookPath == null || _selfiePath == null) {
      _showSnackBar("Please upload all required documents", isError: true);
      return false;
    }
    if (_signatureController.isEmpty) {
      _showSnackBar("Digital signature is required", isError: true);
      return false;
    }
    return true;
  }

  // --- Step 7: Plan Selection (Staff Only) ---
  bool _validatePlan() {
    if (_selectedPlanId == null || _investmentAmountController.text.isEmpty) {
      _showSnackBar("Please select plan and amount", isError: true);
      return false;
    }
    return true;
  }

  void _nextStep() {
    FocusScope.of(context).unfocus();
    bool canProceed = false;
    switch (_currentStep) {
      case 0: canProceed = _validatePersonalDetails(); break;
      case 1: canProceed = _validateEmergencyContact(); break;
      case 2: canProceed = _validateContactAddress(); break;
      case 3: canProceed = _validateSecurityVerification(); break;
      case 4: canProceed = _validateBankingDetails(); break;
      case 5: canProceed = _validateDocuments(); break;
      case 6: canProceed = _validatePlan(); break;
    }

    if (canProceed) {
      final totalSteps = widget.isStaffMode ? 6 : 5;
      if (_currentStep == totalSteps) {
        if (!_isReviewing) {
          setState(() => _isReviewing = true);
        } else if (!_isConfirmed) {
          _showConfirmationDialog();
        }
      } else {
        setState(() => _currentStep++);
      }
    }
  }

  void _showConfirmationDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Confirm Submission", style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        content: Text("Are you sure all details are correct? Once submitted, you cannot change them until approved.", style: GoogleFonts.outfit()),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text("Cancel", style: GoogleFonts.outfit(color: Colors.grey))),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _submitRegistration();
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981)),
            child: Text("Yes, Submit", style: GoogleFonts.outfit(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _previousStep() {
    if (_isReviewing) {
      setState(() => _isReviewing = false);
      return;
    }
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _pickDocument(String type) async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
    );
    if (result != null && result.files.single.path != null) {
      setState(() {
        if (type == 'nic_front') _nicFrontPath = result.files.single.path;
        if (type == 'nic_back') _nicBackPath = result.files.single.path;
        if (type == 'selfie') _selfiePath = result.files.single.path;
        if (type == 'bank_book') _bankBookPath = result.files.single.path;
      });
    }
  }

  Future<void> _submitRegistration() async {
    setState(() => _isLoading = true);
    
    String? nicFrontUrl, nicBackUrl, selfieUrl, bankBookUrl;

    try {
      if (_nicFrontPath != null) nicFrontUrl = await ApiService().uploadFile(_nicFrontPath!);
      if (_nicBackPath != null) nicBackUrl = await ApiService().uploadFile(_nicBackPath!);
      if (_bankBookPath != null) bankBookUrl = await ApiService().uploadFile(_bankBookPath!);
      if (_selfiePath != null) selfieUrl = await ApiService().uploadFile(_selfiePath!);
      
      if (!_signatureController.isEmpty) {
        final sigImage = await _signatureController.toPngBytes();
        if (sigImage != null) {
          final tempDir = await getTemporaryDirectory();
          final file = File('${tempDir.path}/signature_${DateTime.now().millisecondsSinceEpoch}.png');
          await file.writeAsBytes(sigImage);
          await ApiService().uploadFile(file.path);
        }
      }
    } catch (e) {
      _showSnackBar("Error uploading documents: $e", isError: true);
      setState(() => _isLoading = false);
      return;
    }

    final fullEmail = "${_emailController.text.trim()}@gmail.com";
    final result = await Provider.of<AuthProvider>(context, listen: false).fullRegister(
      name: _nameController.text,
      email: fullEmail,
      phone: _phoneController.text.trim(),
      nic: _nicController.text,
      dob: _dobController.text,
      address: "${_addressController.text}, ${_selectedDistrict}, ${_selectedProvince}",
      accName: _accNameController.text,
      bankName: _bankNameController.text,
      branchName: _branchNameController.text,
      accNumber: _accNumController.text,
      branchCode: _selectedBranchCode ?? 'NG01', 
      nicFrontPath: nicFrontUrl,
      nicBackPath: nicBackUrl,
      selfiePath: selfieUrl,
      bankBookPath: bankBookUrl,
      referralCode: _referralController.text.isEmpty ? null : _referralController.text,
      occupation: _occupationController.text,
      monthlyIncome: _incomeRange,
      gender: _selectedGender,
      emergencyContactName: _emergencyNameController.text,
      emergencyContactPhone: _emergencyPhoneController.text,
      otp: _emailOtpController.text,
      phoneOtp: _phoneOtpController.text.isEmpty ? null : _phoneOtpController.text,
      isStaffMode: widget.isStaffMode,
      role: _selectedRole,
    );

    if (!result['success']) {
      if (mounted) setState(() => _isLoading = false);
      _showSnackBar(result['message'], isError: true);
      return;
    }

    if (widget.isStaffMode) {
      final userId = result['userId'];
      final wallet = Provider.of<WalletProvider>(context, listen: false);
      final invResult = await wallet.staffCreateInvestment(
        userId: userId,
        planId: _selectedPlanId!,
        amount: double.parse(_investmentAmountController.text),
      );
      if (mounted) setState(() => _isLoading = false);
      if (invResult['success']) {
        _showSnackBar("Customer registered and Investment created successfully!");
        if (mounted) Navigator.pop(context);
      } else {
        _showSnackBar("Customer registered, but failed to create initial investment: ${invResult['message']}", isError: true);
        if (mounted) Navigator.pop(context);
      }
    } else {
      if (mounted) setState(() => _isLoading = false);
      _showSnackBar("Registration submitted! Awaiting Admin approval.");
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _saveAsDraft() async {
    if (_nameController.text.isEmpty) {
      _showSnackBar("Please enter at least the Customer Name to save a draft", isError: true);
      return;
    }

    setState(() => _isLoading = true);
    final auth = Provider.of<AuthProvider>(context, listen: false);

    final fullEmail = _emailController.text.isNotEmpty ? "${_emailController.text.trim()}@gmail.com" : null;

    final result = await auth.fullRegister(
      id: widget.initialData?['id'], 
      name: _nameController.text,
      email: fullEmail,
      phone: _phoneController.text.isNotEmpty ? _phoneController.text.trim() : null,
      nic: _nicController.text,
      dob: _dobController.text,
      address: _addressController.text,
      branchCode: _selectedBranchCode ?? 'NG01',
      isStaffMode: true,
      isDraft: true,
    );

    if (mounted) setState(() => _isLoading = false);
    if (result['success']) {
      _showSnackBar("Draft saved successfully!");
      if (mounted) Navigator.pop(context);
    } else {
      _showSnackBar(result['message'], isError: true);
    }
  }

  Widget _buildTextField(String label, TextEditingController controller, {bool isNumber = false, bool isEmail = false, bool isObscure = false, int maxLines = 1, String? prefixText, Widget? prefixIcon, Widget? suffixIcon, String? suffixText, int? maxLength, String? hintText, String? errorText, Function(String)? onChanged}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF374151))),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            obscureText: isObscure,
            maxLines: maxLines,
            maxLength: maxLength,
            onChanged: onChanged,
            keyboardType: isNumber ? TextInputType.number : (isEmail ? TextInputType.emailAddress : TextInputType.text),
            style: GoogleFonts.outfit(fontSize: 15, color: const Color(0xFF1F2937)),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: GoogleFonts.outfit(color: Colors.grey.shade400, fontSize: 14),
              counterText: "",
              prefixText: prefixText,
              prefixStyle: GoogleFonts.outfit(color: const Color(0xFF10B981), fontWeight: FontWeight.bold, fontSize: 15),
              prefixIcon: prefixIcon,
              suffixIcon: suffixIcon,
              suffixText: suffixText,
              suffixStyle: GoogleFonts.outfit(color: Colors.grey.shade500, fontSize: 13),
              errorText: errorText,
              errorStyle: const TextStyle(color: Colors.red, fontSize: 11),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200, width: 1.5)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF10B981), width: 1.5)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepHeader(String title, IconData icon, String subtitle) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: const Color(0xFF10B981).withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: const Color(0xFF10B981), size: 24),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold, color: const Color(0xFF111827))),
              Text(subtitle, style: GoogleFonts.outfit(fontSize: 14, color: Colors.grey.shade600)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPersonalDetails() {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final myRole = auth.userRole?.toUpperCase() ?? '';

    List<String> availableRoles = ['CUSTOMER'];
    if (myRole == 'ADMIN' || myRole == 'GENERAL_MANAGER') {
      availableRoles = ['CUSTOMER', 'STAFF', 'ASSISTANT_BRANCH_MANAGER', 'BRANCH_MANAGER', 'REGIONAL_MANAGER', 'ZONAL_MANAGER', 'GENERAL_MANAGER'];
    } else if (myRole == 'ZONAL_MANAGER') {
      availableRoles = ['CUSTOMER', 'STAFF', 'ASSISTANT_BRANCH_MANAGER', 'BRANCH_MANAGER', 'REGIONAL_MANAGER'];
    } else if (myRole == 'REGIONAL_MANAGER') {
      availableRoles = ['CUSTOMER', 'STAFF', 'ASSISTANT_BRANCH_MANAGER', 'BRANCH_MANAGER'];
    } else if (myRole == 'BRANCH_MANAGER' || myRole == 'ASSISTANT_BRANCH_MANAGER') {
      availableRoles = ['CUSTOMER', 'STAFF'];
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildStepHeader("Personal Details", Icons.person_outline, "Tell us about yourself"),
        if (widget.isStaffMode) ...[
          const SizedBox(height: 24),
          Text("Target Role", style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF374151))),
          const SizedBox(height: 8),
          _buildDropdown(
            hint: "Select Role", 
            value: _selectedRole, 
            items: availableRoles, 
            onChanged: (val) => setState(() => _selectedRole = val ?? 'CUSTOMER')
          ),
        ],
        const SizedBox(height: 24),
        _buildTextField("Full Name", _nameController, hintText: "Enter your full name"),
        _buildTextField("NIC / Passport Number", _nicController, hintText: "e.g. 199012345678", errorText: _nicError, onChanged: (v) => setState(() => _nicError = null)),
        Text("Date of Birth", style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF374151))),
        const SizedBox(height: 8),
        _buildDatePicker(),
        const SizedBox(height: 20),
        Text("Gender", style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF374151))),
        const SizedBox(height: 8),
        _buildDropdown(hint: "Select Gender", value: _selectedGender, items: ["Male", "Female", "Other"], onChanged: (val) => setState(() => _selectedGender = val)),
        const SizedBox(height: 20),
        _buildTextField("Occupation", _occupationController, hintText: "e.g. Software Engineer"),
        Text("Monthly Income Range", style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF374151))),
        const SizedBox(height: 8),
        _buildDropdown(hint: "Select Income Range", value: _incomeRange, items: ["Below 50,000", "50,000 - 100,000", "100,000 - 250,000", "Above 250,000"], onChanged: (val) => setState(() => _incomeRange = val)),
        const SizedBox(height: 20),
        _buildTextField("Referral Code (Optional)", _referralController, hintText: "Enter code if any"),
        const SizedBox(height: 12),
        Center(
          child: TextButton(
            onPressed: () {
              if (widget.isStaffMode) {
                Navigator.pop(context);
              } else {
                // If we came from GuidelinesScreen via pushReplacement,pop won't work correctly
                // To safely get back to LoginScreen from anywhere in the signup flow:
                Navigator.of(context).popUntil((route) => route.isFirst);
              }
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.isStaffMode ? "Back to Dashboard" : "Already have an account? ",
                  style: GoogleFonts.outfit(color: Colors.grey.shade600, fontSize: 14),
                ),
                if (!widget.isStaffMode)
                  Text(
                    "Login",
                    style: GoogleFonts.outfit(
                      color: const Color(0xFF10B981),
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmergencyContact() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildStepHeader("Emergency Contact", Icons.emergency_outlined, "Who should we contact in emergency?"),
        const SizedBox(height: 24),
        _buildTextField("Contact Name", _emergencyNameController, hintText: "Enter relative/friend name"),
        _buildTextField("Phone Number", _emergencyPhoneController, isNumber: true, maxLength: 10, hintText: "0771234567", errorText: _emergencyPhoneError, onChanged: (v) => setState(() => _emergencyPhoneError = null)),
      ],
    );
  }

  Widget _buildContactAddress() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildStepHeader("Contact & Address", Icons.contact_mail_outlined, "How can we reach you?"),
        const SizedBox(height: 24),
        _buildTextField("Email Address", _emailController, isEmail: true, hintText: "username", suffixText: "@gmail.com", onChanged: (v) => setState(() { _emailVerified = false; _emailOtpSent = false; })),
        _buildTextField("Phone Number", _phoneController, isNumber: true, maxLength: 10, hintText: "0771234567", errorText: _phoneError, onChanged: (v) => setState(() { _phoneError = null; _phoneVerified = false; _phoneOtpSent = false; })),
        _buildTextField("Permanent Address", _addressController, hintText: "House No, Street Name, City"),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Text("Province", style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF374151))),
                   const SizedBox(height: 8),
                   _buildDropdown(hint: "Select Province", value: _selectedProvince, items: ["Central", "Eastern", "North Central", "Northern", "North Western", "Sabaragamuwa", "Southern", "Uva", "Western"], onChanged: (val) => setState(() => _selectedProvince = val)),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   Text("District", style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF374151))),
                   const SizedBox(height: 8),
                   _buildDropdown(hint: "Select District", value: _selectedDistrict, items: ["Ampara", "Anuradhapura", "Badulla", "Batticaloa", "Colombo", "Galle", "Gampaha", "Hambantota", "Jaffna", "Kalutara", "Kandy", "Kegalle", "Kilinochchi", "Kurunegala", "Mannar", "Matale", "Matara", "Moneragala", "Mullaitivu", "Nuwara Eliya", "Polonnaruwa", "Puttalam", "Ratnapura", "Trincomalee", "Vavuniya"], onChanged: (val) => setState(() => _selectedDistrict = val)),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSecurityVerification() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildStepHeader("Security Verification", Icons.security_outlined, "Verify your identity"),
        const SizedBox(height: 24),
        _buildVerificationCard(title: "Email Address", value: "${_emailController.text.trim()}@gmail.com", icon: Icons.email_outlined, isVerified: _emailVerified, otpSent: _emailOtpSent, otpController: _emailOtpController, onSend: _handleEmailOtpSend, onVerify: _handleEmailOtpVerify),
        const SizedBox(height: 20),
        _buildVerificationCard(title: "Phone Number (Optional)", value: "+94 ${_phoneController.text}", icon: Icons.phone_outlined, isVerified: _phoneVerified, otpSent: _phoneOtpSent, otpController: _phoneOtpController, onSend: _handlePhoneOtpSend, onVerify: _handlePhoneOtpVerify),
      ],
    );
  }

  Widget _buildApplicationBanking() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildStepHeader("Application & Banking", Icons.account_balance_outlined, "Select branch and bank details"),
        const SizedBox(height: 24),
        Text("Select Branch", style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF374151))),
        const SizedBox(height: 8),
        _buildBranchDropdown(),
        const SizedBox(height: 20),
        _buildTextField("Bank Name", _bankNameController, hintText: "e.g. Bank of Ceylon"),
        _buildTextField("Branch Name", _branchNameController, hintText: "e.g. Colombo Fort"),
        _buildTextField("Account Holder Name", _accNameController, hintText: "Name as in bank book"),
        _buildTextField("Account Number", _accNumController, isNumber: true, hintText: "Enter digits only", errorText: _accNumError, onChanged: (v) => setState(() => _accNumError = null)),
      ],
    );
  }

  Widget _buildUploadDocuments() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildStepHeader("Upload Documents", Icons.cloud_upload_outlined, "NIC and Bank Proof"),
        const SizedBox(height: 24),
        _buildUploadButton("NIC Front Side", _nicFrontPath, 'nic_front'),
        _buildUploadButton("NIC Back Side", _nicBackPath, 'nic_back'),
        _buildUploadButton("Bank Passbook / Statement", _bankBookPath, 'bank_book'),
        _buildUploadButton("Applicant Photo (Selfie)", _selfiePath, 'selfie'),
        const SizedBox(height: 12),
        Text("Digital Signature", style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.bold, color: const Color(0xFF374151))),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300, width: 2), borderRadius: BorderRadius.circular(12)),
          child: Column(
            children: [
              Signature(controller: _signatureController, height: 150, backgroundColor: Colors.white),
              Container(
                decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: const BorderRadius.vertical(bottom: Radius.circular(10))),
                child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [TextButton.icon(onPressed: () => _signatureController.clear(), icon: const Icon(Icons.refresh, color: Colors.orange, size: 18), label: Text("Re-sign", style: GoogleFonts.outfit(color: Colors.orange, fontWeight: FontWeight.bold)))]),
              )
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPlanSelection() {
    final wallet = Provider.of<WalletProvider>(context);
    final plans = wallet.plans;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildStepHeader("Investment Plan", Icons.auto_graph_outlined, "Enroll customer in a plan"),
        const SizedBox(height: 24),
        _buildDropdown(hint: "Choose Plan", value: _selectedPlanId, items: plans.map((p) => {"id": p['id'].toString(), "label": "${p['name']} (${p['monthlyReturn']}%)"}).toList(), onChanged: (val) => setState(() => _selectedPlanId = val), isCustom: true),
        const SizedBox(height: 20),
        _buildTextField("Initial Investment (Rs)", _investmentAmountController, isNumber: true, hintText: "e.g. 100000"),
      ],
    );
  }

  Widget _buildDropdown({required String hint, required String? value, required List items, required Function(String?) onChanged, bool isCustom = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200, width: 1.5)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          hint: Text(hint),
          items: items.map((item) {
            String val = isCustom ? item['id'] : item.toString();
            String label = isCustom ? item['label'] : item.toString();
            return DropdownMenuItem<String>(value: val, child: Text(label));
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildBranchDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200, width: 1.5)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedBranchCode,
          isExpanded: true,
          hint: const Text("Choose nearby branch"),
          items: _branches.map((b) => DropdownMenuItem(value: b['code'].toString(), child: Text("${b['name']} (${b['code']})"))).toList(),
          onChanged: (val) => setState(() => _selectedBranchCode = val),
        ),
      ),
    );
  }

  Widget _buildDatePicker() {
    return InkWell(
      onTap: () => _showCupertinoDatePicker(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200, width: 1.5)),
        child: Row(
          children: [
            Icon(Icons.calendar_month_outlined, color: Colors.grey.shade400, size: 20),
            const SizedBox(width: 12),
            Text(_dobController.text.isEmpty ? "Select birth date" : _dobController.text, style: GoogleFonts.outfit(fontSize: 15, color: _dobController.text.isEmpty ? Colors.grey.shade500 : const Color(0xFF1F2937))),
            const Spacer(),
            const Icon(Icons.arrow_drop_down, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  void _showCupertinoDatePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Container(
        height: 320,
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("Select Birthday", style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18)),
                TextButton(onPressed: () => Navigator.pop(context), child: Text("Done", style: GoogleFonts.outfit(color: const Color(0xFF10B981), fontWeight: FontWeight.bold)))
              ],
            ),
            Expanded(
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.date,
                initialDateTime: DateTime(2000),
                maximumDate: DateTime.now(),
                onDateTimeChanged: (picked) => setState(() => _dobController.text = "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUploadButton(String label, String? currentPath, String key) {
    bool isUploaded = currentPath != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () => _pickDocument(key),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: isUploaded ? Colors.green.shade50 : Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: isUploaded ? Colors.green : Colors.grey.shade200)),
          child: Row(
            children: [
              Icon(isUploaded ? Icons.check_circle : Icons.upload_file, color: isUploaded ? Colors.green : Colors.grey),
              const SizedBox(width: 12),
              Text(label, style: GoogleFonts.outfit(fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVerificationCard({required String title, required String value, required IconData icon, required bool isVerified, required bool otpSent, required TextEditingController otpController, required VoidCallback onSend, required VoidCallback onVerify}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: isVerified ? Colors.green.shade50 : Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: isVerified ? Colors.green : Colors.grey.shade200)),
      child: Column(
        children: [
          Row(
            children: [
              Icon(icon, color: isVerified ? Colors.green : Colors.grey),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)), Text(value, style: const TextStyle(fontWeight: FontWeight.bold))])),
              if (isVerified) const Icon(Icons.verified, color: Colors.green),
            ],
          ),
          if (!isVerified) ...[
            const SizedBox(height: 12),
            if (!otpSent)
              ElevatedButton(
                onPressed: onSend,
                child: const Text("Send OTP"),
              )
            else
              Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: otpController,
                          decoration: const InputDecoration(hintText: "Enter OTP"),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: onVerify,
                        child: const Text("Verify"),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: onSend,
                    child: Text(
                      "Didn't receive code? Resend",
                      style: GoogleFonts.outfit(
                        color: const Color(0xFF10B981),
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
          ]
        ],
      ),
    );
  }

  Widget _buildNextStepsInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
           Text("Next Steps", style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.blue.shade900)),
           const SizedBox(height: 8),
           _buildInfoRow(Icons.check_circle_outline, "Manager will review documents"),
           _buildInfoRow(Icons.email_outlined, "Email notification on approval"),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [Icon(icon, size: 16, color: Colors.blue), const SizedBox(width: 8), Expanded(child: Text(text, style: TextStyle(color: Colors.blue.shade900, fontSize: 13)))]));
  }

  Future<void> _handleEmailOtpSend() async {
    setState(() => _isLoading = true);
    final fullEmail = "${_emailController.text.trim()}@gmail.com";
    final sent = await Provider.of<AuthProvider>(context, listen: false).sendOTP(fullEmail);
    setState(() { _isLoading = false; _emailOtpSent = sent; _showSnackBar(sent ? "OTP sent to $fullEmail" : "Failed to send Email OTP", isError: !sent); });
  }

  Future<void> _handleEmailOtpVerify() async {
    setState(() => _isLoading = true);
    final fullEmail = "${_emailController.text.trim()}@gmail.com";
    final verified = await Provider.of<AuthProvider>(context, listen: false).verifyEmailOTP(fullEmail, _emailOtpController.text);
    setState(() { _isLoading = false; _emailVerified = verified; if (!verified) _showSnackBar("Invalid Email OTP", isError: true); });
  }

  Future<void> _handlePhoneOtpSend() async {
    setState(() => _isLoading = true);
    final phoneNum = "+94${_phoneController.text.trim()}";
    final sent = await Provider.of<AuthProvider>(context, listen: false).sendOTP(phoneNum, type: 'PHONE');
    setState(() { _isLoading = false; _phoneOtpSent = sent; _showSnackBar(sent ? "OTP sent through SMS" : "Failed to send Phone OTP", isError: !sent); });
  }

  Future<void> _handlePhoneOtpVerify() async {
    setState(() => _isLoading = true);
    final phoneNum = "+94${_phoneController.text.trim()}";
    final verified = await Provider.of<AuthProvider>(context, listen: false).verifyPhoneOTP(phoneNum, _phoneOtpController.text);
    setState(() { _isLoading = false; _phoneVerified = verified; if (!verified) _showSnackBar("Invalid Phone OTP", isError: true); });
  }

  Widget _buildCurrentStepWidget() {
    switch (_currentStep) {
      case 0: return _buildPersonalDetails();
      case 1: return _buildEmergencyContact();
      case 2: return _buildContactAddress();
      case 3: return _buildSecurityVerification();
      case 4: return _buildApplicationBanking();
      case 5: return _buildUploadDocuments();
      case 6: return _buildPlanSelection();
      default: return Container();
    }
  }

  Widget _buildReviewStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header
        Container(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.description_outlined, color: Color(0xFF10B981), size: 28),
                  const SizedBox(width: 12),
                  Text("Review Application", style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF111827))),
                ],
              ),
              const SizedBox(height: 8),
              Text("Please confirm your details before submission", style: GoogleFonts.outfit(fontSize: 14, color: Colors.grey.shade600)),
            ],
          ),
        ),
        
        const SizedBox(height: 10),

        // Section: Customer Identity & Professional
        _buildReviewSection("CUSTOMER IDENTITY", Icons.person_outline, [
          _buildReviewRow("FULL NAME", _nameController.text),
          _buildReviewRow("NIC / NUMBER", _nicController.text),
          _buildReviewRow("GENDER", _selectedGender ?? "N/A"),
          _buildReviewRow("DATE OF BIRTH", _dobController.text),
          _buildReviewRow("MOBILE NUMBER", "+94 ${_phoneController.text}", isVerified: _phoneVerified),
          _buildReviewRow("EMAIL ADDRESS", "${_emailController.text}@gmail.com", isVerified: _emailVerified),
          _buildReviewRow("OCCUPATION", _occupationController.text),
          _buildReviewRow("MONTHLY INCOME", _incomeRange ?? "N/A"),
        ], onEdit: () => setState(() { _isReviewing = false; _currentStep = 0; })),

        const SizedBox(height: 24),

        // Section: Emergency Contact
        _buildReviewSection("EMERGENCY CONTACT", Icons.emergency_outlined, [
          _buildReviewRow("CONTACT NAME", _emergencyNameController.text),
          _buildReviewRow("CONTACT PHONE", "+94 ${_emergencyPhoneController.text}"),
        ], onEdit: () => setState(() { _isReviewing = false; _currentStep = 1; })),

        const SizedBox(height: 24),

        // Section: Residencial Information
        _buildReviewSection("RESIDENCIAL INFORMATION", Icons.home_outlined, [
          _buildReviewRow("PERMANENT ADDRESS", _addressController.text),
          _buildReviewRow("DISTRICT", _selectedDistrict ?? "N/A"),
          _buildReviewRow("PROVINCE", _selectedProvince ?? "N/A"),
        ], onEdit: () => setState(() { _isReviewing = false; _currentStep = 2; })),

        const SizedBox(height: 24),

        // Section: Financial Details
        _buildReviewSection("FINANCIAL DETAILS", Icons.account_balance_outlined, [
          _buildReviewRow("BANK NAME", _bankNameController.text),
          _buildReviewRow("BRANCH", _branchNameController.text),
          _buildReviewRow("ACCOUNT HOLDER", _accNameController.text),
          _buildReviewRow("ACCOUNT NUMBER", _accNumController.text, isBold: true),
          _buildReviewRow("PREFERRED BRANCH", _branches.firstWhere((b) => b['code'] == _selectedBranchCode, orElse: () => {'name': 'Default'})['name'], isSuccess: true),
        ], onEdit: () => setState(() { _isReviewing = false; _currentStep = 4; })),

        const SizedBox(height: 24),

        // Section: Authentication & Documents
        _buildReviewSection("AUTHENTICATION & DOCUMENTS", Icons.cloud_done_outlined, [
          _buildDocumentReviewRow(),
          const SizedBox(height: 20),
          _buildSignaturePreview(),
        ], onEdit: () => setState(() { _isReviewing = false; _currentStep = 4; })),

        const SizedBox(height: 24),

        // Applicant Declaration
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF10B981).withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF10B981).withOpacity(0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("APPLICANT DECLARATION", style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF10B981))),
              const SizedBox(height: 8),
              Text(
                "I hereby declare that the details furnished above are true and correct to the best of my knowledge and belief and I undertake to inform you of any changes therein immediately. In case any of the above information is found to be false or untrue or misleading or misrepresenting, I am aware that I may be held liable for it.",
                style: GoogleFonts.outfit(fontSize: 11, color: Colors.grey.shade700, height: 1.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildReviewSection(String title, IconData icon, List<Widget> children, {VoidCallback? onEdit}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 15, offset: const Offset(0, 5)),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 4, height: 20,
                    decoration: BoxDecoration(color: const Color(0xFF10B981), borderRadius: BorderRadius.circular(2)),
                  ),
                  const SizedBox(width: 12),
                  Text(title, style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF111827))),
                ],
              ),
              if (onEdit != null)
                TextButton(
                  onPressed: onEdit,
                  style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(50, 30)),
                  child: Text("EDIT DETAILS", style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFF10B981))),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 20,
            runSpacing: 20,
            children: children,
          ),
        ],
      ),
    );
  }

  Widget _buildReviewRow(String label, String value, {bool isVerified = false, bool isBold = false, bool isSuccess = false}) {
    return SizedBox(
      width: 140, // Fixed width for grid appearance
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: GoogleFonts.outfit(fontSize: 9, fontWeight: FontWeight.w600, color: Colors.grey.shade500, letterSpacing: 0.5)),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  value,
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: isBold ? FontWeight.w900 : FontWeight.bold,
                    color: isSuccess ? const Color(0xFF10B981) : const Color(0xFF1F2937),
                  ),
                ),
              ),
              if (isVerified)
                const Icon(Icons.verified, color: Color(0xFF10B981), size: 14),
            ],
          ),
          if (isVerified)
            Text("VERIFIED", style: GoogleFonts.outfit(fontSize: 8, fontWeight: FontWeight.bold, color: const Color(0xFF10B981))),
        ],
      ),
    );
  }

  Widget _buildDocumentReviewRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
             _docThumb("NIC FRONT", _nicFrontPath),
             const SizedBox(width: 10),
             _docThumb("NIC BACK", _nicBackPath),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
             _docThumb("BANK PROOF", _bankBookPath),
             const SizedBox(width: 10),
             _docThumb("APPLICANT PHOTO", _selfiePath),
          ],
        ),
      ],
    );
  }

  Widget _docThumb(String label, String? path) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 100,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              image: path != null 
                ? DecorationImage(
                    image: (path.startsWith('http') 
                      ? NetworkImage(path) 
                      : FileImage(File(path))) as ImageProvider, 
                    fit: BoxFit.cover
                  ) 
                : null,
            ),
            child: path == null ? const Center(child: Icon(Icons.error_outline, color: Colors.grey)) : null,
          ),
          const SizedBox(height: 4),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(color: Colors.grey.shade700, borderRadius: BorderRadius.circular(4)),
            child: Center(child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold))),
          ),
        ],
      ),
    );
  }

  Widget _buildSignaturePreview() {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 180,
            decoration: BoxDecoration(
              color: const Color(0xFFF9FDF9),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF10B981).withOpacity(0.1), width: 1),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text("DIGITAL ACKNOWLEDGMENT", style: GoogleFonts.outfit(fontSize: 10, color: Colors.grey.shade400, letterSpacing: 1)),
                  const SizedBox(height: 20),
                  // Signature display would ideally be here
                   const Icon(Icons.gesture, size: 80, color: Colors.grey),
                  const SizedBox(height: 20),
                  Text("ELECTRONICALLY SIGNED", style: GoogleFonts.outfit(fontSize: 8, color: Colors.grey.shade400)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FDF9),
      body: SafeArea(
        child: Column(
          children: [
            if (!_isReviewing)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Row(
                  children: List.generate(widget.isStaffMode ? 6 : 5, (index) {
                    bool isActive = index <= _currentStep;
                    return Expanded(child: Container(margin: const EdgeInsets.symmetric(horizontal: 2), height: 4, decoration: BoxDecoration(color: isActive ? Colors.green : Colors.grey.shade300, borderRadius: BorderRadius.circular(2))));
                  }),
                ),
              )
            else
              _buildReviewToolbar(),
            Expanded(child: SingleChildScrollView(padding: const EdgeInsets.symmetric(horizontal: 24), child: _isReviewing ? _buildReviewStep() : _buildCurrentStepWidget())),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                   if (widget.isStaffMode && !_isReviewing) ...[
                     SizedBox(
                       width: double.infinity,
                       child: TextButton.icon(
                         onPressed: _isLoading ? null : _saveAsDraft,
                         icon: const Icon(Icons.drive_file_rename_outline_rounded, size: 18),
                         label: const Text("SAVE AS DRAFT"),
                         style: TextButton.styleFrom(
                           foregroundColor: Colors.orange,
                           padding: const EdgeInsets.symmetric(vertical: 12),
                         ),
                       ),
                     ),
                     const SizedBox(height: 12),
                   ],
                   Row(
                    children: [
                      if (_currentStep > 0 || _isReviewing) 
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _isLoading ? null : _previousStep, 
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: Text("BACK", style: GoogleFonts.outfit(fontWeight: FontWeight.bold, letterSpacing: 1, color: Colors.grey.shade600))
                          )
                        ),
                      if (_currentStep > 0 || _isReviewing) const SizedBox(width: 16),
                      Expanded(
                        flex: 2, 
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : (_isReviewing ? _submitRegistration : _nextStep), 
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF10B981),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 0,
                          ),
                          child: _isLoading 
                            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                            : Text(
                                _isReviewing ? "Complete & Submit" : (_currentStep == (widget.isStaffMode ? 5 : 4) ? "Review Application" : "Continue"), 
                                style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.5)
                              )
                        )
                      ),
                    ],
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildReviewToolbar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 10),
      decoration: const BoxDecoration(
        color: Color(0xFF10B981),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(0)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text("Online Application", style: GoogleFonts.outfit(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          Row(
            children: List.generate(5, (index) => Container(
              margin: const EdgeInsets.only(left: 8),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
              child: const Icon(Icons.check, color: Colors.white, size: 12),
            )),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: const Icon(Icons.description, color: Color(0xFF10B981), size: 16),
          )
        ],
      ),
    );
  }
}
