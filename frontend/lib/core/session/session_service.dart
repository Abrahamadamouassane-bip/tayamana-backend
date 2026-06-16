import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class SessionService {
  SessionService._();

  static const _keyToken        = 'access_token';
  static const _keyRefreshToken = 'refresh_token';
  static const _keyUser         = 'user';

  static String?             _token;
  static String?             _refreshToken;
  static Map<String, dynamic>? _user;

  static String?              get token        => _token;
  static String?              get refreshToken => _refreshToken;
  static Map<String, dynamic>? get user        => _user;
  static String?              get role         => _user?['role'] as String?;
  static int?                 get userId       => _user?['id'] as int?;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token        = prefs.getString(_keyToken);
    _refreshToken = prefs.getString(_keyRefreshToken);
    final raw     = prefs.getString(_keyUser);
    if (raw != null) _user = jsonDecode(raw) as Map<String, dynamic>;
  }

  static Future<void> save({
    required String accessToken,
    required String refreshToken,
    required Map<String, dynamic> user,
  }) async {
    _token        = accessToken;
    _refreshToken = refreshToken;
    _user         = user;
    final prefs   = await SharedPreferences.getInstance();
    await prefs.setString(_keyToken,        accessToken);
    await prefs.setString(_keyRefreshToken, refreshToken);
    await prefs.setString(_keyUser,         jsonEncode(user));
  }

  static Future<void> clear() async {
    _token        = null;
    _refreshToken = null;
    _user         = null;
    final prefs   = await SharedPreferences.getInstance();
    await prefs.remove(_keyToken);
    await prefs.remove(_keyRefreshToken);
    await prefs.remove(_keyUser);
  }

  static bool get isLoggedIn => _token != null && _user != null;
}
