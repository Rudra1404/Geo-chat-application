import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum GameType {
  tictactoe,
  rps,
  quiz,
}

enum GameStatus {
  waiting,
  active,
  finished,
}

class GameModel extends Equatable {
  final String id;
  final String serverId;
  final GameType type;
  final Map<String, dynamic> state;
  final List<GamePlayer> players;
  final String? currentTurn;
  final GameStatus status;
  final String? winner;
  final DateTime createdAt;

  const GameModel({
    required this.id,
    required this.serverId,
    required this.type,
    required this.state,
    required this.players,
    this.currentTurn,
    this.status = GameStatus.waiting,
    this.winner,
    required this.createdAt,
  });

  factory GameModel.fromFirestore(DocumentSnapshot doc, String serverId) {
    final data = doc.data() as Map<String, dynamic>;
    return GameModel(
      id: doc.id,
      serverId: serverId,
      type: GameType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => GameType.tictactoe,
      ),
      state: Map<String, dynamic>.from(data['state'] ?? {}),
      players: (data['players'] as List<dynamic>?)
              ?.map((p) => GamePlayer.fromMap(p))
              .toList() ??
          [],
      currentTurn: data['currentTurn'],
      status: GameStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => GameStatus.waiting,
      ),
      winner: data['winner'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'type': type.name,
      'state': state,
      'players': players.map((p) => p.toMap()).toList(),
      'currentTurn': currentTurn,
      'status': status.name,
      'winner': winner,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  GameModel copyWith({
    String? id,
    String? serverId,
    GameType? type,
    Map<String, dynamic>? state,
    List<GamePlayer>? players,
    String? currentTurn,
    GameStatus? status,
    String? winner,
    DateTime? createdAt,
  }) {
    return GameModel(
      id: id ?? this.id,
      serverId: serverId ?? this.serverId,
      type: type ?? this.type,
      state: state ?? this.state,
      players: players ?? this.players,
      currentTurn: currentTurn ?? this.currentTurn,
      status: status ?? this.status,
      winner: winner ?? this.winner,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        serverId,
        type,
        state,
        players,
        currentTurn,
        status,
        winner,
        createdAt,
      ];
}

class GamePlayer extends Equatable {
  final String odavod;
  final String username;

  const GamePlayer({
    required this.odavod,
    required this.username,
  });

  factory GamePlayer.fromMap(Map<String, dynamic> data) {
    return GamePlayer(
      odavod: data['odavod'] ?? '',
      username: data['username'] ?? 'Anonymous',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'odavod': odavod,
      'username': username,
    };
  }

  @override
  List<Object?> get props => [odavod, username];
}
