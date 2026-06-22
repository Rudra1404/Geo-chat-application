import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum MessageType {
  text,
  emoji,
  image,
  gameInvite,
  system, // Join/leave notifications
}

class MessageModel extends Equatable {
  final String id;
  final String serverId;
  final String userId;
  final String username;
  final String content;
  final MessageType type;
  final String? mediaUrl;
  final DateTime createdAt;
  final List<MessageReaction> reactions;

  const MessageModel({
    required this.id,
    required this.serverId,
    required this.userId,
    required this.username,
    required this.content,
    this.type = MessageType.text,
    this.mediaUrl,
    required this.createdAt,
    this.reactions = const [],
  });

  factory MessageModel.fromFirestore(DocumentSnapshot doc, String serverId) {
    final data = doc.data() as Map<String, dynamic>;
    return MessageModel(
      id: doc.id,
      serverId: serverId,
      userId: data['userId'] ?? '',
      username: data['username'] ?? 'Anonymous',
      content: data['content'] ?? '',
      type: MessageType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => MessageType.text,
      ),
      mediaUrl: data['mediaUrl'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      reactions: (data['reactions'] as List<dynamic>?)
              ?.map((r) => MessageReaction.fromMap(r))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'username': username,
      'content': content,
      'type': type.name,
      if (mediaUrl != null) 'mediaUrl': mediaUrl,
      'createdAt': FieldValue.serverTimestamp(),
      'reactions': reactions.map((r) => r.toMap()).toList(),
    };
  }

  MessageModel copyWith({
    String? id,
    String? serverId,
    String? userId,
    String? username,
    String? content,
    MessageType? type,
    String? mediaUrl,
    DateTime? createdAt,
    List<MessageReaction>? reactions,
  }) {
    return MessageModel(
      id: id ?? this.id,
      serverId: serverId ?? this.serverId,
      userId: userId ?? this.userId,
      username: username ?? this.username,
      content: content ?? this.content,
      type: type ?? this.type,
      mediaUrl: mediaUrl ?? this.mediaUrl,
      createdAt: createdAt ?? this.createdAt,
      reactions: reactions ?? this.reactions,
    );
  }

  @override
  List<Object?> get props => [
        id,
        serverId,
        userId,
        username,
        content,
        type,
        mediaUrl,
        createdAt,
        reactions,
      ];
}

class MessageReaction extends Equatable {
  final String emoji;
  final String userId;

  const MessageReaction({
    required this.emoji,
    required this.userId,
  });

  factory MessageReaction.fromMap(Map<String, dynamic> data) {
    return MessageReaction(
      emoji: data['emoji'] ?? '',
      userId: data['userId'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'emoji': emoji,
      'userId': userId,
    };
  }

  @override
  List<Object?> get props => [emoji, userId];
}
