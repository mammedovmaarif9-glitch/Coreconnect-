class AuthService {
  bool _isAuthenticated = false;
  String? _currentUserId;

  bool get isAuthenticated => _isAuthenticated;

  String? get currentUserId => _currentUserId;

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    if (email.trim().isEmpty || password.isEmpty) {
      return false;
    }

    // Real server authentication will be connected later.
    return false;
  }

  Future<bool> register({
    required String username,
    required String email,
    required String password,
  }) async {
    if (username.trim().isEmpty ||
        email.trim().isEmpty ||
        password.isEmpty) {
      return false;
    }

    // Real account creation will be connected later.
    return false;
  }

  Future<void> logout() async {
    _isAuthenticated = false;
    _currentUserId = null;
  }
}