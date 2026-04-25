import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  // Added robust logic to determine the appropriate environment URL
  // 10.0.2.2 is for Android emulator localhost, 127.0.0.1 for desktop/web.
  // Add a production URL here for deployment.
  static String get baseUrl {
    const String prodUrl = 'https://your-production-url.com/api'; // Replace when deploying
    
    if (const bool.fromEnvironment('dart.vm.product')) {
      return prodUrl; // Running in production
    } else {
      // Local development
       if (identical(0, 0.0)) {
          return 'http://localhost:5000/api'; // Web
       }
       return 'http://localhost:5000/api'; // Windows / iOS / Desktop
      // For Android Emulator use: return 'http://10.0.2.2:5000/api';
    }
  }

  static String get serverUrl => baseUrl.replaceFirst('/api', '');

  static String getFileUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http')) return path;
    return '$serverUrl$path';
  }

  String? _token;

  set token(String? val) => _token = val;

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    if (_token != null) 'Authorization': 'Bearer $_token',
  };

  Future<http.Response> post(String endpoint, Map<String, dynamic> data) async {
    return await http.post(
      Uri.parse('$baseUrl$endpoint'),
      headers: _headers,
      body: jsonEncode(data),
    ).timeout(const Duration(seconds: 10));
  }

  Future<http.Response> get(String endpoint) async {
    return await http.get(
      Uri.parse('$baseUrl$endpoint'),
      headers: _headers,
    ).timeout(const Duration(seconds: 10));
  }

  Future<http.Response> put(String endpoint, Map<String, dynamic> data) async {
    return await http.put(
      Uri.parse('$baseUrl$endpoint'),
      headers: _headers,
      body: jsonEncode(data),
    ).timeout(const Duration(seconds: 10));
  }

  Future<http.Response> delete(String endpoint) async {
    return await http.delete(
      Uri.parse('$baseUrl$endpoint'),
      headers: _headers,
    ).timeout(const Duration(seconds: 10));
  }

  Future<String?> uploadFile(String filePath) async {
    try {
      var request = http.MultipartRequest('POST', Uri.parse('$baseUrl/auth/upload'));
      request.files.add(await http.MultipartFile.fromPath('file', filePath));
      
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['url'];
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}
