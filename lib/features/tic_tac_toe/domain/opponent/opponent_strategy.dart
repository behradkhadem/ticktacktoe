import '../models/game_session.dart';
import '../models/game_status.dart';
import '../models/player.dart';

abstract interface class OpponentStrategy {
  int selectMove(GameSession session);

  static List<int> legalMoves(GameSession session) {
    if (session.status != GameStatus.inProgress ||
        session.currentTurn != Player.computer) {
      throw StateError('The opponent can only move on an active computer turn');
    }
    final moves = session.board.availableMoves;
    if (moves.isEmpty) {
      throw StateError('The opponent has no legal move');
    }
    return moves;
  }
}
