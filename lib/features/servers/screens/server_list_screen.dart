import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../bloc/server_bloc.dart';
import '../../../core/session/server_session.dart';
import '../../../data/models/server_model.dart';
import '../../../data/repositories/server_repository.dart';
import '../../../features/auth/bloc/auth_bloc.dart';
import '../../../features/chat/screens/chat_screen.dart';
import '../../../features/settings/bloc/theme_bloc.dart';
import '../../../shared/widgets/countdown_timer.dart';
import 'create_server_screen.dart';
import 'join_server_screen.dart';

class ServerListScreen extends StatelessWidget {
  const ServerListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ServerBloc(
        serverRepository: context.read<ServerRepository>(),
      )..add(LoadNearbyServers()),
      child: const _ServerListView(),
    );
  }
}

class _ServerListView extends StatelessWidget {
  const _ServerListView();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // App bar
            SliverAppBar(
              expandedHeight: 120,
              floating: true,
              pinned: true,
              backgroundColor: colorScheme.surface,
              flexibleSpace: FlexibleSpaceBar(
                title: Text(
                  'Nearby Servers',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                titlePadding: const EdgeInsets.only(left: 16, bottom: 16),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.brightness_6),
                  onPressed: () => context.read<ThemeBloc>().add(ToggleTheme()),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: () => context.read<ServerBloc>().add(RefreshServers()),
                ),
                IconButton(
                  icon: const Icon(Icons.logout),
                  tooltip: 'Logout',
                  onPressed: () => _confirmLogout(context),
                ),
              ],
            ),
            
            // Content
            BlocConsumer<ServerBloc, ServerState>(
              listener: (context, state) {
                if (state is ServerCreated) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => JoinServerScreen(
                        server: state.server,
                        isCreator: true,
                      ),
                    ),
                  );
                } else if (state is ServerError) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(state.message)),
                  );
                }
              },
              builder: (context, state) {
                if (state is ServerLoading) {
                  return const SliverFillRemaining(
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                if (state is ServersLoaded) {
                  if (state.servers.isEmpty) {
                    return SliverFillRemaining(
                      child: _buildEmptyState(context),
                    );
                  }

                  return SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final server = state.servers[index];
                          return _ServerCard(server: server)
                              .animate()
                              .fadeIn(delay: (50 * index).ms)
                              .slideX(begin: 0.1);
                        },
                        childCount: state.servers.length,
                      ),
                    ),
                  );
                }

                return const SliverFillRemaining(
                  child: Center(child: Text('No servers found')),
                );
              },
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const CreateServerScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Create Server'),
      ).animate().fadeIn().scale(),
    );
  }

  void _confirmLogout(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.logout, color: cs.error, size: 24),
            const SizedBox(width: 10),
            const Text('Log Out'),
          ],
        ),
        content: const Text(
          'Are you sure you want to log out?\nYou will need to sign in again to use GeoChat.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: cs.error),
            onPressed: () {
              Navigator.pop(dialogContext);
              context.read<AuthBloc>().add(SignOutRequested());
            },
            child: const Text('Log Out'),
          ),
        ],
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
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.explore_off,
              size: 48,
              color: colorScheme.primary,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'No servers nearby',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Create one to get started!',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
        ],
      ).animate().fadeIn().scale(),
    );
  }
}

class _ServerCard extends StatelessWidget {
  final ServerModel server;

  const _ServerCard({required this.server});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _handleTap(context),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Server icon
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(server.theme.primaryColor),
                      Color(server.theme.primaryColor).withOpacity(0.7),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.group,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              
              // Server info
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
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.people,
                          size: 16,
                          color: colorScheme.onSurface.withOpacity(0.6),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${server.memberCount} members',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              // Countdown timer
              CountdownTimer(expiresAt: server.expiresAt),
              
              const SizedBox(width: 8),
              
              Icon(
                Icons.chevron_right,
                color: colorScheme.onSurface.withOpacity(0.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
  void _handleTap(BuildContext context) {
    if (ServerSession.isIn(server.id)) {
      // ── Resume: same server, same username — skip username screen ──
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            server: server,
            username: ServerSession.username!,
          ),
        ),
      );
    } else {
      // ── If in a different server, leave it first ──
      if (ServerSession.hasSession) {
        context.read<ServerRepository>().leaveServer(
          ServerSession.serverId!,
          ServerSession.username!,
        );
        ServerSession.clear();
      }
      // ── Go to username screen for new server ──
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => JoinServerScreen(server: server),
        ),
      );
    }
  }
}
