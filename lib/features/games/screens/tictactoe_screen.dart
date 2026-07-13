import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../data/models/game_model.dart';
import '../../../data/models/server_model.dart';
import '../../../data/repositories/game_repository.dart';

class TicTacToeScreen extends StatefulWidget {
  final GameModel game;
  final ServerModel server;
  final String username;

  const TicTacToeScreen({
    super.key,
    required this.game,
    required this.server,
    required this.username,
  });

  @override
  State<TicTacToeScreen> createState() => _TicTacToeScreenState();
}

class _TicTacToeScreenState extends State<TicTacToeScreen> {
  late GameModel _game;
  StreamSubscription? _gameSubscription;
  final _gameRepository = GameRepository();

  @override
  void initState() {
    super.initState();
    _game = widget.game;
    _subscribeToGame();
  }

  void _subscribeToGame() {
    _gameSubscription = _gameRepository
        .getGameStream(widget.server.id, widget.game.id)
        .listen((game) {
          if (game != null && mounted) {
            setState(() => _game = game);
          }
        });
  }

  @override
  void dispose() {
    _gameSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final serverColor = Color(widget.server.theme.primaryColor);
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final isMyTurn = _game.currentTurn == currentUserId;
    final rawBoard =
        (_game.state['board'] as List<dynamic>?) ?? List.filled(9, null);
    final board = rawBoard.map((e) => e as String?).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tic Tac Toe'),
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              // Players
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _PlayerCard(
                    username: _game.players.isNotEmpty
                        ? _game.players[0].username
                        : 'Waiting...',
                    symbol: 'X',
                    isActive:
                        _game.currentTurn ==
                        (_game.players.isNotEmpty
                            ? _game.players[0].odavod
                            : ''),
                    color: Colors.blue,
                  ),
                  Text(
                    'VS',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface.withOpacity(0.5),
                    ),
                  ),
                  _PlayerCard(
                    username: _game.players.length > 1
                        ? _game.players[1].username
                        : 'Waiting...',
                    symbol: 'O',
                    isActive:
                        _game.currentTurn ==
                        (_game.players.length > 1
                            ? _game.players[1].odavod
                            : ''),
                    color: Colors.red,
                  ),
                ],
              ),

              const SizedBox(height: 32),

              // Status
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: serverColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _getStatusText(),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: serverColor,
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Board
              Expanded(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                          ),
                      itemCount: 9,
                      itemBuilder: (context, index) {
                        return _Cell(
                          value: board[index],
                          enabled:
                              isMyTurn &&
                              _game.status == GameStatus.active &&
                              board[index] == null,
                          onTap: () => _makeMove(index),
                          serverColor: serverColor,
                        );
                      },
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Play again button (if game is finished)
              if (_game.status == GameStatus.finished)
                FilledButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Back to Lobby'),
                  style: FilledButton.styleFrom(backgroundColor: serverColor),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _getStatusText() {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    if (_game.status == GameStatus.waiting) {
      return 'Waiting for opponent...';
    }

    if (_game.status == GameStatus.finished) {
      if (_game.winner == null || _game.winner == 'draw') {
        return "It's a draw! 🤝";
      }
      return _game.winner == currentUserId ? 'You won! 🎉' : 'You lost! 😞';
    }

    return _game.currentTurn == currentUserId
        ? 'Your turn!'
        : "Opponent's turn...";
  }

  Future<void> _makeMove(int index) async {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) return;
    if (_game.players.length < 2) return; // need two players to play

    final rawBoard =
        (_game.state['board'] as List<dynamic>?) ?? List.filled(9, null);
    final board = rawBoard.map((e) => e as String?).toList();

    final isPlayer1 = _game.players[0].odavod == currentUserId;
    final symbol = isPlayer1 ? 'X' : 'O';
    board[index] = symbol;

    final winnerSymbol = _checkWinner(board);
    final isDraw = winnerSymbol == null && board.every((cell) => cell != null);

    // Determine winner UID (or 'draw' for a tie, null if game continues)
    String? winnerValue;
    if (winnerSymbol != null) {
      winnerValue = winnerSymbol == 'X'
          ? _game.players[0].odavod
          : _game.players[1].odavod;
    } else if (isDraw) {
      winnerValue = 'draw';
    }

    // Switch turn only if the game is still going
    final nextTurn = (winnerValue == null)
        ? (isPlayer1 ? _game.players[1].odavod : _game.players[0].odavod)
        : null;

    await _gameRepository.makeMove(
      serverId: widget.server.id,
      gameId: widget.game.id,
      newState: {'board': board, 'moves': (_game.state['moves'] ?? 0) + 1},
      nextTurn: nextTurn,
      winner: winnerValue,
    );
  }

  String? _checkWinner(List<String?> board) {
    const winPatterns = [
      [0, 1, 2], [3, 4, 5], [6, 7, 8], // Rows
      [0, 3, 6], [1, 4, 7], [2, 5, 8], // Columns
      [0, 4, 8], [2, 4, 6], // Diagonals
    ];

    for (final pattern in winPatterns) {
      if (board[pattern[0]] != null &&
          board[pattern[0]] == board[pattern[1]] &&
          board[pattern[1]] == board[pattern[2]]) {
        return board[pattern[0]];
      }
    }
    return null;
  }
}

class _PlayerCard extends StatelessWidget {
  final String username;
  final String symbol;
  final bool isActive;
  final Color color;

  const _PlayerCard({
    required this.username,
    required this.symbol,
    required this.isActive,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isActive ? color.withOpacity(0.1) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: isActive ? Border.all(color: color, width: 2) : null,
      ),
      child: Column(
        children: [
          Text(
            symbol,
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            username,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  final String? value;
  final bool enabled;
  final VoidCallback onTap;
  final Color serverColor;

  const _Cell({
    required this.value,
    required this.enabled,
    required this.onTap,
    required this.serverColor,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isX = value == 'X';
    final isO = value == 'O';
    final hasValue = isX || isO;

    final cellColor = isX
        ? Colors.blue
        : isO
        ? Colors.red
        : colorScheme.surfaceContainerHigh;

    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: cellColor,
          borderRadius: BorderRadius.circular(12),
          border: hasValue
              ? null
              : Border.all(color: colorScheme.outlineVariant, width: 1.5),
          boxShadow: hasValue
              ? [
                  BoxShadow(
                    color: cellColor.withOpacity(0.5),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Center(
          child: hasValue
              ? Text(
                  value!,
                  style: const TextStyle(
                    fontSize: 52,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    height: 1,
                  ),
                )
              : enabled
              ? Icon(
                  Icons.add,
                  color: colorScheme.onSurface.withOpacity(0.15),
                  size: 28,
                )
              : null,
        ),
      ),
    );
  }
}
