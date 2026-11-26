import 'models/game_session.dart';
import 'models/game_status.dart';
import 'models/player.dart';

final class GameEngine {
  const GameEngine();

  GameSession applyMove(
    GameSession session,
    int index,
    Player player, {
    required DateTime now,
  }) {
    if (session.status != GameStatus.inProgress) {
      throw StateError('The game has ended');
    }
    if (session.currentTurn != player) {
      throw StateError('It is not ${player.name}\'s turn');
    }

    final board = session.board.place(index, player);
    final status = switch (board.winner) {
      Player.human => GameStatus.humanWon,
      Player.computer => GameStatus.computerWon,
      null => board.isFull ? GameStatus.draw : GameStatus.inProgress,
    };
    final isActive = status == GameStatus.inProgress;
    final timestamp = now.toUtc();
    return GameSession(
      id: session.id,
      board: board,
      currentTurn: isActive ? player.other : player,
      status: status,
      difficulty: session.difficulty,
      createdAt: session.createdAt,
      updatedAt: timestamp,
      endedAt: isActive ? null : timestamp,
    );
  }
}
