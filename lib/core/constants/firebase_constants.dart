/// Firebase collection names
class FirebaseCollections {
  static const String users = 'users';
  static const String servers = 'servers';
  static const String members = 'members';
  static const String messages = 'messages';
  static const String games = 'games';
  static const String reports = 'reports';
}

/// Firebase field names
class FirebaseFields {
  // Common
  static const String createdAt = 'createdAt';
  static const String updatedAt = 'updatedAt';
  
  // Users
  static const String email = 'email';
  static const String lastLogin = 'lastLogin';
  static const String fcmToken = 'fcmToken';
  
  // Servers
  static const String name = 'name';
  static const String creatorId = 'creatorId';
  static const String location = 'location';
  static const String geoHash = 'geoHash';
  static const String expiresAt = 'expiresAt';
  static const String theme = 'theme';
  static const String memberCount = 'memberCount';
  static const String isActive = 'isActive';
  
  // Members
  static const String userId = 'userId';
  static const String username = 'username';
  static const String joinedAt = 'joinedAt';
  static const String isOnline = 'isOnline';
  static const String isTyping = 'isTyping';
  static const String lastTypingAt = 'lastTypingAt';
  
  // Messages
  static const String serverId = 'serverId';
  static const String content = 'content';
  static const String type = 'type';
  static const String mediaUrl = 'mediaUrl';
  static const String reactions = 'reactions';
  
  // Games
  static const String gameType = 'gameType';
  static const String gameState = 'gameState';
  static const String players = 'players';
  static const String currentTurn = 'currentTurn';
  static const String status = 'status';
  static const String winner = 'winner';
  
  // Reports
  static const String reporterId = 'reporterId';
  static const String targetType = 'targetType';
  static const String targetId = 'targetId';
  static const String reason = 'reason';
}
