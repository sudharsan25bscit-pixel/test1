import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum UserRole {
  member('Member'),
  admin('Admin');

  const UserRole(this.label);

  final String label;
}

class UserAccount {
  UserAccount({
    required this.id,
    required this.name,
    required this.email,
    required this.salt,
    required this.passwordHash,
    required this.createdAt,
    this.role = UserRole.member,
    this.isActive = true,
    this.bio = '',
    this.headline = 'Community Member',
    this.location = '',
    this.avatarColorIndex = 0,
    this.avatarIconIndex = 0,
    this.emailNotifications = true,
    this.publicProfile = true,
  });

  final String id;
  String name;
  final String email;
  final String salt;
  String passwordHash;
  final DateTime createdAt;
  UserRole role;
  bool isActive;
  String bio;
  String headline;
  String location;
  int avatarColorIndex;
  int avatarIconIndex;
  bool emailNotifications;
  bool publicProfile;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'salt': salt,
        'passwordHash': passwordHash,
        'createdAt': createdAt.toIso8601String(),
        'role': role.name,
        'isActive': isActive,
        'bio': bio,
        'headline': headline,
        'location': location,
        'avatarColorIndex': avatarColorIndex,
        'avatarIconIndex': avatarIconIndex,
        'emailNotifications': emailNotifications,
        'publicProfile': publicProfile,
      };

  factory UserAccount.fromJson(Map<String, dynamic> json) {
    final roleName = json['role'] as String?;
    return UserAccount(
      id: json['id'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      salt: json['salt'] as String,
      passwordHash: json['passwordHash'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      role: UserRole.values.firstWhere(
        (r) => r.name == roleName,
        orElse: () => UserRole.member,
      ),
      isActive: (json['isActive'] as bool?) ?? true,
      bio: (json['bio'] as String?) ?? '',
      headline: (json['headline'] as String?) ?? 'Community Member',
      location: (json['location'] as String?) ?? '',
      avatarColorIndex: (json['avatarColorIndex'] as int?) ?? 0,
      avatarIconIndex: (json['avatarIconIndex'] as int?) ?? 0,
      emailNotifications: (json['emailNotifications'] as bool?) ?? true,
      publicProfile: (json['publicProfile'] as bool?) ?? true,
    );
  }
}

class AuthResult {
  const AuthResult({required this.success, this.errorMessage});

  final bool success;
  final String? errorMessage;
}

class PasswordStrength {
  const PasswordStrength({
    required this.score,
    required this.label,
    required this.hasMinLength,
    required this.hasUppercase,
    required this.hasLowercase,
    required this.hasDigit,
    required this.hasSpecialChar,
  });

  final int score; // 0..5
  final String label;
  final bool hasMinLength;
  final bool hasUppercase;
  final bool hasLowercase;
  final bool hasDigit;
  final bool hasSpecialChar;

  bool get isValid =>
      hasMinLength && hasUppercase && hasLowercase && hasDigit && hasSpecialChar;
}

class AuthService extends ChangeNotifier {
  static const String _usersKey = 'ideanest_users_v1';
  static const String _sessionKey = 'ideanest_session_email_v1';
  static const int _maxFailedAttempts = 5;
  static const Duration _lockoutDuration = Duration(seconds: 30);

  static final RegExp _emailRegex = RegExp(
    r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)+$",
  );

  final Map<String, UserAccount> _usersByEmail = {};
  final Map<String, int> _failedAttempts = {};
  final Map<String, DateTime> _lockoutUntil = {};

  UserAccount? _currentUser;
  bool _initialized = false;

  UserAccount? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isAdmin => _currentUser?.role == UserRole.admin;
  bool get isInitialized => _initialized;
  List<UserAccount> get allUsers => List.unmodifiable(_usersByEmail.values);

  bool canManageIdea(String authorName) {
    if (!isAuthenticated) return false;
    return isAdmin || _currentUser!.name == authorName;
  }

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawUsers = prefs.getString(_usersKey);
      if (rawUsers != null && rawUsers.isNotEmpty) {
        final decoded = jsonDecode(rawUsers) as List<dynamic>;
        for (final item in decoded) {
          final account = UserAccount.fromJson(item as Map<String, dynamic>);
          _usersByEmail[account.email] = account;
        }
      }
      final sessionEmail = prefs.getString(_sessionKey);
      if (sessionEmail != null && _usersByEmail.containsKey(sessionEmail)) {
        final candidate = _usersByEmail[sessionEmail];
        if (candidate != null && candidate.isActive) {
          _currentUser = candidate;
        }
      }
    } catch (_) {
      // Fallback to in-memory state if SharedPreferences is unavailable.
    } finally {
      _initialized = true;
      notifyListeners();
    }
  }

  static String? validateName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Full name is required';
    }
    if (trimmed.length < 2) {
      return 'Name must be at least 2 characters';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    final normalized = value?.trim().toLowerCase() ?? '';
    if (normalized.isEmpty) {
      return 'Email address is required';
    }
    if (!_emailRegex.hasMatch(normalized)) {
      return 'Enter a valid email address (e.g. name@domain.com)';
    }
    return null;
  }

  static PasswordStrength evaluatePasswordStrength(String password) {
    final hasMinLength = password.length >= 8;
    final hasUppercase = RegExp(r'[A-Z]').hasMatch(password);
    final hasLowercase = RegExp(r'[a-z]').hasMatch(password);
    final hasDigit = RegExp(r'\d').hasMatch(password);
    final hasSpecialChar =
        RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=\\/\[\]~`]').hasMatch(password);

    var score = 0;
    if (hasMinLength) score++;
    if (hasUppercase) score++;
    if (hasLowercase) score++;
    if (hasDigit) score++;
    if (hasSpecialChar) score++;

    final label = switch (score) {
      <= 1 => 'Weak',
      2 => 'Fair',
      3 || 4 => 'Good',
      _ => 'Strong',
    };

    return PasswordStrength(
      score: score,
      label: label,
      hasMinLength: hasMinLength,
      hasUppercase: hasUppercase,
      hasLowercase: hasLowercase,
      hasDigit: hasDigit,
      hasSpecialChar: hasSpecialChar,
    );
  }

  static String? validatePasswordForRegistration(String? value) {
    final password = value ?? '';
    if (password.isEmpty) {
      return 'Password is required';
    }
    final strength = evaluatePasswordStrength(password);
    if (!strength.hasMinLength) {
      return 'Password must be at least 8 characters';
    }
    if (!strength.hasUppercase) {
      return 'Include at least 1 uppercase letter';
    }
    if (!strength.hasLowercase) {
      return 'Include at least 1 lowercase letter';
    }
    if (!strength.hasDigit) {
      return 'Include at least 1 number';
    }
    if (!strength.hasSpecialChar) {
      return 'Include at least 1 special character';
    }
    return null;
  }

  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
    UserRole role = UserRole.member,
  }) async {
    final nameError = validateName(name);
    if (nameError != null) {
      return AuthResult(success: false, errorMessage: nameError);
    }

    final emailError = validateEmail(email);
    if (emailError != null) {
      return AuthResult(success: false, errorMessage: emailError);
    }

    final passwordError = validatePasswordForRegistration(password);
    if (passwordError != null) {
      return AuthResult(success: false, errorMessage: passwordError);
    }

    final normalizedEmail = email.trim().toLowerCase();
    if (_usersByEmail.containsKey(normalizedEmail)) {
      return const AuthResult(
        success: false,
        errorMessage: 'An account with this email already exists.',
      );
    }

    final salt = _generateSaltHex();
    final hash = _hashPassword(password, salt);

    final account = UserAccount(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name.trim(),
      email: normalizedEmail,
      salt: salt,
      passwordHash: hash,
      createdAt: DateTime.now(),
      role: _usersByEmail.isEmpty ? UserRole.admin : role,
      isActive: true,
    );

    _usersByEmail[normalizedEmail] = account;
    _currentUser = account;
    await _persist();
    notifyListeners();
    return const AuthResult(success: true);
  }

  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final emailError = validateEmail(email);
    if (emailError != null) {
      return AuthResult(success: false, errorMessage: emailError);
    }
    if (password.isEmpty) {
      return const AuthResult(
        success: false,
        errorMessage: 'Password is required',
      );
    }

    final normalizedEmail = email.trim().toLowerCase();
    final lockedUntil = _lockoutUntil[normalizedEmail];
    if (lockedUntil != null && DateTime.now().isBefore(lockedUntil)) {
      final remaining = lockedUntil.difference(DateTime.now()).inSeconds + 1;
      return AuthResult(
        success: false,
        errorMessage:
            'Too many failed attempts. Try again in ${remaining}s.',
      );
    }

    final account = _usersByEmail[normalizedEmail];
    if (account == null) {
      _recordFailedAttempt(normalizedEmail);
      return const AuthResult(
        success: false,
        errorMessage: 'Invalid email or password.',
      );
    }

    if (!account.isActive) {
      return const AuthResult(
        success: false,
        errorMessage: 'This account has been suspended by an administrator.',
      );
    }

    final candidateHash = _hashPassword(password, account.salt);
    if (!_constantTimeEquals(candidateHash, account.passwordHash)) {
      _recordFailedAttempt(normalizedEmail);
      final attempts = _failedAttempts[normalizedEmail] ?? 0;
      final remainingAttempts = _maxFailedAttempts - attempts;
      if (remainingAttempts <= 0) {
        return AuthResult(
          success: false,
          errorMessage:
              'Too many failed attempts. Account locked for ${_lockoutDuration.inSeconds}s.',
        );
      }
      return const AuthResult(
        success: false,
        errorMessage: 'Invalid email or password.',
      );
    }

    _failedAttempts.remove(normalizedEmail);
    _lockoutUntil.remove(normalizedEmail);
    _currentUser = account;
    await _persist();
    notifyListeners();
    return const AuthResult(success: true);
  }

  Future<void> updateUserRole(String userId, UserRole role) async {
    for (final user in _usersByEmail.values) {
      if (user.id == userId) {
        user.role = role;
        await _persist();
        notifyListeners();
        return;
      }
    }
  }

  Future<void> toggleUserActive(String userId) async {
    for (final user in _usersByEmail.values) {
      if (user.id == userId && user.id != _currentUser?.id) {
        user.isActive = !user.isActive;
        await _persist();
        notifyListeners();
        return;
      }
    }
  }

  Future<void> deleteUser(String userId) async {
    if (userId == _currentUser?.id) return;
    _usersByEmail.removeWhere((_, user) => user.id == userId);
    await _persist();
    notifyListeners();
  }

  Future<void> updateProfile({
    required String name,
    String? headline,
    String? location,
    String? bio,
    int? avatarColorIndex,
    int? avatarIconIndex,
  }) async {
    final user = _currentUser;
    if (user == null) return;
    if (name.trim().length >= 2) {
      user.name = name.trim();
    }
    if (headline != null) user.headline = headline.trim();
    if (location != null) user.location = location.trim();
    if (bio != null) user.bio = bio.trim();
    if (avatarColorIndex != null) user.avatarColorIndex = avatarColorIndex;
    if (avatarIconIndex != null) user.avatarIconIndex = avatarIconIndex;
    await _persist();
    notifyListeners();
  }

  Future<void> updateAccountSettings({
    bool? emailNotifications,
    bool? publicProfile,
  }) async {
    final user = _currentUser;
    if (user == null) return;
    if (emailNotifications != null) {
      user.emailNotifications = emailNotifications;
    }
    if (publicProfile != null) {
      user.publicProfile = publicProfile;
    }
    await _persist();
    notifyListeners();
  }

  Future<AuthResult> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _currentUser;
    if (user == null) {
      return const AuthResult(
        success: false,
        errorMessage: 'No active session.',
      );
    }
    final currentHash = _hashPassword(currentPassword, user.salt);
    if (!_constantTimeEquals(currentHash, user.passwordHash)) {
      return const AuthResult(
        success: false,
        errorMessage: 'Current password is incorrect.',
      );
    }
    final strengthError = validatePasswordForRegistration(newPassword);
    if (strengthError != null) {
      return AuthResult(success: false, errorMessage: strengthError);
    }
    user.passwordHash = _hashPassword(newPassword, user.salt);
    await _persist();
    notifyListeners();
    return const AuthResult(success: true);
  }

  Future<void> logout() async {
    _currentUser = null;
    await _persist();
    notifyListeners();
  }

  void _recordFailedAttempt(String email) {
    final next = (_failedAttempts[email] ?? 0) + 1;
    _failedAttempts[email] = next;
    if (next >= _maxFailedAttempts) {
      _lockoutUntil[email] = DateTime.now().add(_lockoutDuration);
      _failedAttempts[email] = 0;
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(
        _usersByEmail.values.map((u) => u.toJson()).toList(),
      );
      await prefs.setString(_usersKey, encoded);
      if (_currentUser != null) {
        await prefs.setString(_sessionKey, _currentUser!.email);
      } else {
        await prefs.remove(_sessionKey);
      }
    } catch (_) {
      // Keep running in-memory if SharedPreferences fails.
    }
  }

  static String _generateSaltHex() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return _bytesToHex(bytes);
  }

  static String _hashPassword(String password, String salt) {
    var digest = _sha256Hex('$salt:$password');
    for (var i = 0; i < 5000; i++) {
      digest = _sha256Hex('$salt:$digest');
    }
    return digest;
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  static String _bytesToHex(List<int> bytes) {
    final buffer = StringBuffer();
    for (final b in bytes) {
      buffer.write(b.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  static String _sha256Hex(String input) {
    final data = utf8.encode(input);
    final bitLen = data.length * 8;
    final paddedLength = ((data.length + 9 + 63) ~/ 64) * 64;
    final padded = Uint8List(paddedLength);
    padded.setAll(0, data);
    padded[data.length] = 0x80;

    final byteData = ByteData.view(padded.buffer);
    byteData.setUint32(paddedLength - 8, bitLen >> 32, Endian.big);
    byteData.setUint32(paddedLength - 4, bitLen & 0xFFFFFFFF, Endian.big);

    const k = <int>[
      0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1,
      0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
      0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786,
      0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
      0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147,
      0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
      0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
      0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
      0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a,
      0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
      0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
    ];

    var h0 = 0x6a09e667;
    var h1 = 0xbb67ae85;
    var h2 = 0x3c6ef372;
    var h3 = 0xa54ff53a;
    var h4 = 0x510e527f;
    var h5 = 0x9b05688c;
    var h6 = 0x1f83d9ab;
    var h7 = 0x5be0cd19;

    final w = Uint32List(64);
    int rotr(int x, int n) =>
        ((x & 0xFFFFFFFF) >> n) | ((x << (32 - n)) & 0xFFFFFFFF);

    for (var offset = 0; offset < paddedLength; offset += 64) {
      for (var i = 0; i < 16; i++) {
        w[i] = byteData.getUint32(offset + i * 4, Endian.big);
      }
      for (var i = 16; i < 64; i++) {
        final s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ (w[i - 15] >> 3);
        final s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ (w[i - 2] >> 10);
        w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xFFFFFFFF;
      }

      var a = h0;
      var b = h1;
      var c = h2;
      var d = h3;
      var e = h4;
      var f = h5;
      var g = h6;
      var h = h7;

      for (var i = 0; i < 64; i++) {
        final s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25);
        final ch = (e & f) ^ ((~e & 0xFFFFFFFF) & g);
        final temp1 = (h + s1 + ch + k[i] + w[i]) & 0xFFFFFFFF;
        final s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22);
        final maj = (a & b) ^ (a & c) ^ (b & c);
        final temp2 = (s0 + maj) & 0xFFFFFFFF;

        h = g;
        g = f;
        f = e;
        e = (d + temp1) & 0xFFFFFFFF;
        d = c;
        c = b;
        b = a;
        a = (temp1 + temp2) & 0xFFFFFFFF;
      }

      h0 = (h0 + a) & 0xFFFFFFFF;
      h1 = (h1 + b) & 0xFFFFFFFF;
      h2 = (h2 + c) & 0xFFFFFFFF;
      h3 = (h3 + d) & 0xFFFFFFFF;
      h4 = (h4 + e) & 0xFFFFFFFF;
      h5 = (h5 + f) & 0xFFFFFFFF;
      h6 = (h6 + g) & 0xFFFFFFFF;
      h7 = (h7 + h) & 0xFFFFFFFF;
    }

    final out = ByteData(32);
    out.setUint32(0, h0, Endian.big);
    out.setUint32(4, h1, Endian.big);
    out.setUint32(8, h2, Endian.big);
    out.setUint32(12, h3, Endian.big);
    out.setUint32(16, h4, Endian.big);
    out.setUint32(20, h5, Endian.big);
    out.setUint32(24, h6, Endian.big);
    out.setUint32(28, h7, Endian.big);
    return _bytesToHex(out.buffer.asUint8List());
  }
}
