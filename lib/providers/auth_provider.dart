import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final _storage = const FlutterSecureStorage();
  final _localAuth = LocalAuthentication();
  
  bool _isAuthenticated = false;
  String? _userRole;
  String? _userName;
  String? _userId;
  String? _userEmail;
  String? _userPhone;
  String? _userAddress;
  String? _userNic;
  String? _userDob;
  String? _branchCode;
  String? _branchName;
  String? _kycStatus;
  String? _bankName;
  String? _bankBranch;
  String? _accountNumber;
  String? _accountName;
  String? _relationship;
  String? _profileImagePath;
  DateTime? _createdAt;
  bool _isDarkMode = false;
  String _languageCode = 'en'; 
  bool _isPushEnabled = true;
  bool _isBiometricEnabled = false;
  bool _isAutoWithdrawalEnabled = false;
  bool _mustChangePassword = false;

  bool get isDarkMode => _isDarkMode;
  String get languageCode => _languageCode;
  bool get isPushEnabled => _isPushEnabled;
  bool get isBiometricEnabled => _isBiometricEnabled;
  bool get isAutoWithdrawalEnabled => _isAutoWithdrawalEnabled;
  bool get mustChangePassword => _mustChangePassword;
  ApiService get apiService => _apiService;

  bool get isAuthenticated => _isAuthenticated;
  String? get userRole => _userRole;
  String? get role => _userRole; // Alias for UI consistency
  String? get userName => _userName;
  String? get userId => _userId;
  String? get userEmail => _userEmail;
  String? get branchCode => _branchCode;
  String? get kycStatus => _kycStatus;
  String? get userPhone => _userPhone;
  String? get userAddress => _userAddress;
  String? get userNic => _userNic;
  String? get userDob => _userDob;
  String? get bankName => _bankName;
  String? get bankBranch => _bankBranch;
  String? get accountNumber => _accountNumber;
  String? get accountName => _accountName;
  String? get relationship => _relationship;
  String? get profileImagePath => _profileImagePath;
  DateTime? get createdAt => _createdAt;
  String? get branchName => _branchName;

  Map<String, dynamic>? get user => _isAuthenticated ? {
    'id': _userId,
    'name': _userName,
    'role': _userRole,
    'email': _userEmail,
    'phone': _userPhone,
    'address': _userAddress,
    'branchCode': _branchCode,
    'kycStatus': _kycStatus,
    'selfieUrl': _profileImagePath,
    'branch': { 'name': _branchName }
  } : null;

  // Login with specific error handling for PENDING accounts
  Future<String?> login(String userId, String password, {bool rememberMe = false}) async {
    try {
      final response = await _apiService.post('/auth/login', {
        'userId': userId.trim(), 
        'password': password.trim()
      });

      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200) {
        _isAuthenticated = true;
        _userRole = data['role'].toString().trim().toUpperCase();
        _userName = data['name'];
        _userEmail = data['email'];
        _userId = data['user_id'];
        _branchCode = data['branch_code'];
        _kycStatus = data['kyc_status'];
        _mustChangePassword = data['must_change_password'] ?? false;
        _apiService.token = data['token'];
        
        // Save credentials for biometric login
        await _storage.write(key: 'userId', value: userId.trim());
        await _storage.write(key: 'password', value: password.trim());
        
        notifyListeners();
        fetchProfile(); // Load extra details
        await loadSettings(); 
        return null; // Success
      } else {
        return data['message'] ?? 'Login failed. Please check your credentials.';
      }
    } catch (e) {
      debugPrint('Login error: $e');
      if (e.toString().contains('TimeoutException')) {
        return 'Server unavailable (Timeout). Please try again later.';
      } else if (e.toString().contains('SocketException') || e.toString().contains('Connection refused')) {
        return 'Server is currently unreachable. Please check your connection or try again later.';
      }
      return 'Network error: ${e.toString()}';
    }
  }

  // User specifically requested NO AUTO LOGIN
  Future<bool> tryAutoLogin() async {
    return false; 
  }

  Future<String?> loginWithBiometric() async {
    try {
      final canAuthenticate = await _localAuth.canCheckBiometrics || await _localAuth.isDeviceSupported();
      if (!canAuthenticate) return 'Biometric authentication is not available on this device.';

      final didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Authenticate to access your NF Plantation account',
        options: const AuthenticationOptions(biometricOnly: true),
      );

      if (didAuthenticate) {
        final userId = await _storage.read(key: 'userId');
        final password = await _storage.read(key: 'password');
        if (userId != null && password != null) {
          return await login(userId, password);
        }
        return 'No saved credentials found. Please login manually once.';
      }
      return 'Biometric authentication failed.';
    } catch (e) {
      debugPrint('Biometric error: $e');
      return 'Biometric error: $e';
    }
  }

  // --- Registration & OTP ---

  Future<bool> sendOTP(String target, {String type = 'EMAIL'}) async {
    try {
      final payload = type == 'EMAIL' 
          ? {'email': target, 'type': 'EMAIL'} 
          : {'phone': target, 'type': 'PHONE'};
      final response = await _apiService.post('/auth/send-otp', payload);
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getBranches() async {
    try {
      final response = await _apiService.get('/auth/branches');
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((b) => b as Map<String, dynamic>).toList();
      }
    } catch (e) {
      debugPrint('Error fetching branches: $e');
    }
    return [];
  }

  Future<bool> verifyEmailOTP(String email, String otp) async {
    try {
      final response = await _apiService.post('/auth/verify-otp', {'email': email, 'otp': otp, 'type': 'EMAIL'});
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  Future<bool> verifyPhoneOTP(String phone, String otp) async {
    try {
      final response = await _apiService.post('/auth/verify-otp', {'phone': phone, 'otp': otp, 'type': 'PHONE'});
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  Future<Map<String, dynamic>?> getReferralStats() async {
    try {
      final response = await _apiService.get('/auth/referral-stats');
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint('Error fetching referral stats: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>> fullRegister({
    required String name,
    String? email,
    String? phone,
    String? nic,
    String? dob,
    String? address,
    String? accName,
    String? bankName,
    String? branchName,
    String? accNumber,
    required String branchCode,
    String? nicFrontPath,
    String? nicBackPath,
    String? selfiePath,
    String? bankBookPath,
    String? referralCode, 
    String? occupation,
    String? monthlyIncome,
    String? gender,
    String? emergencyContactName,
    String? emergencyContactPhone,
    String? otp,
    String? phoneOtp,
    bool isStaffMode = false,
    bool isDraft = false,
    String role = 'CUSTOMER',
    String? id,
  }) async {
    try {
      final endpoint = isStaffMode ? '/auth/register-any' : '/auth/register';
      final body = {
        'id': id,
        'name': name,
        'isDraft': isDraft,
        'email': email,
        'branchCode': branchCode,
        'nicNumber': nic,
        'phone': phone,
        'role': role, 
        'dob': dob,
        'address': address,
        'nicFrontUrl': nicFrontPath,
        'nicBackUrl': nicBackPath,
        'selfieUrl': selfiePath,
        'bankBookUrl': bankBookPath,
        'occupation': occupation,
        'monthlyIncome': monthlyIncome,
        'gender': gender,
        'emergencyContactName': emergencyContactName,
        'emergencyContactPhone': emergencyContactPhone,
        'bankDetails': {
          'accName': accName,
          'bankName': bankName,
          'branchName': branchName,
          'accNumber': accNumber
        },
        'referralCode': referralCode
      };

      if (!isStaffMode && !isDraft) {
        body['otp'] = otp;
        body['phoneOtp'] = phoneOtp;
      }

      final response = await _apiService.post(endpoint, body);
      final data = jsonDecode(response.body);
      if (response.statusCode == 201 || response.statusCode == 200) {
        return {'success': true, 'userId': data['userId']};
      }
      return {'success': false, 'message': data['message'] ?? 'Registration failed'};
    } catch (e) {
      return {'success': false, 'message': 'Connection error'};
    }
  }

  Future<Map<String, dynamic>> registerSpecificRole({
    required String name,
    required String email,
    required String role,
    required String branchCode,
    String? phone,
    String? nic,
  }) async {
    try {
      final response = await _apiService.post('/auth/register-any', {
        'name': name,
        'email': email,
        'role': role.toUpperCase(),
        'branchCode': branchCode,
        'phone': phone,
        'nicNumber': nic,
      });
      final data = jsonDecode(response.body);
      if (response.statusCode == 201) {
        return {'success': true, 'userId': data['userId']};
      }
      return {'success': false, 'message': data['message'] ?? 'Creation failed'};
    } catch (e) {
      return {'success': false, 'message': 'Connection error'};
    }
  }

  Future<String?> publicRegister({
    required String name,
    required String email,
    required String password,
    required String branchCode,
    required String nic,
    required String phone,
    required String otp,
  }) async {
    try {
      final response = await _apiService.post('/auth/register', {
        'name': name,
        'email': email,
        'branchCode': branchCode,
        'nicNumber': nic,
        'phone': phone,
        'otp': otp,
      });
      final data = jsonDecode(response.body);
      if (response.statusCode == 201) return null;
      return data['message'] ?? 'Registration failed';
    } catch (e) {
      return 'Connection error';
    }
  }

  Future<String?> staffRegisterCustomer({
    required String name,
    required String email,
    required String password,
    required String branchCode,
    required String nic,
    required String phone,
  }) async {
    try {
      final response = await _apiService.post('/auth/register-any', {
        'name': name,
        'email': email,
        'role': 'CUSTOMER',
        'branchCode': branchCode,
        'nicNumber': nic,
        'phone': phone,
      });
      final data = jsonDecode(response.body);
      if (response.statusCode == 201) return null;
      return data['message'] ?? 'Registration failed';
    } catch (e) {
      return 'Connection error';
    }
  }

  // --- Management (Staff/Admin) ---

  Future<Map<String, dynamic>?> fetchStaffStats() async {
    try {
      final response = await _apiService.get('/auth/staff-stats');
      if (response.statusCode == 200) return jsonDecode(response.body);
    } catch (e) {}
    return null;
  }

  Future<List<dynamic>> fetchAllCustomers() async {
    try {
      final response = await _apiService.get('/auth/customers');
      if (response.statusCode == 200) return jsonDecode(response.body);
    } catch (e) {}
    return [];
  }

  // --- Branch Manager Specific ---
  Future<bool> updateManagerUser(Map<String, dynamic> data) async {
    try {
      final res = await _apiService.put('/bm/user', data);
      return res.statusCode == 200;
    } catch (e) { return false; }
  }

  Future<bool> deleteManagerUser(String userId) async {
    try {
      final res = await _apiService.delete('/bm/user?userId=$userId');
      return res.statusCode == 200;
    } catch (e) { return false; }
  }

  Future<bool> sendBranchBroadcast({required String title, required String message, String priority = 'NORMAL'}) async {
    try {
      final res = await _apiService.post('/bm/broadcast', {
        'title': title,
        'message': message,
        'priority': priority
      });
      return res.statusCode == 200;
    } catch (e) { return false; }
  }

  Future<bool> approveUser(String targetId, String status) async {
    try {
      final res = await _apiService.post('/auth/approve-user', {'targetUserId': targetId, 'status': status});
      return res.statusCode == 200;
    } catch (e) { return false; }
  }

  Future<bool> verifyKYC(String targetId, String status) async {
    try {
      final res = await _apiService.post('/auth/verify-kyc', {'targetUserId': targetId, 'status': status});
      return res.statusCode == 200;
    } catch (e) { return false; }
  }

  Future<bool> submitKYC({required String nic, required String address}) async {
    try {
      final res = await _apiService.post('/auth/kyc', {'nicNumber': nic, 'address': address});
      if (res.statusCode == 200) {
        await fetchProfile();
        return true;
      }
    } catch (e) {}
    return false;
  }

  // --- Profile & UI ---

  Future<void> fetchProfile() async {
    try {
      final response = await _apiService.get('/auth/profile');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _userName = data['name'];
        _userEmail = data['email'];
        _userPhone = data['phone'];
        _userAddress = data['address'];
        _kycStatus = data['kycStatus'];
        _userNic = data['nicNumber'];
        _userDob = data['dob'];
        _bankName = data['bankName'];
        _bankBranch = data['bankBranch'];
        _accountNumber = data['accountNumber'];
        _accountName = data['accountName'];
        _relationship = data['relationship'];
        _profileImagePath = data['selfieUrl'];
        _branchName = data['branch']?['name'];
        if (data['createdAt'] != null) _createdAt = DateTime.tryParse(data['createdAt']);
        notifyListeners();
      }
    } catch (e) {}
  }

  Future<String?> updateProfile({String? name, String? phone, String? address, String? email}) async {
    try {
      final response = await _apiService.put('/auth/profile', {
        'name': name,
        'phone': phone,
        'address': address,
        'email': email,
      });
      
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        await fetchProfile();
        return null; // Success
      }
      return data['message'] ?? 'Failed to update profile';
    } catch (e) {
      return 'Connection error: ${e.toString()}';
    }
  }

  Future<String?> changePassword(String currentPassword, String newPassword) async {
    try {
      final response = await _apiService.post('/auth/change-password', {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      });
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) return null;
      return data['message'] ?? 'Failed to change password';
    } catch (e) {
      return 'Connection error';
    }
  }

  Future<void> saveBankDetails({
    required String nic,
    required String dob,
    required String bankName,
    required String bankBranch,
    required String accountNumber,
    required String accountName, // Added
    required String relationship,
  }) async {
    // Local update for immediate UI feedback, usually followed by an API call in a real app
    _userNic = nic;
    _userDob = dob;
    _bankName = bankName;
    _bankBranch = bankBranch;
    _accountNumber = accountNumber;
    _accountName = accountName; // Added
    _relationship = relationship;
    notifyListeners();
  }

  Future<void> setProfileImage(String path) async {
    _profileImagePath = path;
    notifyListeners();
  }

  void logout() {
    _isAuthenticated = false;
    _userRole = null;
    _apiService.token = null;
    notifyListeners();
  }

  // --- Staff Operations ---
  Future<List<dynamic>> getStaffCustomers() async {
    try {
      final response = await _apiService.get('/staff/customers');
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint('Error getting staff customers: $e');
    }
    return [];
  }

  Future<List<dynamic>> fetchStaffDrafts() async {
    try {
      final res = await _apiService.get('/staff/customers?status=DRAFT');
      if (res.statusCode == 200) {
        return jsonDecode(res.body);
      }
    } catch (e) {
      debugPrint('Error fetching drafts: $e');
    }
    return [];
  }

  Future<String?> updateCustomerKYCStatus(String customerId, String status) async {
    try {
      final response = await _apiService.put('/staff/customers/$customerId/kyc', {'status': status});
      if (response.statusCode == 200) return null;
      final data = jsonDecode(response.body);
      return data['message'] ?? 'Failed to update KYC';
    } catch (e) {
      return 'Connection error';
    }
  }

  Future<String?> createStaffInvestment({
    required String userId,
    required String planId,
    required double amount,
    String? paymentMethod,
    String? reference,
    Map<String, dynamic>? bankDetails
  }) async {
    try {
      final response = await _apiService.post('/staff/invest', {
        'userId': userId,
        'planId': planId,
        'amount': amount,
        'paymentMethod': paymentMethod,
        'reference': reference,
        'bankDetails': bankDetails
      });
      if (response.statusCode == 201) return null;
      final data = jsonDecode(response.body);
      return data['message'] ?? 'Failed to create investment';
    } catch (e) {
      debugPrint('Error creating staff investment: $e');
      return 'Connection error';
    }
  }

  // --- Settings & Preferences ---

  Future<void> loadSettings() async {
    final dark = await _storage.read(key: 'dark_mode');
    final lang = await _storage.read(key: 'language');
    final push = await _storage.read(key: 'push_enabled');

    final bio = await _storage.read(key: 'biometric_enabled');
    final autoW = await _storage.read(key: 'auto_withdrawal_enabled');

    _isDarkMode = dark == 'true';
    _isBiometricEnabled = bio == 'true';
    _isAutoWithdrawalEnabled = autoW == 'true';
    _languageCode = lang ?? 'en';
    _isPushEnabled = push != 'false';
    notifyListeners();
  }

  Future<void> toggleDarkMode(bool value) async {
    _isDarkMode = value;
    await _storage.write(key: 'dark_mode', value: value.toString());
    notifyListeners();
  }

  Future<void> setLanguage(String code) async {
    _languageCode = code;
    await _storage.write(key: 'language', value: code);
    notifyListeners();
  }

  Future<void> toggleBiometric(bool value) async {
    _isBiometricEnabled = value;
    await _storage.write(key: 'biometric_enabled', value: value.toString());
    notifyListeners();
  }

  Future<void> toggleAutoWithdrawal(bool value) async {
    _isAutoWithdrawalEnabled = value;
    await _storage.write(key: 'auto_withdrawal_enabled', value: value.toString());
    notifyListeners();
  }

  Future<void> togglePush(bool value) async {
    _isPushEnabled = value;
    await _storage.write(key: 'push_enabled', value: value.toString());
    notifyListeners();
  }

  // --- Expense Claims ---

  Future<bool> submitExpenseClaim({
    required String type,
    required double amount,
    required String description,
    String? receiptUrl,
  }) async {
    try {
      final res = await _apiService.post('/expenses', {
        'type': type,
        'amount': amount,
        'description': description,
        'receiptUrl': receiptUrl,
      });
      return res.statusCode == 201;
    } catch (e) {
      debugPrint('Error submit expense: $e');
      return false;
    }
  }

  Future<List<dynamic>> fetchMyExpenseClaims() async {
    try {
      final res = await _apiService.get('/expenses/my-claims');
      if (res.statusCode == 200) {
        return jsonDecode(res.body);
      }
    } catch (e) {
      debugPrint('Error fetch my expenses: $e');
    }
    return [];
  }

  Future<Map<String, dynamic>?> adminFetchStats() async {
    try {
      final res = await _apiService.get('/admin/stats');
      if (res.statusCode == 200) {
        return jsonDecode(res.body);
      }
    } catch (e) {}
    return null;
  }

  Future<List<dynamic>> adminFetchTransactions() async {
    try {
      final res = await _apiService.get('/admin/transactions');
      if (res.statusCode == 200) {
        return jsonDecode(res.body);
      }
    } catch (e) {}
    return [];
  }

  Future<bool> adminUpdateTransactionStatus(String id, String status) async {
    try {
      final res = await _apiService.post('/admin/transaction-status', {
        'transactionId': id,
        'status': status,
      });
      return res.statusCode == 200;
    } catch (e) {}
    return false;
  }

  Future<List<dynamic>> adminFetchStaffPerformance() async {
    try {
      final res = await _apiService.get('/admin/staff-performance');
      if (res.statusCode == 200) {
        return jsonDecode(res.body);
      }
    } catch (e) {}
    return [];
  }

  Future<bool> adminCreateAnnouncement(String title, String message, String priority) async {
    try {
      final res = await _apiService.post('/admin/create-announcement', {
        'title': title,
        'message': message,
        'priority': priority,
      });
      return res.statusCode == 201;
    } catch (e) {}
    return false;
  }

  Future<List<dynamic>> fetchAnnouncements() async {
    try {
      final res = await _apiService.get('/admin/list-announcements');
      if (res.statusCode == 200) {
        return jsonDecode(res.body);
      }
    } catch (e) {}
    return [];
  }

  Future<Map<String, dynamic>?> fetchStaffPerformance() async {
    try {
      final res = await _apiService.get('/staff/performance');
      if (res.statusCode == 200) {
        return jsonDecode(res.body);
      }
    } catch (e) {}
    return null;
  }
  Future<Map<String, dynamic>?> fetchBranchManagerStats() async {
    try {
      final res = await _apiService.get('/branch-manager/dashboard');
      if (res.statusCode == 200) {
        return jsonDecode(res.body);
      }
    } catch (e) {}
    return null;
  }

  Future<List<dynamic>> fetchBranchManagerStaff() async {
    try {
      final res = await _apiService.get('/branch-manager/staff');
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) {}
    return [];
  }

  Future<List<dynamic>> fetchBranchManagerCustomers() async {
    try {
      final res = await _apiService.get('/branch-manager/customers');
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) {}
    return [];
  }

  Future<List<dynamic>> fetchBranchLeaves() async {
    try {
      final res = await _apiService.get('/leaves/branch-requests');
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) {}
    return [];
  }

  Future<bool> updateLeaveStatus(String id, String status) async {
    try {
      final res = await _apiService.put('/leaves/$id/status', {'status': status});
      return res.statusCode == 200;
    } catch (e) {}
    return false;
  }

  Future<bool> requestLeave(DateTime start, DateTime end, String reason) async {
    try {
      final res = await _apiService.post('/leaves/request', {
        'startDate': start.toIso8601String(),
        'endDate': end.toIso8601String(),
        'reason': reason,
      });
      return res.statusCode == 201;
    } catch (e) {}
    return false;
  }

  Future<List<dynamic>> fetchMyLeaves() async {
    try {
      final res = await _apiService.get('/leaves/my-requests');
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) {}
    return [];
  }

  Future<List<dynamic>> fetchPendingExpenses() async {
    try {
      final res = await _apiService.get('/expenses/pending');
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) {
      debugPrint('Error fetch pending expenses: $e');
    }
    return [];
  }

  Future<bool> updateExpenseStatus(String claimId, String status) async {
    try {
      final res = await _apiService.post('/expenses/process', {
        'claimId': claimId,
        'status': status,
      });
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('Error update expense status: $e');
    }
    return false;
  }

  // --- Support Tickets ---
  Future<bool> createSupportTicket(String subject, String message) async {
    try {
      final res = await _apiService.post('/auth/support-ticket', {
        'subject': subject,
        'message': message,
      });
      return res.statusCode == 201;
    } catch (e) {
      return false;
    }
  }

  Future<List<dynamic>> fetchSupportTickets() async {
    try {
      final res = await _apiService.get('/auth/support-tickets');
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (e) {}
    return [];
  }
}
