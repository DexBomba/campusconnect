// lib/core/constants/api_constants.dart
class ApiConstants {
  ApiConstants._();

  // ── Change this to your machine's local IP when running on a real device ──
  static const String baseUrl =
      'https://campusconnect-api-k7s2.onrender.com/api/v1'; // Android emulator

  // Student endpoints
  static const String students = '/students';
  static String student(int id) => '/students/$id';

  // Auth endpoints (from Module 14)
  static const String login = '/login';
  static const String logout = '/logout';
  static const String me = '/user';

  // Pagination
  static const int defaultPerPage = 10;
}
