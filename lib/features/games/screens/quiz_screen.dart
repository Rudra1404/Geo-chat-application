import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../data/models/game_model.dart';
import '../../../data/models/server_model.dart';
import '../../../data/repositories/game_repository.dart';

class QuizScreen extends StatefulWidget {
  final GameModel game;
  final ServerModel server;
  final String username;

  const QuizScreen({
    super.key,
    required this.game,
    required this.server,
    required this.username,
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late GameModel _game;
  StreamSubscription? _gameSubscription;
  final _gameRepository = GameRepository();
  final _questionController = TextEditingController();
  final _optionControllers = List.generate(4, (_) => TextEditingController());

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
    _questionController.dispose();
    for (final controller in _optionControllers) {
      controller.dispose();
    }
    _gameSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final serverColor = Color(widget.server.theme.primaryColor);
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final isCreator = _game.players.isNotEmpty && _game.players[0].odavod == currentUserId;
    final question = _game.state['question'] as String?;
    final options = (_game.state['options'] as List<dynamic>?)?.cast<String>() ?? [];
    final votes = Map<String, int>.from(_game.state['votes'] ?? {});
    final hasVoted = _game.state['voters'] != null && 
        (_game.state['voters'] as List).contains(currentUserId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quiz / Poll'),
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: question == null
              ? _buildQuestionCreator(context, isCreator, serverColor)
              : _buildQuestionView(
                  context,
                  question,
                  options,
                  votes,
                  hasVoted,
                  serverColor,
                ),
        ),
      ),
    );
  }

  Widget _buildQuestionCreator(
    BuildContext context,
    bool isCreator,
    Color serverColor,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (!isCreator) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.hourglass_empty,
              size: 64,
              color: colorScheme.onSurface.withOpacity(0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'Waiting for question...',
              style: theme.textTheme.titleMedium,
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Create a Question',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          
          TextField(
            controller: _questionController,
            decoration: const InputDecoration(
              labelText: 'Your Question',
              hintText: 'What would you like to ask?',
              border: OutlineInputBorder(),
            ),
            maxLines: 2,
          ),
          
          const SizedBox(height: 24),
          
          Text(
            'Answer Options',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          
          ...List.generate(4, (index) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                controller: _optionControllers[index],
                decoration: InputDecoration(
                  labelText: 'Option ${index + 1}',
                  hintText: 'Enter option ${index + 1}',
                  border: const OutlineInputBorder(),
                  prefixIcon: Container(
                    margin: const EdgeInsets.all(8),
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: serverColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Center(
                      child: Text(
                        String.fromCharCode(65 + index),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
          
          const SizedBox(height: 24),
          
          FilledButton(
            onPressed: _createQuestion,
            style: FilledButton.styleFrom(
              backgroundColor: serverColor,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text('Start Poll'),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionView(
    BuildContext context,
    String question,
    List<String> options,
    Map<String, int> votes,
    bool hasVoted,
    Color serverColor,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final totalVotes = votes.values.fold(0, (a, b) => a + b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Question
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: serverColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Icon(Icons.quiz, size: 32, color: serverColor),
              const SizedBox(height: 12),
              Text(
                question,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              if (hasVoted) ...[
                const SizedBox(height: 8),
                Text(
                  '$totalVotes votes',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
              ],
            ],
          ),
        ),
        
        const SizedBox(height: 24),
        
        // Options
        Expanded(
          child: ListView.builder(
            itemCount: options.length,
            itemBuilder: (context, index) {
              final option = options[index];
              final voteCount = votes[option] ?? 0;
              final percentage = totalVotes > 0 
                  ? (voteCount / totalVotes * 100).round() 
                  : 0;

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _OptionCard(
                  label: String.fromCharCode(65 + index),
                  option: option,
                  voteCount: voteCount,
                  percentage: percentage,
                  showResults: hasVoted,
                  serverColor: serverColor,
                  onTap: hasVoted ? null : () => _vote(option),
                ),
              );
            },
          ),
        ),
        
        // Back button
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Back to Lobby'),
        ),
      ],
    );
  }

  Future<void> _createQuestion() async {
    final question = _questionController.text.trim();
    final options = _optionControllers
        .map((c) => c.text.trim())
        .where((o) => o.isNotEmpty)
        .toList();

    if (question.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a question')),
      );
      return;
    }

    if (options.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter at least 2 options')),
      );
      return;
    }

    await _gameRepository.makeMove(
      serverId: widget.server.id,
      gameId: widget.game.id,
      newState: {
        'question': question,
        'options': options,
        'votes': <String, int>{},
        'voters': <String>[],
      },
    );
  }

  Future<void> _vote(String option) async {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) return;

    final newVotes = Map<String, int>.from(_game.state['votes'] ?? {});
    newVotes[option] = (newVotes[option] ?? 0) + 1;

    final voters = List<String>.from(_game.state['voters'] ?? []);
    voters.add(currentUserId);

    await _gameRepository.makeMove(
      serverId: widget.server.id,
      gameId: widget.game.id,
      newState: {
        ..._game.state,
        'votes': newVotes,
        'voters': voters,
      },
    );
  }
}

class _OptionCard extends StatelessWidget {
  final String label;
  final String option;
  final int voteCount;
  final int percentage;
  final bool showResults;
  final Color serverColor;
  final VoidCallback? onTap;

  const _OptionCard({
    required this.label,
    required this.option,
    required this.voteCount,
    required this.percentage,
    required this.showResults,
    required this.serverColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            // Progress bar
            if (showResults)
              Positioned.fill(
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: percentage / 100,
                  child: Container(
                    decoration: BoxDecoration(
                      color: serverColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            
            // Content
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: serverColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      option,
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                  if (showResults)
                    Text(
                      '$percentage%',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: serverColor,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
