import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../data/models/message_model.dart';

class MessageBubble extends StatelessWidget {
  final MessageModel message;
  final bool isMe;
  final bool isCreator;
  final Color serverColor;
  final VoidCallback onReport;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    required this.isCreator,
    required this.serverColor,
    required this.onReport,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: isMe ? null : onReport,
        child: Container(
          margin: EdgeInsets.only(
            left: isMe ? 64 : 0,
            right: isMe ? 0 : 64,
            top: 4,
            bottom: 4,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isMe 
                ? serverColor
                : colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(isMe ? 16 : 4),
              bottomRight: Radius.circular(isMe ? 4 : 16),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Username row (for others' messages)
              if (!isMe) ...[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isCreator)
                      const Text('👑 ', style: TextStyle(fontSize: 12)),
                    Text(
                      message.username,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: isCreator
                            ? const Color(0xFFFFB300) // gold for creator
                            : serverColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
              ],
              // Crown indicator for my own messages when I'm the creator
              if (isMe && isCreator) ...[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('👑', style: TextStyle(fontSize: 10)),
                    const SizedBox(width: 4),
                    Text(
                      'Creator',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: Colors.white.withOpacity(0.8),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
              ],
              
              // Message content
              Text(
                message.content,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isMe ? Colors.white : colorScheme.onSurface,
                ),
              ),
              
              const SizedBox(height: 4),
              
              // Timestamp
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _formatTime(message.createdAt),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: isMe 
                          ? Colors.white.withOpacity(0.7) 
                          : colorScheme.onSurface.withOpacity(0.5),
                    ),
                  ),
                  if (isMe) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.done_all,
                      size: 14,
                      color: Colors.white.withOpacity(0.7),
                    ),
                  ],
                ],
              ),
              
              // Reactions
              if (message.reactions.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 4,
                  children: _buildReactions(context),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildReactions(BuildContext context) {
    final reactionCounts = <String, int>{};
    for (final reaction in message.reactions) {
      reactionCounts[reaction.emoji] = (reactionCounts[reaction.emoji] ?? 0) + 1;
    }

    return reactionCounts.entries.map((entry) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.2),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          '${entry.key} ${entry.value}',
          style: const TextStyle(fontSize: 12),
        ),
      );
    }).toList();
  }

  String _formatTime(DateTime dateTime) {
    return DateFormat.jm().format(dateTime);
  }
}
