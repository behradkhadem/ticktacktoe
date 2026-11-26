import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routes/routes.dart';
import '../bloc/game_bloc.dart';
import '../model/data/game_status.dart';
import '../model/data/player.dart';
import 'game_labels.dart';
import 'widgets/game_board.dart';
import 'widgets/replacement_dialog.dart';
import 'widgets/retry_message.dart';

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
      return Scaffold(
        appBar: AppBar(title: const Text('Game')),
        body: session == null
            ? null
            : SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 380),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            session.difficulty.label,
                            textAlign: TextAlign.center,
                          ),
                          Text(
                            active
                                ? (session.currentTurn == Player.human
                                      ? 'Your turn · X'
                                      : 'Computer’s turn · O')
                                : session.status.label,
                            style: Theme.of(context).textTheme.headlineSmall,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          GameBoard(
                            board: session.board,
                            enabled: state.canMove,
                            onCellTap: (index) => context.read<GameBloc>().add(
                              HumanMoveRequested(index),
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (state.isWorking) const LinearProgressIndicator(),
                          if (state.failure case final failure?)
                            RetryMessage(
                              message: failure.message,
                              onRetry: () => context.read<GameBloc>().add(
                                const GameRetryRequested(),
                              ),
                            ),
                          OutlinedButton(
                            key: const Key('restart_game'),
                            onPressed: state.isReady
                                ? () => _restart(context)
                                : null,
                            child: Text(active ? 'Restart' : 'Play again'),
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
