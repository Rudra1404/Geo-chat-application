import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../bloc/chat_bloc.dart';
import '../widgets/message_bubble.dart';
import '../widgets/message_input.dart';
import '../widgets/typing_indicator.dart';
import '../widgets/online_users_list.dart';
import '../../../data/models/message_model.dart';
import '../../../data/models/server_model.dart';
import '../../../data/models/member_model.dart';
import '../../../data/repositories/chat_repository.dart';
import '../../../data/repositories/server_repository.dart';
import '../../../shared/widgets/countdown_timer.dart';
import '../../games/screens/game_lobby_screen.dart';

class ChatScreen extends StatelessWidget {
  final ServerModel server;
  final String username;

  const ChatScreen({
    super.key,
    required this.server,
    required this.username,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ChatBloc(
        chatRepository: ChatRepository(),
        serverRepository: context.read<ServerRepository>(),
      )..add(LoadChat(serverId: server.id, username: username)),
      child: _ChatView(server: server, username: username),
    );
  }
}

class _ChatView extends StatelessWidget {
  final ServerModel server;
  final String username;

  const _ChatView({
    required this.server,
    required this.username,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final serverColor = Color(server.theme.primaryColor);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: BlocBuilder<ChatBloc, ChatState>(
          builder: (context, state) {
            final onlineCount = state is ChatLoaded 
                ? state.onlineUsers.length 
                : 0;
            
            return Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: serverColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.group,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        server.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '$onlineCount online',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        actions: [
          CountdownTimer(expiresAt: server.expiresAt),
          const SizedBox(width: 8),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            itemBuilder: (context) => <PopupMenuEntry<String>>[
              PopupMenuItem(
                value: 'games',
                child: Row(
                  children: [
                    Icon(Icons.games, color: colorScheme.primary),
                    const SizedBox(width: 12),
                    const Text('Games'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'members',
                child: Row(
                  children: [
                    Icon(Icons.people, color: colorScheme.primary),
                    const SizedBox(width: 12),
                    const Text('Members'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'leave',
                child: Row(
                  children: [
                    Icon(Icons.exit_to_app, color: colorScheme.error),
                    const SizedBox(width: 12),
                    Text('Leave', style: TextStyle(color: colorScheme.error)),
                  ],
                ),
              ),
            ],
            onSelected: (String value) => _handleMenuAction(context, value),
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          color: colorScheme.surface,
        ),
        child: Column(
          children: [
            // Typing indicator
            BlocBuilder<ChatBloc, ChatState>(
              builder: (context, state) {
                if (state is ChatLoaded && state.typingUsers.isNotEmpty) {
                  return TypingIndicator(
                    users: state.typingUsers,
                    serverColor: serverColor,
                  ).animate().fadeIn().slideY(begin: -0.5);
                }
                return const SizedBox.shrink();
              },
            ),
            
            // Messages
            Expanded(
              child: BlocBuilder<ChatBloc, ChatState>(
                builder: (context, state) {
                  if (state is ChatLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  
                  if (state is ChatLoaded) {
                    if (state.messages.isEmpty) {
                      return _buildEmptyState(context);
                    }
                    
                    return NotificationListener<ScrollNotification>(
                      onNotification: (notification) {
                        if (notification is ScrollEndNotification &&
                            notification.metrics.pixels >= 
                                notification.metrics.maxScrollExtent - 100) {
                          context.read<ChatBloc>().add(LoadMoreMessages());
                        }
                        return false;
                      },
                      child: ListView.builder(
                        reverse: true,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        itemCount: state.messages.length,
                        itemBuilder: (context, index) {
                          final message = state.messages[index];

                          // Render system messages (join/leave) as centered pills
                          if (message.type == MessageType.system) {
                            return _SystemMessagePill(content: message.content);
                          }

                          final isMe = message.username == username;
                          final isCreator = message.userId == server.creatorId;
                          
                          return MessageBubble(
                            message: message,
                            isMe: isMe,
                            isCreator: isCreator,
                            serverColor: serverColor,
                            onReport: () => _showReportDialog(context, message.id),
                          );
                        },
                      ),
                    );
                  }
                  
                  return const SizedBox.shrink();
                },
              ),
            ),
            
            // Input field
            MessageInput(
              serverColor: serverColor,
              onSend: (text) {
                context.read<ChatBloc>().add(SendMessage(content: text));
              },
              onTypingChanged: (isTyping) {
                context.read<ChatBloc>().add(UpdateTypingStatus(isTyping));
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withOpacity(0.3),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.chat_bubble_outline,
              size: 48,
              color: colorScheme.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'No messages yet',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Start the conversation!',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
        ],
      ).animate().fadeIn().scale(),
    );
  }

  void _handleMenuAction(BuildContext context, String action) {
    final chatBloc = context.read<ChatBloc>();
    
    switch (action) {
      case 'games':
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => GameLobbyScreen(
              server: server,
              username: username,
            ),
          ),
        );
        break;
      case 'members':
        if (chatBloc.state is ChatLoaded) {
          _showMembersSheet(context, (chatBloc.state as ChatLoaded).members);
        }
        break;
      case 'leave':
        _showLeaveConfirmation(context);
        break;
    }
  }

  void _showMembersSheet(BuildContext context, List<MemberModel> members) {
    showModalBottomSheet(
      context: context,
      builder: (_) => OnlineUsersList(
        members: members,
        serverColor: Color(server.theme.primaryColor),
        creatorId: server.creatorId,
      ),
    );
  }

  void _showLeaveConfirmation(BuildContext context) {
    final chatBloc = context.read<ChatBloc>();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave Server?'),
        content: const Text('You can rejoin later if the server is still active.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context); // close dialog
              chatBloc.add(LeaveServer()); // actually leave and delete member doc
              Navigator.pop(context); // go back to server list
            },
            child: const Text('Leave'),
          ),
        ],
      ),
    );
  }

  void _showReportDialog(BuildContext context, String messageId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Report Message'),
        content: const Text('Report this message as inappropriate?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Report submitted')),
              );
            },
            child: const Text('Report'),
          ),
        ],
      ),
    );
  }
}

/// Centered pill for system messages like "rudra joined" or "hi joined as qwe"
class _SystemMessagePill extends StatelessWidget {
  final String content;
  const _SystemMessagePill({required this.content});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: colorScheme.onSurface.withOpacity(0.08),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            content,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurface.withOpacity(0.55),
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
      ),
    );
  }
}
