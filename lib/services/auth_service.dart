import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../config.dart';
import 'api_service.dart' show AuthInterceptor;

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal() {
    _init();
  }

  static const _storage = FlutterSecureStorage();

  late final Dio _dio;

  void _init() {
    _dio = Dio(BaseOptions(
      baseUrl: AppConfig.baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ));
    _dio.interceptors.add(AuthInterceptor());
  }

  // ─── LOGIN ─────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> login(String email, String password) async {
    final r = await _dio.post('/auth/login', data: {
      'email': email,
      'password': password,
    });
    final data = r.data['data'];
    await _saveAuthData(data);
    return data['user'] as Map<String, dynamic>;
  }

  // ─── REGISTER ──────────────────────────────────────────────────────
  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    String? studentId,
  }) async {
    final r = await _dio.post('/auth/register', data: {
      'name': name,
      'email': email,
      'password': password,
      'password_confirmation': password,
      if (studentId != null && studentId.isNotEmpty) 'student_id': studentId,
    });
    final data = r.data['data'];
    await _saveAuthData(data);
    return data['user'] as Map<String, dynamic>;
  }

  // ─── GET CURRENT USER ──────────────────────────────────────────────
  Future<Map<String, dynamic>> getMe() async {
    final r = await _dio.get('/auth/me');
    final user = r.data['data'] as Map<String, dynamic>;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_data', jsonEncode(user));
    return user;
  }

  // ─── LOGOUT ────────────────────────────────────────────────────────
  Future<void> logout() async {
    try {
      await _dio.post('/auth/logout');
    } catch (_) {
      // Ignore API errors — always clear local state
    }
    await clearAuthData();
  }

  // ─── UPDATE PROFILE ────────────────────────────────────────────────
  Future<Map<String, dynamic>> updateProfile({String? name, String? studentId}) async {
    final r = await _dio.put('/auth/profile', data: {
      if (name != null) 'name': name,
      if (studentId != null) 'student_id': studentId,
    });
    final user = r.data['data'] as Map<String, dynamic>;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_data', jsonEncode(user));
    return user;
  }

  // ─── CACHED USER ───────────────────────────────────────────────────
  Future<Map<String, dynamic>?> getCachedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString('user_data');
    return json != null ? jsonDecode(json) as Map<String, dynamic> : null;
  }

  // ─── HELPERS ───────────────────────────────────────────────────────
  Future<void> _saveAuthData(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    final token = data['token'] as String;
    await prefs.setString('auth_token', token);
    await prefs.setString('user_data', jsonEncode(data['user']));
    await _storage.write(key: 'auth_token', value: token);
  }

  Future<void> clearAuthData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('user_data');
    await _storage.delete(key: 'auth_token');
  }
}