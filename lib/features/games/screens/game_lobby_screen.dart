import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../bloc/game_bloc.dart';
import '../../../data/models/server_model.dart';
import '../../../data/models/game_model.dart';
import '../../../data/repositories/game_repository.dart';
import 'tictactoe_screen.dart';
import 'rps_screen.dart';
import 'quiz_screen.dart';

class GameLobbyScreen extends StatelessWidget {
  final ServerModel server;
  final String username;

  const GameLobbyScreen({
    super.key,
    required this.server,
    required this.username,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => GameBloc(
        gameRepository: GameRepository(),
        serverId: server.id,
        username: username,
      )..add(LoadGames()),
      child: _GameLobbyView(server: server, username: username),
    );
  }
}

class _GameLobbyView extends StatelessWidget {
  final ServerModel server;
  final String username;

  const _GameLobbyView({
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
        title: const Text('Games'),
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Create game section
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Start a Game',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _GameCard(
                            icon: Icons.grid_3x3,
                            title: 'Tic Tac Toe',
                            color: Colors.blue,
                            onTap: () => _createGame(context, GameType.tictactoe),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _GameCard(
                            icon: Icons.back_hand,
                            title: 'Rock Paper\nScissors',
                            color: Colors.orange,
                            onTap: () => _createGame(context, GameType.rps),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _GameCard(
                            icon: Icons.quiz,
                            title: 'Quiz / Poll',
                            color: Colors.purple,
                            onTap: () => _createGame(context, GameType.quiz),
                          ),
                        ),
                      ],
                    ).animate().fadeIn().slideY(begin: 0.1),
                  ],
                ),
              ),
            ),
            
            // Active games
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                child: Text(
                  'Active Games',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            
            BlocConsumer<GameBloc, GameState>(
              listener: (context, state) {
                if (state is GameCreated) {
                  _navigateToGame(context, state.game);
                } else if (state is GameJoined) {
                  _navigateToGame(context, state.game);
                } else if (state is GameError) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(state.message)),
                  );
                }
              },
              builder: (context, state) {
                if (state is GameLoading) {
                  return const SliverFillRemaining(
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                if (state is GamesLoaded) {
                  if (state.games.isEmpty) {
                    return SliverToBoxAdapter(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(40),
                          child: Column(
                            children: [
                              Icon(
                                Icons.games_outlined,
                                size: 64,
                                color: colorScheme.onSurface.withOpacity(0.3),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No active games',
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: colorScheme.onSurface.withOpacity(0.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }

                  return SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final game = state.games[index];
                          return _ActiveGameCard(
                            game: game,
                            serverColor: serverColor,
                            onJoin: () => _joinGame(context, game),
                            onView: () => _navigateToGame(context, game),
                          ).animate().fadeIn(delay: (50 * index).ms);
                        },
                        childCount: state.games.length,
                      ),
                    ),
                  );
                }

                return const SliverToBoxAdapter(child: SizedBox.shrink());
              },
            ),
          ],
        ),
      ),
    );
  }

  void _createGame(BuildContext context, GameType type) {
    context.read<GameBloc>().add(CreateGame(type: type));
  }

  void _joinGame(BuildContext context, GameModel game) {
    context.read<GameBloc>().add(JoinGame(gameId: game.id));
  }

  void _navigateToGame(BuildContext context, GameModel game) {
    Widget screen;
    switch (game.type) {
      case GameType.tictactoe:
        screen = TicTacToeScreen(game: game, server: server, username: username);
        break;
      case GameType.rps:
        screen = RpsScreen(game: game, server: server, username: username);
        break;
      case GameType.quiz:
        screen = QuizScreen(game: game, server: server, username: username);
        break;
    }

    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }
}

class _GameCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;

  const _GameCard({
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: Colors.white, size: 24),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveGameCard extends StatelessWidget {
  final GameModel game;
  final Color serverColor;
  final VoidCallback onJoin;
  final VoidCallback onView;

  const _ActiveGameCard({
    required this.game,
    required this.serverColor,
    required this.onJoin,
    required this.onView,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final gameInfo = _getGameInfo();
    final canJoin = game.players.length < 2 && game.status == GameStatus.waiting;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: gameInfo.color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(gameInfo.icon, color: gameInfo.color),
        ),
        title: Text(
          gameInfo.name,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          '${game.players.length}/2 players • ${game.status.name}',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurface.withOpacity(0.6),
          ),
        ),
        trailing: canJoin
            ? FilledButton(
                onPressed: onJoin,
                style: FilledButton.styleFrom(
                  backgroundColor: serverColor,
                ),
                child: const Text('Join'),
              )
            : OutlinedButton(
                onPressed: onView,
                child: const Text('View'),
              ),
      ),
    );
  }

  ({String name, IconData icon, Color color}) _getGameInfo() {
    switch (game.type) {
      case GameType.tictactoe:
        return (name: 'Tic Tac Toe', icon: Icons.grid_3x3, color: Colors.blue);
      case GameType.rps:
        return (name: 'Rock Paper Scissors', icon: Icons.back_hand, color: Colors.orange);
      case GameType.quiz:
        return (name: 'Quiz / Poll', icon: Icons.quiz, color: Colors.purple);
    }
  }
}
