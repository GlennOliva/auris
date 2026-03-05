import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class LocalUser {
  final String name;
  final String email;
  final String password;

  const LocalUser({
    required this.name,
    required this.email,
    required this.password,
  });

  Map<String, dynamic> toJson() {
    return {'name': name, 'email': email, 'password': password};
  }

  factory LocalUser.fromJson(Map<String, dynamic> json) {
    return LocalUser(
      name: (json['name'] ?? '') as String,
      email: (json['email'] ?? '') as String,
      password: (json['password'] ?? '') as String,
    );
  }
}

class LocalAuthStore {
  LocalAuthStore._();
  static final LocalAuthStore instance = LocalAuthStore._();

  static const String _accountsKey = 'auris_local_accounts';
  static const String _currentEmailKey = 'auris_current_user_email';
  static const String _lastLoginKey = 'auris_last_login_time';
  static const Duration _sessionDuration = Duration(hours: 10); // 10 hours

  Future<List<LocalUser>> _loadAccounts() async {
    final store = await SharedPreferences.getInstance();
    final raw = store.getString(_accountsKey);
    if (raw == null || raw.isEmpty) {
      return <LocalUser>[];
    }

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((entry) => LocalUser.fromJson(entry as Map<String, dynamic>))
        .toList();
  }

  Future<void> _saveAccounts(List<LocalUser> users) async {
    final store = await SharedPreferences.getInstance();
    final raw = jsonEncode(users.map((u) => u.toJson()).toList());
    await store.setString(_accountsKey, raw);
  }

  Future<void> _saveCurrentEmail(String? email) async {
    final store = await SharedPreferences.getInstance();
    if (email == null) {
      await store.remove(_currentEmailKey);
      await store.remove(_lastLoginKey); // Clear the last login timestamp
      return;
    }
    await store.setString(_currentEmailKey, email);
    await store.setInt(
      _lastLoginKey,
      DateTime.now().millisecondsSinceEpoch,
    ); // Save the timestamp
  }

  Future<String?> _readCurrentEmail() async {
    final store = await SharedPreferences.getInstance();
    return store.getString(_currentEmailKey);
  }

  Future<int?> _readLastLoginTime() async {
    final store = await SharedPreferences.getInstance();
    return store.getInt(_lastLoginKey);
  }

  Future<LocalUser?> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final users = await _loadAccounts();
    final alreadyExists = users.any((u) => u.email == normalizedEmail);
    if (alreadyExists) {
      return null;
    }

    final user = LocalUser(
      name: name.trim(),
      email: normalizedEmail,
      password: password,
    );
    users.add(user);
    await _saveAccounts(users);
    await _saveCurrentEmail(user.email);
    return user;
  }

  Future<LocalUser?> signIn({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final users = await _loadAccounts();
    LocalUser? match;
    for (final user in users) {
      if (user.email == normalizedEmail) {
        match = user;
        break;
      }
    }
    if (match == null || match.password != password) {
      return null;
    }

    await _saveCurrentEmail(match.email);
    return match;
  }

  Future<LocalUser?> getCurrentUser() async {
    final email = await _readCurrentEmail();
    final lastLoginTime = await _readLastLoginTime();

    // Check if the user has logged in within the last 5 hours
    if (email == null || lastLoginTime == null) {
      return null;
    }

    final currentTime = DateTime.now().millisecondsSinceEpoch;
    if (DateTime.fromMillisecondsSinceEpoch(lastLoginTime)
        .add(_sessionDuration)
        .isBefore(DateTime.fromMillisecondsSinceEpoch(currentTime))) {
      // Session has expired (more than 5 hours)
      await signOut(); // Sign out the user automatically if session expired
      return null;
    }

    final users = await _loadAccounts();
    LocalUser? match;
    for (final user in users) {
      if (user.email == email) {
        match = user;
        break;
      }
    }
    return match;
  }

  Future<void> signOut() async {
    await _saveCurrentEmail(null);
  }
}
