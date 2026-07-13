import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/game_model.dart';
import '../../core/constants/firebase_constants.dart';

class GameRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Create a new game
  Future<GameModel> createGame({
    required String serverId,
    required GameType type,
    required String username,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    final initialState = _getInitialGameState(type);

    final game = GameModel(
      id: '',
      serverId: serverId,
      type: type,
      state: initialState,
      players: [GamePlayer(odavod: user.uid, username: username)],
      currentTurn: user.uid,
      status: GameStatus.waiting,
      createdAt: DateTime.now(),
    );

    final docRef = await _firestore
        .collection(FirebaseCollections.servers)
        .doc(serverId)
        .collection(FirebaseCollections.games)
        .add(game.toFirestore());

    return game.copyWith(id: docRef.id);
  }

  /// Join an existing game
  Future<void> joinGame({
    required String serverId,
    required String gameId,
    required String username,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    await _firestore
        .collection(FirebaseCollections.servers)
        .doc(serverId)
        .collection(FirebaseCollections.games)
        .doc(gameId)
        .update({
          FirebaseFields.players: FieldValue.arrayUnion([
            {'odavod': user.uid, 'username': username},
          ]),
          FirebaseFields.status: GameStatus.active.name,
        });
  }

  /// Make a move in a game
  Future<void> makeMove({
    required String serverId,
    required String gameId,
    required Map<String, dynamic> newState,
    String? nextTurn,
    String? winner,
  }) async {
    final updates = <String, dynamic>{FirebaseFields.gameState: newState};

    if (winner != null) {
      // Game is over — record winner/draw and clear the active turn
      updates[FirebaseFields.winner] = winner;
      updates[FirebaseFields.status] = GameStatus.finished.name;
      updates[FirebaseFields.currentTurn] =
          null; // clear so UI stops showing turns
    } else {
      // Game continues — advance to the next player's turn
      updates[FirebaseFields.currentTurn] = nextTurn;
    }

    await _firestore
        .collection(FirebaseCollections.servers)
        .doc(serverId)
        .collection(FirebaseCollections.games)
        .doc(gameId)
        .update(updates);
  }

  /// Stream of games in a server
  Stream<List<GameModel>> getGamesStream(String serverId) {
    return _firestore
        .collection(FirebaseCollections.servers)
        .doc(serverId)
        .collection(FirebaseCollections.games)
        .orderBy(FirebaseFields.createdAt, descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => GameModel.fromFirestore(doc, serverId))
              .toList(),
        );
  }

  /// Stream of a specific game
  Stream<GameModel?> getGameStream(String serverId, String gameId) {
    return _firestore
        .collection(FirebaseCollections.servers)
        .doc(serverId)
        .collection(FirebaseCollections.games)
        .doc(gameId)
        .snapshots()
        .map(
          (doc) => doc.exists ? GameModel.fromFirestore(doc, serverId) : null,
        );
  }

  /// Get initial game state based on type
  Map<String, dynamic> _getInitialGameState(GameType type) {
    switch (type) {
      case GameType.tictactoe:
        return {'board': List.filled(9, null), 'moves': 0};
      case GameType.rps:
        return {
          'player1Choice': null,
          'player2Choice': null,
          'round': 1,
          'scores': {},
        };
      case GameType.quiz:
        return {
          'question': '',
          'options': [],
          'votes': {},
          'correctAnswer': null,
        };
    }
  }
}
