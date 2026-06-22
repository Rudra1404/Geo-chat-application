import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../data/models/server_model.dart';
import '../../../data/repositories/server_repository.dart';
import '../../../core/session/server_session.dart';

// Events
abstract class ServerEvent extends Equatable {
  const ServerEvent();

  @override
  List<Object?> get props => [];
}

class LoadNearbyServers extends ServerEvent {}

class RefreshServers extends ServerEvent {}

class CreateServer extends ServerEvent {
  final String name;
  final ServerTheme theme;

  const CreateServer({
    required this.name,
    this.theme = const ServerTheme(),
  });

  @override
  List<Object?> get props => [name, theme];
}

class JoinServer extends ServerEvent {
  final String serverId;
  final String username;

  const JoinServer({
    required this.serverId,
    required this.username,
  });

  @override
  List<Object?> get props => [serverId, username];
}

class LeaveServer extends ServerEvent {
  final String serverId;
  final String username;

  const LeaveServer(this.serverId, this.username);

  @override
  List<Object?> get props => [serverId, username];
}

// States
abstract class ServerState extends Equatable {
  const ServerState();

  @override
  List<Object?> get props => [];
}

class ServerInitial extends ServerState {}

class ServerLoading extends ServerState {}

class ServersLoaded extends ServerState {
  final List<ServerModel> servers;

  const ServersLoaded(this.servers);

  @override
  List<Object?> get props => [servers];
}

class ServerCreated extends ServerState {
  final ServerModel server;

  const ServerCreated(this.server);

  @override
  List<Object?> get props => [server];
}

class ServerJoined extends ServerState {
  final String serverId;
  final String username;

  const ServerJoined({
    required this.serverId,
    required this.username,
  });

  @override
  List<Object?> get props => [serverId, username];
}

class ServerError extends ServerState {
  final String message;

  const ServerError(this.message);

  @override
  List<Object?> get props => [message];
}

// Bloc
class ServerBloc extends Bloc<ServerEvent, ServerState> {
  final ServerRepository serverRepository;
  Timer? _refreshTimer;

  ServerBloc({required this.serverRepository}) : super(ServerInitial()) {
    on<LoadNearbyServers>(_onLoadNearbyServers);
    on<RefreshServers>(_onRefreshServers);
    on<CreateServer>(_onCreateServer);
    on<JoinServer>(_onJoinServer);
    on<LeaveServer>(_onLeaveServer);

    // Auto-refresh servers every 30 seconds
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => add(RefreshServers()),
    );
  }

  Future<void> _onLoadNearbyServers(
    LoadNearbyServers event,
    Emitter<ServerState> emit,
  ) async {
    emit(ServerLoading());
    try {
      final servers = await serverRepository.discoverNearbyServers();
      emit(ServersLoaded(servers));
    } catch (e) {
      emit(ServerError(e.toString()));
    }
  }

  Future<void> _onRefreshServers(
    RefreshServers event,
    Emitter<ServerState> emit,
  ) async {
    try {
      final servers = await serverRepository.discoverNearbyServers();
      emit(ServersLoaded(servers));
    } catch (e) {
      // Silently fail on refresh errors
    }
  }

  Future<void> _onCreateServer(
    CreateServer event,
    Emitter<ServerState> emit,
  ) async {
    emit(ServerLoading());
    try {
      final position = await serverRepository.locationService.getCurrentLocation();
      final server = await serverRepository.createServer(
        name: event.name,
        latitude: position.latitude,
        longitude: position.longitude,
        theme: event.theme,
      );
      emit(ServerCreated(server));
    } catch (e) {
      emit(ServerError(e.toString()));
    }
  }

  Future<void> _onJoinServer(
    JoinServer event,
    Emitter<ServerState> emit,
  ) async {
    emit(ServerLoading());
    try {
      await serverRepository.joinServer(event.serverId, event.username);
      emit(ServerJoined(serverId: event.serverId, username: event.username));
    } catch (e) {
      emit(ServerError(e.toString()));
    }
  }

  Future<void> _onLeaveServer(
    LeaveServer event,
    Emitter<ServerState> emit,
  ) async {
    try {
      await serverRepository.leaveServer(event.serverId, event.username);
      ServerSession.clear();
      add(LoadNearbyServers());
    } catch (e) {
      emit(ServerError(e.toString()));
    }
  }

  @override
  Future<void> close() {
    _refreshTimer?.cancel();
    return super.close();
  }
}
