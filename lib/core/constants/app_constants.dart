/// Server expiration time in hours
const int kServerExpirationHours = 2;

/// Maximum radius in meters for server discovery
const double kMaxServerRadiusMeters = 5000;

/// GeoHash precision for queries (5 = ~5km precision)
const int kGeoHashPrecision = 5;

/// Maximum message length
const int kMaxMessageLength = 2000;

/// Maximum messages to load per page
const int kMessagesPerPage = 50;

/// Typing indicator timeout in seconds
const int kTypingTimeoutSeconds = 3;

/// App name
const String kAppName = 'GeoChat';

/// Animation durations
const Duration kFastAnimation = Duration(milliseconds: 200);
const Duration kMediumAnimation = Duration(milliseconds: 350);
const Duration kSlowAnimation = Duration(milliseconds: 500);
