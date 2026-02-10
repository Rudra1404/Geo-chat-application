import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class ServerTheme extends Equatable {
  final String? backgroundImage;
  final int primaryColor;
  final int backgroundColor;
  final String style;

  const ServerTheme({
    this.backgroundImage,
    this.primaryColor = 0xFF6366F1,
    this.backgroundColor = 0xFFFFFFFF,
    this.style = 'default',
  });

  factory ServerTheme.fromMap(Map<String, dynamic>? data) {
    if (data == null) return const ServerTheme();
    return ServerTheme(
      backgroundImage: data['backgroundImage'],
      primaryColor: data['primaryColor'] ?? 0xFF6366F1,
      backgroundColor: data['backgroundColor'] ?? 0xFFFFFFFF,
      style: data['style'] ?? 'default',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (backgroundImage != null) 'backgroundImage': backgroundImage,
      'primaryColor': primaryColor,
      'backgroundColor': backgroundColor,
      'style': style,
    };
  }

  @override
  List<Object?> get props => [backgroundImage, primaryColor, backgroundColor, style];
}

class ServerModel extends Equatable {
  final String id;
  final String name;
  final String creatorId;
  final GeoPoint location;
  final String geoHash;
  final DateTime createdAt;
  final DateTime expiresAt;
  final ServerTheme theme;
  final int memberCount;
  final bool isActive;

  const ServerModel({
    required this.id,
    required this.name,
    required this.creatorId,
    required this.location,
    required this.geoHash,
    required this.createdAt,
    required this.expiresAt,
    required this.theme,
    this.memberCount = 0,
    this.isActive = true,
  });

  /// Remaining time until server expires
  Duration get remainingTime {
    final now = DateTime.now();
    if (expiresAt.isBefore(now)) {
      return Duration.zero;
    }
    return expiresAt.difference(now);
  }

  /// Whether the server has expired
  bool get isExpired => remainingTime == Duration.zero;

  factory ServerModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ServerModel(
      id: doc.id,
      name: data['name'] ?? '',
      creatorId: data['creatorId'] ?? '',
      location: data['location'] ?? const GeoPoint(0, 0),
      geoHash: data['geoHash'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      expiresAt: (data['expiresAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      theme: ServerTheme.fromMap(data['theme']),
      memberCount: data['memberCount'] ?? 0,
      isActive: data['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'creatorId': creatorId,
      'location': location,
      'geoHash': geoHash,
      'createdAt': Timestamp.fromDate(createdAt),
      'expiresAt': Timestamp.fromDate(expiresAt),
      'theme': theme.toMap(),
      'memberCount': memberCount,
      'isActive': isActive,
    };
  }

  ServerModel copyWith({
    String? id,
    String? name,
    String? creatorId,
    GeoPoint? location,
    String? geoHash,
    DateTime? createdAt,
    DateTime? expiresAt,
    ServerTheme? theme,
    int? memberCount,
    bool? isActive,
  }) {
    return ServerModel(
      id: id ?? this.id,
      name: name ?? this.name,
      creatorId: creatorId ?? this.creatorId,
      location: location ?? this.location,
      geoHash: geoHash ?? this.geoHash,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
      theme: theme ?? this.theme,
      memberCount: memberCount ?? this.memberCount,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        creatorId,
        location,
        geoHash,
        createdAt,
        expiresAt,
        theme,
        memberCount,
        isActive,
      ];
}
