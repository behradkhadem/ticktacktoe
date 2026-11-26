import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routes/routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../bloc/game_bloc.dart';
import '../model/data/difficulty.dart';
import '../model/data/game_status.dart';
import 'game_labels.dart';
import 'widgets/difficulty_selector.dart';
import 'widgets/replacement_dialog.dart';
import 'widgets/retry_message.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.title});

  final String title;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  var _difficulty = Difficulty.medium;
  var _startingGame = false;

  Future<void> _startGame() async {
    final difficulty = _difficulty;
    final confirmed = await confirmReplacement(context, 'New game');
    if (!mounted ||
        !confirmed ||
        _startingGame ||
        ModalRoute.isCurrentOf(context) != true) {
      return;
    }
    final bloc = context.read<GameBloc>();
    if (!bloc.state.isReady) return;
    _startingGame = true;
    bloc.add(NewGameRequested(difficulty));
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<GameBloc, GameState>(
      listener: (context, state) {
        if (!_startingGame || state.isWorking) return;
        _startingGame = false;
        if (state.isReady && ModalRoute.isCurrentOf(context) == true) {
          context.goNamed(Routes.game);
        }
      },
      builder: (context, state) {
        final session = state.session;
        final active = session?.status == GameStatus.inProgress;
        const newGame = Text('New game');
        final newGameAction = state.isReady ? _startGame : null;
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
                                  onPressed: state.isReady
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
                        onChanged: state.isReady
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
