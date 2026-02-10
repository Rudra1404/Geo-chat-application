import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../data/models/game_model.dart';
import '../../../data/models/server_model.dart';
import '../../../data/repositories/game_repository.dart';

class RpsScreen extends StatefulWidget {
  final GameModel game;
  final ServerModel server;
  final String username;

  const RpsScreen({
    super.key,
    required this.game,
    required this.server,
    required this.username,
  });

  @override
  State<RpsScreen> createState() => _RpsScreenState();
}

class _RpsScreenState extends State<RpsScreen> {
  late GameModel _game;
  StreamSubscription? _gameSubscription;
  final _gameRepository = GameRepository();
  String? _myChoice;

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
        _checkRoundComplete();
      }
    });
  }

  void _checkRoundComplete() {
    final state = _game.state;
    if (state['player1Choice'] != null && state['player2Choice'] != null) {
      // Both players have chosen, show result
      _showRoundResult(state['player1Choice'], state['player2Choice']);
    }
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
    
    final isPlayer1 = _game.players.isNotEmpty && _game.players[0].odavod == currentUserId;
    final myChoiceKey = isPlayer1 ? 'player1Choice' : 'player2Choice';
    final opponentChoiceKey = isPlayer1 ? 'player2Choice' : 'player1Choice';
    final myChoice = _game.state[myChoiceKey];
    final opponentChoice = _game.state[opponentChoiceKey];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rock Paper Scissors'),
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              // Status
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color: serverColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _getStatusText(myChoice, opponentChoice),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: serverColor,
                  ),
                ),
              ),
              
              const SizedBox(height: 40),
              
              // Opponent's choice
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: opponentChoice != null && myChoice != null
                      ? Text(
                          _getEmoji(opponentChoice),
                          style: const TextStyle(fontSize: 48),
                        )
                      : Icon(
                          Icons.help_outline,
                          size: 48,
                          color: colorScheme.onSurface.withOpacity(0.3),
                        ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              Text(
                _game.players.length > 1
                    ? (isPlayer1 ? _game.players[1].username : _game.players[0].username)
                    : 'Waiting...',
                style: theme.textTheme.titleMedium,
              ),
              
              const Spacer(),
              
              // Your choice display
              if (myChoice != null)
                Column(
                  children: [
                    Text(
                      'Your choice:',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _getEmoji(myChoice),
                      style: const TextStyle(fontSize: 64),
                    ),
                  ],
                ),
              
              const Spacer(),
              
              // Choice buttons
              if (myChoice == null && _game.status == GameStatus.active)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _ChoiceButton(
                      choice: 'rock',
                      emoji: '🪨',
                      color: Colors.brown,
                      onTap: () => _makeChoice('rock'),
                    ),
                    _ChoiceButton(
                      choice: 'paper',
                      emoji: '📄',
                      color: Colors.blue,
                      onTap: () => _makeChoice('paper'),
                    ),
                    _ChoiceButton(
                      choice: 'scissors',
                      emoji: '✂️',
                      color: Colors.red,
                      onTap: () => _makeChoice('scissors'),
                    ),
                  ],
                ),
              
              if (_game.status == GameStatus.waiting)
                Text(
                  'Waiting for opponent to join...',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
              
              const SizedBox(height: 24),
              
              // Play again button
              if (_game.status == GameStatus.finished)
                FilledButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Back to Lobby'),
                  style: FilledButton.styleFrom(
                    backgroundColor: serverColor,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _getStatusText(String? myChoice, String? opponentChoice) {
    if (_game.status == GameStatus.waiting) {
      return 'Waiting for opponent...';
    }
    
    if (myChoice == null) {
      return 'Make your choice!';
    }
    
    if (opponentChoice == null) {
      return 'Waiting for opponent...';
    }
    
    final winner = _determineWinner(myChoice, opponentChoice);
    if (winner == 'draw') {
      return "It's a draw!";
    }
    return winner == myChoice ? 'You win! 🎉' : 'You lose!';
  }

  String _getEmoji(String choice) {
    switch (choice) {
      case 'rock': return '🪨';
      case 'paper': return '📄';
      case 'scissors': return '✂️';
      default: return '❓';
    }
  }

  String _determineWinner(String choice1, String choice2) {
    if (choice1 == choice2) return 'draw';
    
    const wins = {
      'rock': 'scissors',
      'paper': 'rock',
      'scissors': 'paper',
    };
    
    return wins[choice1] == choice2 ? choice1 : choice2;
  }

  void _showRoundResult(String p1Choice, String p2Choice) {
    // Result is already shown in the UI
  }

  Future<void> _makeChoice(String choice) async {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) return;

    final isPlayer1 = _game.players[0].odavod == currentUserId;
    final choiceKey = isPlayer1 ? 'player1Choice' : 'player2Choice';

    final newState = Map<String, dynamic>.from(_game.state);
    newState[choiceKey] = choice;

    // Check if both have chosen
    String? winner;
    if (newState['player1Choice'] != null && newState['player2Choice'] != null) {
      final result = _determineWinner(
        newState['player1Choice']!,
        newState['player2Choice']!,
      );
      
      if (result == 'draw') {
        winner = 'draw';
      } else if (result == newState['player1Choice']) {
        winner = _game.players[0].odavod;
      } else {
        winner = _game.players[1].odavod;
      }
    }

    await _gameRepository.makeMove(
      serverId: widget.server.id,
      gameId: widget.game.id,
      newState: newState,
      winner: winner,
    );

    setState(() => _myChoice = choice);
  }
}

class _ChoiceButton extends StatelessWidget {
  final String choice;
  final String emoji;
  final Color color;
  final VoidCallback onTap;

  const _ChoiceButton({
    required this.choice,
    required this.emoji,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: 100,
          height: 100,
          alignment: Alignment.center,
          child: Text(
            emoji,
            style: const TextStyle(fontSize: 48),
          ),
        ),
      ),
    );
  }
}
