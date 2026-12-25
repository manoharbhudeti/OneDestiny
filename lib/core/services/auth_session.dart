/// API credentials live only for the current app process.
class AuthSession {
  AuthSession._();
  static final instance = AuthSession._();

  int? _userId;
  String? _token;
  String? _refreshToken;
  DateTime? _expiresAt;

  int? get userId => _userId;
  String? get token => _token;
  String? get refreshToken => _refreshToken;
  DateTime? get expiresAt => _expiresAt;

  void start({
    required int userId,
    required String token,
    String? refreshToken,
    DateTime? expiresAt,
  }) {
    clear();
    _userId = userId;
    renew(token: token, refreshToken: refreshToken, expiresAt: expiresAt);
  }

  void renew({
    required String token,
    String? refreshToken,
    DateTime? expiresAt,
  }) {
    _token = token;
    if (refreshToken != null && refreshToken.isNotEmpty) {
      _refreshToken = refreshToken;
    }
    _expiresAt = expiresAt;
  }

  void clear() {
    _userId = null;
    _token = null;
    _refreshToken = null;
    _expiresAt = null;
  }
}
