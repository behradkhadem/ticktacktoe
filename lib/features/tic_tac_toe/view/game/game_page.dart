import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routes/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../bloc/game_bloc.dart';
import '../../model/data/game_status.dart';
import '../widgets/replacement_dialog.dart';
import '../widgets/retry_message.dart';
import 'game_board.dart';
import 'game_status_indicator.dart';

class GamePage extends StatelessWidget {
  const GamePage({super.key});

  Future<void> _restart(BuildContext context) async {
    if (await confirmReplacement(context, 'Restart') && context.mounted) {
      context.read<GameBloc>().add(const RestartRequested());
    }
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<GameBloc, GameState>(
    listenWhen: (previous, current) =>
        previous.session != null && current.session == null,
    listener: (context, state) {
      if (ModalRoute.isCurrentOf(context) == true) context.goNamed(Routes.home);
    },
    builder: (context, state) {
      final session = state.session;
      final active = session?.status == GameStatus.inProgress;
      final restart = state.isReady ? () => _restart(context) : null;
      const restartKey = Key('restart_game');
      return Scaffold(
        appBar: AppBar(title: const Text('Game')),
        body: session == null
            ? null
            : SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.large),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 380),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          GameStatusIndicator(
                            difficulty: session.difficulty,
                            status: session.status,
                            currentTurn: session.currentTurn,
                          ),
                          const SizedBox(height: AppSpacing.medium),
                          GameBoard(
                            board: session.board,
                            enabled: state.canMove,
                            onCellTap: (index) => context.read<GameBloc>().add(
                              HumanMoveRequested(index),
                            ),
                          ),
                          SizedBox(
                            height: AppSpacing.medium,
                            child: state.isWorking
                                ? const Center(
                                    child: LinearProgressIndicator(
                                      semanticsLabel: 'Saving game',
                                    ),
                                  )
                                : null,
                          ),
                          if (state.failure case final failure?)
                            RetryMessage(
                              message: failure.message,
                              onRetry: () => context.read<GameBloc>().add(
                                const GameRetryRequested(),
                              ),
                            ),
                          if (active)
                            OutlinedButton.icon(
                              key: restartKey,
                              onPressed: restart,
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Restart'),
                            )
                          else
                            FilledButton.icon(
                              key: restartKey,
                              onPressed: restart,
                              icon: const Icon(Icons.replay_rounded),
                              label: const Text('Play again'),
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
