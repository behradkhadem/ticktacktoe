part of 'game_bloc.dart';

enum GameOperation { initial, loading, ready, busy, failure }

enum GameFailure {
  load('Could not load your saved game.'),
  start('Could not start a new game.'),
  move('Could not confirm your move.'),
  opponent('Could not complete the computer’s turn.'),
  reconcile('Could not reload the saved game.');

  const GameFailure(this.message);

  final String message;
}

final class GameState extends Equatable {
  const GameState({
    this.operation = GameOperation.initial,
    this.session,
    this.failure,
  });

  final GameOperation operation;
  final GameSession? session;
  final GameFailure? failure;

  bool get isReady => operation == GameOperation.ready;

  bool get isWorking => switch (operation) {
    GameOperation.initial ||
    GameOperation.loading ||
    GameOperation.busy => true,
    GameOperation.ready || GameOperation.failure => false,
  };

  bool get canMove =>
      isReady &&
      session?.status == GameStatus.inProgress &&
      session?.currentTurn == Player.human;

  @override
  List<Object?> get props => [operation, session, failure];
}
