import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../data/models/message_model.dart';
import '../../../data/models/member_model.dart';
import '../../../data/repositories/chat_repository.dart';
import '../../../data/repositories/server_repository.dart';
import '../../../core/session/server_session.dart';

// Events
abstract class ChatEvent extends Equatable {
  const ChatEvent();

  @override
  List<Object?> get props => [];
}

class LoadChat extends ChatEvent {
  final String serverId;
  final String username;

  const LoadChat({
    required this.serverId,
    required this.username,
  });

  @override
  List<Object?> get props => [serverId, username];
}

class LeaveServer extends ChatEvent {}

class SendMessage extends ChatEvent {
  final String content;
  final MessageType type;
  final String? mediaUrl;

  const SendMessage({
    required this.content,
    this.type = MessageType.text,
    this.mediaUrl,
  });

  @override
  List<Object?> get props => [content, type, mediaUrl];
}

class UpdateTypingStatus extends ChatEvent {
  final bool isTyping;
  const UpdateTypingStatus(this.isTyping);

  @override
  List<Object?> get props => [isTyping];
}

class LoadMoreMessages extends ChatEvent {}

class MessagesUpdated extends ChatEvent {
  final List<MessageModel> messages;
  const MessagesUpdated(this.messages);

  @override
  List<Object?> get props => [messages];
}

class MembersUpdated extends ChatEvent {
  final List<MemberModel> members;
  const MembersUpdated(this.members);

  @override
  List<Object?> get props => [members];
}

// States
abstract class ChatState extends Equatable {
  const ChatState();

  @override
  List<Object?> get props => [];
}

class ChatInitial extends ChatState {}

class ChatLoading extends ChatState {}

class ChatLoaded extends ChatState {
  final String serverId;
  final String username;
  final List<MessageModel> messages;
  final List<MemberModel> members;
  final bool isLoadingMore;
  final bool hasMoreMessages;

  const ChatLoaded({
    required this.serverId,
    required this.username,
    required this.messages,
    required this.members,
    this.isLoadingMore = false,
    this.hasMoreMessages = true,
  });

  List<MemberModel> get typingUsers => 
      members.where((m) => m.isTyping && m.username != username).toList();

  List<MemberModel> get onlineUsers => 
      members.where((m) => m.isOnline).toList();

  ChatLoaded copyWith({
    String? serverId,
    String? username,
    List<MessageModel>? messages,
    List<MemberModel>? members,
    bool? isLoadingMore,
    bool? hasMoreMessages,
  }) {
    return ChatLoaded(
      serverId: serverId ?? this.serverId,
      username: username ?? this.username,
      messages: messages ?? this.messages,
      members: members ?? this.members,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMoreMessages: hasMoreMessages ?? this.hasMoreMessages,
    );
  }

  @override
  List<Object?> get props => [
        serverId,
        username,
        messages,
        members,
        isLoadingMore,
        hasMoreMessages,
      ];
}

class ChatError extends ChatState {
  final String message;
  const ChatError(this.message);

  @override
  List<Object?> get props => [message];
}

// Bloc
class ChatBloc extends Bloc<ChatEvent, ChatState> {
  final ChatRepository chatRepository;
  final ServerRepository serverRepository;

  StreamSubscription? _messagesSubscription;
  StreamSubscription? _membersSubscription;
  Timer? _typingTimer;

  ChatBloc({
    required this.chatRepository,
    required this.serverRepository,
  }) : super(ChatInitial()) {
    on<LoadChat>(_onLoadChat);
    on<LeaveServer>(_onLeaveServer);
    on<SendMessage>(_onSendMessage);
    on<UpdateTypingStatus>(_onUpdateTypingStatus);
    on<LoadMoreMessages>(_onLoadMoreMessages);
    on<MessagesUpdated>(_onMessagesUpdated);
    on<MembersUpdated>(_onMembersUpdated);
  }

  Future<void> _onLoadChat(LoadChat event, Emitter<ChatState> emit) async {
    emit(ChatLoading());

    try {
      // The user already joined in ServerBloc — just mark them online.
      await serverRepository.updateOnlineStatus(event.serverId, true);

      // Subscribe to real-time message stream
      _messagesSubscription = chatRepository
          .getMessagesStream(event.serverId)
          .listen((messages) => add(MessagesUpdated(messages)));

      // Subscribe to real-time members stream
      _membersSubscription = serverRepository
          .getMembersStream(event.serverId)
          .listen((members) => add(MembersUpdated(members)));

      emit(ChatLoaded(
        serverId: event.serverId,
        username: event.username,
        messages: const [],
        members: const [],
      ));
    } catch (e) {
      emit(ChatError(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> _onLeaveServer(
    LeaveServer event,
    Emitter<ChatState> emit,
  ) async {
    if (state is! ChatLoaded) return;
    final currentState = state as ChatLoaded;
    try {
      await serverRepository.updateTypingStatus(currentState.serverId, false);
      await serverRepository.leaveServer(
        currentState.serverId,
        currentState.username,
      );
      ServerSession.clear(); // Clear in-memory session
    } catch (_) {}
  }

  Future<void> _onSendMessage(SendMessage event, Emitter<ChatState> emit) async {
    if (state is! ChatLoaded) return;
    final currentState = state as ChatLoaded;

    try {
      await chatRepository.sendMessage(
        serverId: currentState.serverId,
        content: event.content,
        username: currentState.username,
        type: event.type,
        mediaUrl: event.mediaUrl,
      );

      // Stop typing indicator
      await serverRepository.updateTypingStatus(currentState.serverId, false);
    } catch (e) {
      emit(ChatError(e.toString()));
    }
  }

  Future<void> _onUpdateTypingStatus(
    UpdateTypingStatus event,
    Emitter<ChatState> emit,
  ) async {
    if (state is! ChatLoaded) return;
    final currentState = state as ChatLoaded;

    await serverRepository.updateTypingStatus(currentState.serverId, event.isTyping);

    // Auto-stop typing after 3 seconds
    _typingTimer?.cancel();
    if (event.isTyping) {
      _typingTimer = Timer(const Duration(seconds: 3), () {
        add(const UpdateTypingStatus(false));
      });
    }
  }

  Future<void> _onLoadMoreMessages(
    LoadMoreMessages event,
    Emitter<ChatState> emit,
  ) async {
    if (state is! ChatLoaded) return;
    final currentState = state as ChatLoaded;

    if (currentState.isLoadingMore || 
        !currentState.hasMoreMessages ||
        currentState.messages.isEmpty) {
      return;
    }

    emit(currentState.copyWith(isLoadingMore: true));

    try {
      final oldestMessage = currentState.messages.last;
      final moreMessages = await chatRepository.loadMoreMessages(
        currentState.serverId,
        oldestMessage.createdAt,
      );

      emit(currentState.copyWith(
        messages: [...currentState.messages, ...moreMessages],
        isLoadingMore: false,
        hasMoreMessages: moreMessages.isNotEmpty,
      ));
    } catch (e) {
      emit(currentState.copyWith(isLoadingMore: false));
    }
  }

  void _onMessagesUpdated(MessagesUpdated event, Emitter<ChatState> emit) {
    if (state is ChatLoaded) {
      emit((state as ChatLoaded).copyWith(messages: event.messages));
    }
  }

  void _onMembersUpdated(MembersUpdated event, Emitter<ChatState> emit) {
    if (state is ChatLoaded) {
      emit((state as ChatLoaded).copyWith(members: event.members));
    }
  }

  @override
  Future<void> close() async {
    if (state is ChatLoaded) {
      final currentState = state as ChatLoaded;
      // Mark as offline when bloc is disposed (app goes to background/screen closes)
      try {
        await serverRepository.updateOnlineStatus(currentState.serverId, false);
      } catch (_) {}
    }
    _messagesSubscription?.cancel();
    _membersSubscription?.cancel();
    _typingTimer?.cancel();
    return super.close();
  }
}
