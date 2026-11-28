import 'dart:convert';

import '../core/local_storage.dart';

enum SignUpResult { created, usernameTaken }

/// Local sign up / log in / log out with shared_preferences.
///
/// WARNING: saving passwords in shared_preferences is NOT safe. It is plain
/// text on the device. This is only practice; real apps use a server, JWT
/// and secure storage.
class AuthService {
  AuthService._();

  static const _usersKey = 'users'; // {"username": "password", ...}
  static const _currentUserKey = 'current_user';

  static String? get currentUser => LocalStorage.prefs.getString(_currentUserKey);

  static bool get isLoggedIn => currentUser != null;

  static Map<String, String> _users() {
    final raw = LocalStorage.prefs.getString(_usersKey);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return decoded.map((k, v) => MapEntry(k.toString(), v.toString()));
      }
    } catch (_) {}
    return {};
  }

  static Future<SignUpResult> signUp(String username, String password) async {
    final users = _users();
    if (users.containsKey(username)) return SignUpResult.usernameTaken;
    users[username] = password;
    await LocalStorage.prefs.setString(_usersKey, jsonEncode(users));
    await LocalStorage.prefs.setString(_currentUserKey, username);
    return SignUpResult.created;
  }

  /// Returns false for an unknown user OR a wrong password. We don't say
  /// which one, so nobody can find out which usernames exist.
  static Future<bool> logIn(String username, String password) async {
    final users = _users();
    if (users[username] != password) return false;
    await LocalStorage.prefs.setString(_currentUserKey, username);
    return true;
  }

  static Future<void> logOut() async {
    await LocalStorage.prefs.remove(_currentUserKey);
  }
}
