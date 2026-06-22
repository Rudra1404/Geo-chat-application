/// Tracks the user's current active server session in memory.
///
/// - Pressing back from chat keeps the session alive (no leave message).
/// - Tapping the same server again resumes directly without asking for username.
/// - Tapping a different server triggers a leave on the old one first.
class ServerSession {
  ServerSession._();

  static String? _serverId;
  static String? _username;

  static String? get serverId => _serverId;
  static String? get username => _username;

  /// Returns true if the user is currently in [serverId].
  static bool isIn(String serverId) => _serverId == serverId;

  /// Returns true if the user is in any server.
  static bool get hasSession => _serverId != null;

  /// Called when the user enters (or resumes) a server.
  static void enter(String serverId, String username) {
    _serverId = serverId;
    _username = username;
  }

  /// Called when the user formally leaves a server.
  static void clear() {
    _serverId = null;
    _username = null;
  }
}
