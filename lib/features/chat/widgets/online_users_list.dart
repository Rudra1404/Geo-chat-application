import 'package:flutter/material.dart';

import '../../../data/models/member_model.dart';

class OnlineUsersList extends StatelessWidget {
  final List<MemberModel> members;
  final Color serverColor;
  final String creatorId;

  const OnlineUsersList({
    super.key,
    required this.members,
    required this.serverColor,
    required this.creatorId,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final onlineMembers = members.where((m) => m.isOnline).toList();
    final offlineMembers = members.where((m) => !m.isOnline).toList();

    return Container(
      padding: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: colorScheme.onSurface.withOpacity(0.2),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          
          // Title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Icon(Icons.people, color: serverColor),
                const SizedBox(width: 8),
                Text(
                  'Members',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Text(
                  '${members.length} total',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Online section
          if (onlineMembers.isNotEmpty) ...[
            _buildSection(
              context,
              'Online (${onlineMembers.length})',
              onlineMembers,
              true,
            ),
          ],
          
          // Offline section
          if (offlineMembers.isNotEmpty) ...[
            _buildSection(
              context,
              'Offline (${offlineMembers.length})',
              offlineMembers,
              false,
            ),
          ],
          
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildSection(
    BuildContext context,
    String title,
    List<MemberModel> members,
    bool isOnline,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Text(
            title,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: colorScheme.onSurface.withOpacity(0.6),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        ...members.map((member) => _MemberTile(
          member: member,
          isOnline: isOnline,
          serverColor: serverColor,
          isCreator: member.odavod == creatorId,
        )),
      ],
    );
  }
}

class _MemberTile extends StatelessWidget {
  final MemberModel member;
  final bool isOnline;
  final Color serverColor;
  final bool isCreator;

  const _MemberTile({
    required this.member,
    required this.isOnline,
    required this.serverColor,
    required this.isCreator,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListTile(
      leading: Stack(
        children: [
          CircleAvatar(
            backgroundColor: serverColor.withOpacity(isOnline ? 1 : 0.5),
            child: Text(
              member.username[0].toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (isOnline)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: Colors.green,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colorScheme.surface,
                    width: 2,
                  ),
                ),
              ),
            ),
        ],
      ),
      title: Row(
        children: [
          if (isCreator)
            const Text('👑 ', style: TextStyle(fontSize: 14)),
          Expanded(
            child: Text(
              member.username,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: isOnline 
                    ? colorScheme.onSurface 
                    : colorScheme.onSurface.withOpacity(0.5),
                fontWeight: isCreator ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          if (isCreator)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFFFB300).withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFFB300).withOpacity(0.4)),
              ),
              child: const Text(
                'Creator',
                style: TextStyle(
                  fontSize: 11,
                  color: Color(0xFFFFB300),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      subtitle: member.isTyping
          ? Text(
              'typing...',
              style: TextStyle(
                color: serverColor,
                fontStyle: FontStyle.italic,
              ),
            )
          : null,
    );
  }
}
