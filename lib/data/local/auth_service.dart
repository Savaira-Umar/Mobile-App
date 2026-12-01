import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppAccount {
  final String userId;
  final String username;
  final String displayName;
  final String email;
  final String salt;
  final String passwordHash;

  const AppAccount({
    required this.userId,
    required this.username,
    required this.displayName,
    required this.email,
    required this.salt,
    required this.passwordHash,
  });
}

class AuthService {
  static const String _sessionKey = 'savaira_active_user_id';

  static String hashSecret(String secret, String salt) {
    final bytes = utf8.encode('$salt:$secret');
    return sha256.convert(bytes).toString();
  }

  // Salted SHA-256 digests for the two hardcoded accounts:
  // 1) savaira / s12345678
  // 2) ibrahim / i12345678
  static final List<AppAccount> accounts = [
    AppAccount(
      userId: 'savaira',
      username: 'savaira',
      displayName: 'Savaira',
      email: 'savaira@savaira.app',
      salt: 'sav_salt_2026_v1',
      passwordHash: hashSecret('s12345678', 'sav_salt_2026_v1'),
    ),
    AppAccount(
      userId: 'ibrahim',
      username: 'ibrahim',
      displayName: 'Ibrahim',
      email: 'ibrahim@savaira.app',
      salt: 'ibr_salt_2026_v1',
      passwordHash: hashSecret('i12345678', 'ibr_salt_2026_v1'),
    ),
  ];

  static AppAccount? findByUserId(String? userId) {
    if (userId == null) return null;
    for (final a in accounts) {
      if (a.userId == userId) return a;
    }
    return null;
  }

  static AppAccount partnerFor(String activeUserId) {
    return activeUserId == 'savaira' ? accounts[1] : accounts[0];
  }

  static String displayNameFor(String userId) {
    return findByUserId(userId)?.displayName ?? 'Savaira';
  }

  static AppAccount? verifyLogin(String username, String password) {
    final normalizedUser = username.trim().toLowerCase();
    final trimmedPassword = password.trim();
    for (final acc in accounts) {
      if (acc.username == normalizedUser &&
          hashSecret(trimmedPassword, acc.salt) == acc.passwordHash) {
        return acc;
      }
    }
    return null;
  }

  static bool verifyPartnerAccess({
    required String activeUserId,
    required String enteredUsername,
    required String enteredPassword,
  }) {
    final partner = partnerFor(activeUserId);
    final normalizedUser = enteredUsername.trim().toLowerCase();
    final trimmedPassword = enteredPassword.trim();
    return normalizedUser == partner.username &&
        hashSecret(trimmedPassword, partner.salt) == partner.passwordHash;
  }

  static Future<String?> getSavedUserId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString(_sessionKey);
      if (findByUserId(id) != null) return id;
    } catch (_) {}
    return null;
  }

  static Future<void> saveSession(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_sessionKey, userId);
    } catch (_) {}
  }

  static Future<void> clearSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_sessionKey);
    } catch (_) {}
  }
}
