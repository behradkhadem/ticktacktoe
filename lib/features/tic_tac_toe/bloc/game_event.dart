part of 'game_bloc.dart';

sealed class GameEvent {
  const GameEvent();
}

final class GameInitialized extends GameEvent {
  const GameInitialized();
}

final class NewGameRequested extends GameEvent {
  const NewGameRequested(this.difficulty);

  final Difficulty difficulty;
}

final class RestartRequested extends GameEvent {
  const RestartRequested();
}

final class HumanMoveRequested extends GameEvent {
  const HumanMoveRequested(this.index);

  final int index;
}

final class GameRetryRequested extends GameEvent {
  const GameRetryRequested();
}
