import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/message_model.dart';
import '../models/report_model.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/firebase_constants.dart';

class ChatRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Send a message to a server
  Future<MessageModel> sendMessage({
    required String serverId,
    required String content,
    required String username,
    MessageType type = MessageType.text,
    String? mediaUrl,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    final message = MessageModel(
      id: '',
      serverId: serverId,
      userId: user.uid,
      username: username,
      content: content,
      type: type,
      mediaUrl: mediaUrl,
      createdAt: DateTime.now(),
    );

    final docRef = await _firestore
        .collection(FirebaseCollections.servers)
        .doc(serverId)
        .collection(FirebaseCollections.messages)
        .add(message.toFirestore());

    return message.copyWith(id: docRef.id);
  }

  /// Send a system notification message (join/leave events).
  /// These are displayed differently in the UI — centered and greyed out.
  Future<void> sendSystemMessage({
    required String serverId,
    required String content,
  }) async {
    await _firestore
        .collection(FirebaseCollections.servers)
        .doc(serverId)
        .collection(FirebaseCollections.messages)
        .add({
      'userId': 'system',
      'username': 'system',
      'content': content,
      'type': 'system',
      'createdAt': FieldValue.serverTimestamp(),
      'reactions': [],
    });
  }

  /// Stream of messages for a server
  Stream<List<MessageModel>> getMessagesStream(String serverId) {
    return _firestore
        .collection(FirebaseCollections.servers)
        .doc(serverId)
        .collection(FirebaseCollections.messages)
        .orderBy(FirebaseFields.createdAt, descending: true)
        .limit(kMessagesPerPage)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => MessageModel.fromFirestore(doc, serverId))
            .toList());
  }

  /// Load more messages (pagination)
  Future<List<MessageModel>> loadMoreMessages(
    String serverId,
    DateTime beforeTimestamp,
  ) async {
    final snapshot = await _firestore
        .collection(FirebaseCollections.servers)
        .doc(serverId)
        .collection(FirebaseCollections.messages)
        .orderBy(FirebaseFields.createdAt, descending: true)
        .where(FirebaseFields.createdAt, isLessThan: Timestamp.fromDate(beforeTimestamp))
        .limit(kMessagesPerPage)
        .get();

    return snapshot.docs
        .map((doc) => MessageModel.fromFirestore(doc, serverId))
        .toList();
  }

  /// Add reaction to a message
  Future<void> addReaction(
    String serverId,
    String messageId,
    String emoji,
  ) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _firestore
        .collection(FirebaseCollections.servers)
        .doc(serverId)
        .collection(FirebaseCollections.messages)
        .doc(messageId)
        .update({
          FirebaseFields.reactions: FieldValue.arrayUnion([
            {'emoji': emoji, 'userId': user.uid}
          ]),
        });
  }

  /// Remove reaction from a message
  Future<void> removeReaction(
    String serverId,
    String messageId,
    String emoji,
  ) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _firestore
        .collection(FirebaseCollections.servers)
        .doc(serverId)
        .collection(FirebaseCollections.messages)
        .doc(messageId)
        .update({
          FirebaseFields.reactions: FieldValue.arrayRemove([
            {'emoji': emoji, 'userId': user.uid}
          ]),
        });
  }

  /// Report a message or user
  Future<void> submitReport({
    required String serverId,
    required ReportTargetType targetType,
    required String targetId,
    required String reason,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    final report = ReportModel(
      id: '',
      serverId: serverId,
      reporterId: user.uid,
      targetType: targetType,
      targetId: targetId,
      reason: reason,
      createdAt: DateTime.now(),
    );

    await _firestore
        .collection(FirebaseCollections.reports)
        .add(report.toFirestore());
  }
}
