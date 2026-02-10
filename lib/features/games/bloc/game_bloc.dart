import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../data/models/game_model.dart';
import '../../../data/repositories/game_repository.dart';

// Events
abstract class GameEvent extends Equatable {
  const GameEvent();

  @override
  List<Object?> get props => [];
}

class LoadGames extends GameEvent {}

class CreateGame extends GameEvent {
  final GameType type;
  const CreateGame({required this.type});

  @override
  List<Object?> get props => [type];
}

class JoinGame extends GameEvent {
  final String gameId;
  const JoinGame({required this.gameId});

  @override
  List<Object?> get props => [gameId];
}

class MakeMove extends GameEvent {
  final String gameId;
  final Map<String, dynamic> move;

  const MakeMove({required this.gameId, required this.move});

  @override
  List<Object?> get props => [gameId, move];
}

class GamesUpdated extends GameEvent {
  final List<GameModel> games;
  const GamesUpdated(this.games);

  @override
  List<Object?> get props => [games];
}

// States
abstract class GameState extends Equatable {
  const GameState();

  @override
  List<Object?> get props => [];
}

class GameInitial extends GameState {}

class GameLoading extends GameState {}

class GamesLoaded extends GameState {
  final List<GameModel> games;

  const GamesLoaded(this.games);

  @override
  List<Object?> get props => [games];
}

class GameCreated extends GameState {
  final GameModel game;

  const GameCreated(this.game);

  @override
  List<Object?> get props => [game];
}

class GameJoined extends GameState {
  final GameModel game;

  const GameJoined(this.game);

  @override
  List<Object?> get props => [game];
}

class GameError extends GameState {
  final String message;

  const GameError(this.message);

  @override
  List<Object?> get props => [message];
}

// Bloc
class GameBloc extends Bloc<GameEvent, GameState> {
  final GameRepository gameRepository;
  final String serverId;
  final String username;
  StreamSubscription? _gamesSubscription;

  GameBloc({
    required this.gameRepository,
    required this.serverId,
    required this.username,
  }) : super(GameInitial()) {
    on<LoadGames>(_onLoadGames);
    on<CreateGame>(_onCreateGame);
    on<JoinGame>(_onJoinGame);
    on<MakeMove>(_onMakeMove);
    on<GamesUpdated>(_onGamesUpdated);
  }

  Future<void> _onLoadGames(LoadGames event, Emitter<GameState> emit) async {
    emit(GameLoading());

    _gamesSubscription?.cancel();
    _gamesSubscription = gameRepository
        .getGamesStream(serverId)
        .listen((games) => add(GamesUpdated(games)));
  }

  void _onGamesUpdated(GamesUpdated event, Emitter<GameState> emit) {
    emit(GamesLoaded(event.games));
  }

  Future<void> _onCreateGame(CreateGame event, Emitter<GameState> emit) async {
    emit(GameLoading());
    try {
      final game = await gameRepository.createGame(
        serverId: serverId,
        type: event.type,
        username: username,
      );
      emit(GameCreated(game));
    } catch (e) {
      emit(GameError(e.toString()));
    }
  }

  Future<void> _onJoinGame(JoinGame event, Emitter<GameState> emit) async {
    try {
      await gameRepository.joinGame(
        serverId: serverId,
        gameId: event.gameId,
        username: username,
      );
      // The game will be updated via the stream
      final games = await gameRepository.getGamesStream(serverId).first;
      final game = games.firstWhere((g) => g.id == event.gameId);
      emit(GameJoined(game));
    } catch (e) {
      emit(GameError(e.toString()));
    }
  }

  Future<void> _onMakeMove(MakeMove event, Emitter<GameState> emit) async {
    try {
      await gameRepository.makeMove(
        serverId: serverId,
        gameId: event.gameId,
        newState: event.move,
      );
    } catch (e) {
      emit(GameError(e.toString()));
    }
  }

  @override
  Future<void> close() {
    _gamesSubscription?.cancel();
    return super.close();
  }
}
