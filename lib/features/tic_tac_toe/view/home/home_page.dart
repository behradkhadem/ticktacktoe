import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routes/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../bloc/game_bloc.dart';
import '../../model/data/difficulty.dart';
import '../../model/data/game_status.dart';
import '../game_labels.dart';
import '../widgets/replacement_dialog.dart';
import '../widgets/retry_message.dart';
import 'difficulty_selector.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.title});

  final String title;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  var _difficulty = Difficulty.medium;
  GameState? _beforeStart;
  Animation<double>? _gameTransition;

  Future<void> _startGame() async {
    final difficulty = _difficulty;
    final confirmed = await confirmReplacement(context, 'New game');
    if (!mounted ||
        !confirmed ||
        _beforeStart != null ||
        ModalRoute.isCurrentOf(context) != true) {
      return;
    }
    final bloc = context.read<GameBloc>();
    if (!bloc.state.isReady) return;
    _beforeStart = bloc.state;
    bloc.add(NewGameRequested(difficulty));
  }

  void _onGameTransition(AnimationStatus status) {
    if (status.isAnimating) return;
    _gameTransition?.removeStatusListener(_onGameTransition);
    setState(() {
      _gameTransition = null;
      _beforeStart = null;
    });
  }

  @override
  void dispose() {
    _gameTransition?.removeStatusListener(_onGameTransition);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<GameBloc, GameState>(
      listener: (context, state) {
        if (_beforeStart == null ||
            _gameTransition != null ||
            state.isWorking) {
          return;
        }
        final route = ModalRoute.of(context);
        if (state.isReady && route != null && route.isCurrent) {
          // Home remains visible underneath Game during the forward animation.
          final transition = route.secondaryAnimation!;
          _gameTransition = transition;
          transition.addStatusListener(_onGameTransition);
          context.goNamed(Routes.game);
        } else {
          _beforeStart = null;
        }
      },
      builder: (context, state) {
        final session = (_beforeStart ?? state).session;
        final active = session?.status == GameStatus.inProgress;
        const newGame = Text('New game');
        final canInteract = state.isReady && _beforeStart == null;
        final newGameAction = canInteract ? _startGame : null;
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.large),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppSpacing.contentWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        widget.title,
                        style: Theme.of(context).textTheme.headlineLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.large),
                      if (state.isWorking)
                        const LinearProgressIndicator(
                          semanticsLabel: 'Loading game',
                        ),
                      if (state.failure case final failure?)
                        RetryMessage(
                          message: failure.message,
                          onRetry: () => context.read<GameBloc>().add(
                            const GameRetryRequested(),
                          ),
                        ),
                      if (active) ...[
                        Card(
                          margin: EdgeInsets.zero,
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.medium),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Saved game · ${session!.difficulty.label}',
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: AppSpacing.small),
                                FilledButton(
                                  key: const Key('continue_game'),
                                  onPressed: canInteract
                                      ? () => context.goNamed(Routes.game)
                                      : null,
                                  child: const Text('Continue game'),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.large),
                      ] else if (session != null)
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppSpacing.medium,
                          ),
                          child: Text(
                            session.status.label,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      DifficultySelector(
                        selected: _difficulty,
                        onChanged: canInteract
                            ? (difficulty) =>
                                  setState(() => _difficulty = difficulty)
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.small),
                      if (active)
                        OutlinedButton(
                          key: const Key('new_game'),
                          onPressed: newGameAction,
                          child: newGame,
                        )
                      else
                        FilledButton(
                          key: const Key('new_game'),
                          onPressed: newGameAction,
                          child: newGame,
                        ),
                      TextButton(
                        key: const Key('history'),
                        onPressed: () => context.goNamed(Routes.history),
                        child: const Text('History'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
