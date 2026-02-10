import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class MemberModel extends Equatable {
  final String odavod;
  final String username;
  final DateTime joinedAt;
  final bool isOnline;
  final bool isTyping;
  final DateTime? lastTypingAt;

  const MemberModel({
    required this.odavod,
    required this.username,
    required this.joinedAt,
    this.isOnline = false,
    this.isTyping = false,
    this.lastTypingAt,
  });

  /// Alias getter for userId
  String get userId => odavod;

  factory MemberModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return MemberModel(
      odavod: doc.id,
      username: data['username'] ?? 'Anonymous',
      joinedAt: (data['joinedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isOnline: data['isOnline'] ?? false,
      isTyping: data['isTyping'] ?? false,
      lastTypingAt: (data['lastTypingAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'username': username,
      'joinedAt': Timestamp.fromDate(joinedAt),
      'isOnline': isOnline,
      'isTyping': isTyping,
      if (lastTypingAt != null) 'lastTypingAt': Timestamp.fromDate(lastTypingAt!),
    };
  }

  MemberModel copyWith({
    String? odavod,
    String? username,
    DateTime? joinedAt,
    bool? isOnline,
    bool? isTyping,
    DateTime? lastTypingAt,
  }) {
    return MemberModel(
      odavod: odavod ?? this.odavod,
      username: username ?? this.username,
      joinedAt: joinedAt ?? this.joinedAt,
      isOnline: isOnline ?? this.isOnline,
      isTyping: isTyping ?? this.isTyping,
      lastTypingAt: lastTypingAt ?? this.lastTypingAt,
    );
  }

  @override
  List<Object?> get props => [odavod, username, joinedAt, isOnline, isTyping, lastTypingAt];
}
