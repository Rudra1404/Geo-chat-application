import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum ReportTargetType {
  user,
  message,
}

class ReportModel extends Equatable {
  final String id;
  final String serverId;
  final String reporterId;
  final ReportTargetType targetType;
  final String targetId;
  final String reason;
  final DateTime createdAt;

  const ReportModel({
    required this.id,
    required this.serverId,
    required this.reporterId,
    required this.targetType,
    required this.targetId,
    required this.reason,
    required this.createdAt,
  });

  factory ReportModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ReportModel(
      id: doc.id,
      serverId: data['serverId'] ?? '',
      reporterId: data['reporterId'] ?? '',
      targetType: ReportTargetType.values.firstWhere(
        (e) => e.name == data['targetType'],
        orElse: () => ReportTargetType.message,
      ),
      targetId: data['targetId'] ?? '',
      reason: data['reason'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'serverId': serverId,
      'reporterId': reporterId,
      'targetType': targetType.name,
      'targetId': targetId,
      'reason': reason,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  @override
  List<Object?> get props => [
        id,
        serverId,
        reporterId,
        targetType,
        targetId,
        reason,
        createdAt,
      ];
}
