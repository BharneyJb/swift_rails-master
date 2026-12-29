import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'reminder_service.dart';

class StorageService extends GetxService {
  late final GetStorage _box;

  /// The token goes in the Keychain (iPhone) or the Keystore (Android), which
  /// encrypt it. A copy is kept in memory so that reading it stays instant.
  static const _secure = FlutterSecureStorage();
  String? _token;

  Future<StorageService> init() async {
    _box = GetStorage();
    // Older versions of the app kept the token unencrypted: move it across
    final old = _box.read<String>(_keyToken);
    if (old != null) {
      await saveToken(old);
      await _box.remove(_keyToken);
    } else {
      await _trySecure(() async => _token = await _secure.read(key: _keyToken));
    }
    // The iPhone Keychain outlives an uninstall, so drop a left-over token
    if (!isLoggedIn) await removeToken();
    return this;
  }

  /// If the phone's secure store fails, the session lasts until the app closes.
  Future<void> _trySecure(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      debugPrint('Secure storage error: $e');
    }
  }

  // Keys
  static const String _keyToken = 'auth_token';
  static const String _keyUser = 'user_data';
  static const String _keyIsFirstTime = 'is_first_time';
  static const String _keyIsLoggedIn = 'is_logged_in';
  static const String _keyThemeMode = 'theme_mode';
  static const String _keyLanguage = 'language';
  static const String _keyRecentSearches = 'recent_searches';

  // Auth Token
  String? get token => _token;

  Future<void> saveToken(String token) async {
    _token = token;
    await _trySecure(() => _secure.write(key: _keyToken, value: token));
  }

  Future<void> removeToken() async {
    _token = null;
    await _trySecure(() => _secure.delete(key: _keyToken));
  }

  // User Data
  Map<String, dynamic>? get userData => _box.read(_keyUser);
  Future<void> saveUserData(Map<String, dynamic> data) => _box.write(_keyUser, data);
  Future<void> removeUserData() => _box.remove(_keyUser);

  // Staff sessions are marked with this role; the server never sends one for
  // passengers. It only decides which screens to show: the server checks access.
  static const String adminRole = 'admin';
  bool get isStaff => userData?['role'] == adminRole;

  // First Time
  bool get isFirstTime => _box.read(_keyIsFirstTime) ?? true;
  Future<void> setFirstTime(bool value) => _box.write(_keyIsFirstTime, value);

  // Login Status
  bool get isLoggedIn => _box.read(_keyIsLoggedIn) ?? false;
  Future<void> setLoggedIn(bool value) => _box.write(_keyIsLoggedIn, value);

  // Theme Mode
  String get themeMode => _box.read(_keyThemeMode) ?? 'light';
  Future<void> saveThemeMode(String mode) => _box.write(_keyThemeMode, mode);

  // Language
  String get language => _box.read(_keyLanguage) ?? 'en';
  Future<void> saveLanguage(String lang) => _box.write(_keyLanguage, lang);

  // Recent searches, newest first
  List<Map<String, dynamic>> get recentSearches =>
      ((_box.read(_keyRecentSearches) as List?) ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
  Future<void> saveRecentSearches(List<Map<String, dynamic>> searches) =>
      _box.write(_keyRecentSearches, searches);

  // Clear all data
  Future<void> clearAll() async {
    await removeToken();
    await _box.erase();
  }

  // Logout — clears everything and resets login state
  Future<void> logout() => clearSession();

  // Atomically clears token, user data, and logged-in flag.
  // Use this everywhere a session must be fully terminated (logout, 401, expired token).
  Future<void> clearSession() async {
    await removeToken();
    await removeUserData();
    await _box.remove(_keyRecentSearches);
    await setLoggedIn(false);
    // The next person on this phone must not get this one's trip reminders
    if (Get.isRegistered<ReminderService>()) {
      await Get.find<ReminderService>().clear();
    }
  }
}
