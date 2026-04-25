import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class WalletProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  double _balance = 0.0;
  List<dynamic> _transactions = [];
  List<dynamic> _plans = [];
  List<dynamic> _investments = [];
  List<dynamic> _promos = [];
  bool _isLoading = false;
  Timer? _refreshTimer;
  bool _isPolling = false;

  double get balance => _balance;
  List<dynamic> get transactions => _transactions;
  List<dynamic> get plans => _plans;
  List<dynamic> get investments => _investments;
  List<dynamic> get promos => _promos;
  bool get isLoading => _isLoading;

  // --- Dashboard Logic ---
  double get totalInvested => _investments
      .where((inv) => inv['status'] == 'ADMIN_APPROVED')
      .fold(0.0, (sum, inv) => sum + double.parse(inv['amount'].toString()));

  double get pendingInvestmentsAmount => _investments
      .where((inv) => inv['status'] != 'ADMIN_APPROVED' && inv['status'] != 'REJECTED' && inv['status'] != 'COMPLETED')
      .fold(0.0, (sum, inv) => sum + double.parse(inv['amount'].toString()));

  int get activePlansCount => _investments.where((inv) => inv['status'] == 'ADMIN_APPROVED').length;
  int get pendingApprovalsCount => _investments.where((inv) => inv['status'] != 'ADMIN_APPROVED' && inv['status'] != 'REJECTED').length;

  void startPolling() {
    if (_isPolling) return;
    _isPolling = true;
    _refreshTimer = Timer.periodic(const Duration(seconds: 15), (timer) {
      refreshDashboardData();
    });
  }

  void stopPolling() {
    _isPolling = false;
    _refreshTimer?.cancel();
  }

  Future<void> refreshDashboardData() async {
    try {
      await Future.wait([
        fetchWalletData(silent: true),
        fetchTransactions(silent: true),
        fetchMyInvestments(silent: true),
        fetchPromos(silent: true),
      ]);
    } catch (e) {
      debugPrint('Polling error: $e');
    }
  }

  Future<void> fetchWalletData({bool silent = false}) async {
    if (!silent) { _isLoading = true; notifyListeners(); }
    try {
      final res = await _apiService.get('/wallet/balance');
      if (res.statusCode == 200) {
        _balance = double.parse(jsonDecode(res.body)['balance'].toString());
        notifyListeners();
      }
    } catch (e) {} finally { if (!silent) { _isLoading = false; notifyListeners(); } }
  }

  Future<void> fetchTransactions({bool silent = false}) async {
    try {
      final res = await _apiService.get('/wallet/transactions');
      if (res.statusCode == 200) {
        _transactions = jsonDecode(res.body);
        notifyListeners();
      }
    } catch (e) {}
  }

  Future<void> fetchInvestmentPlans() async {
    try {
      final res = await _apiService.get('/investment/plans');
      if (res.statusCode == 200) {
        _plans = jsonDecode(res.body);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error fetching plans: $e');
    }
  }

  Future<void> fetchPlans() => fetchInvestmentPlans();

  Future<Map<String, dynamic>> staffCreateInvestment({
    required String userId,
    required String planId,
    required double amount,
    String? paymentMethod,
    String? reference,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await _apiService.post('/investment/staff-create', {
        'userId': userId,
        'planId': planId,
        'amount': amount,
        'paymentMethod': paymentMethod ?? 'CASH',
        'reference': reference ?? 'Staff Onboarding',
      });
      _isLoading = false;
      notifyListeners();
      
      final data = jsonDecode(response.body);
      return {
        'success': response.statusCode == 201,
        'message': data['message'] ?? (response.statusCode == 201 ? 'Success' : 'Unknown error')
      };
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<void> fetchMyInvestments({bool silent = false}) async {
    try {
      final res = await _apiService.get('/investment/my-investments');
      if (res.statusCode == 200) {
        _investments = jsonDecode(res.body);
        notifyListeners();
      }
    } catch (e) {}
  }

  Future<void> fetchPromos({bool silent = false}) async {
    try {
      final res = await _apiService.get('/promos');
      if (res.statusCode == 200) {
        _promos = jsonDecode(res.body);
        notifyListeners();
      }
    } catch (e) {}
  }

  Future<bool> activateInvestment(String planId, double amount, 
    {String fundingMethod = 'WALLET', Map<String, dynamic>? bankDetails}) async {
    try {
      final res = await _apiService.post('/investment/activate', {
        'planId': planId,
        'amount': amount,
        'fundingMethod': fundingMethod,
        'bankDetails': bankDetails,
      });
      if (res.statusCode == 201) {
        await fetchWalletData();
        await fetchMyInvestments();
        return true;
      }
    } catch (e) {}
    return false;
  }

  // Admin/Staff - Update Investment Status
  Future<bool> updateInvestmentStatus(String invId, String status) async {
    try {
      final res = await _apiService.post('/investment/update-status', {
        'investmentId': invId,
        'status': status,
      });
      return res.statusCode == 200;
    } catch (e) {}
    return false;
  }

  Future<bool> requestAddCash(double amount, String method) async {
    try {
      final res = await _apiService.post('/wallet/add-request', {
        'amount': amount,
        'paymentMethod': method,
      });
      if (res.statusCode == 201) {
        await fetchWalletData();
        await fetchTransactions();
        return true;
      }
    } catch (e) {}
    return false;
  }

  Future<bool> requestWithdrawal(double amount, String method) async {
    try {
      final res = await _apiService.post('/wallet/withdraw-request', {
        'amount': amount,
        'paymentMethod': method,
      });
      if (res.statusCode == 201) {
        await fetchWalletData();
        await fetchTransactions();
        return true;
      }
    } catch (e) {}
    return false;
  }

  Future<bool> createInvestmentPlan({
    required String name,
    required String description,
    required String duration,
    required double monthlyReturn,
    required double minInvestment,
    required String riskLevel,
  }) async {
    try {
      final res = await _apiService.post('/investment/plans', {
        'name': name,
        'description': description,
        'duration': duration,
        'monthlyReturn': monthlyReturn,
        'minInvestment': minInvestment,
        'riskLevel': riskLevel,
      });
      if (res.statusCode == 201) {
        await fetchInvestmentPlans();
        return true;
      }
    } catch (e) {}
    return false;
  }

  Future<List<dynamic>> adminGetAllInvestments() async {
    try {
      final res = await _apiService.get('/investment/all');
      if (res.statusCode == 200) {
        return jsonDecode(res.body);
      }
    } catch (e) {}
    return [];
  }

  Future<bool> adminUpdateInvestmentStatus(String id, String status) async {
    try {
      final res = await _apiService.post('/investment/update-status', {
        'investmentId': id,
        'status': status,
      });
      return res.statusCode == 200;
    } catch (e) {}
    return false;
  }

  Future<bool> deletePromo(String id) async {
    try {
      final res = await _apiService.delete('/promos/$id');
      if (res.statusCode == 200) {
        await fetchPromos();
        return true;
      }
    } catch (e) {}
    return false;
  }
}
