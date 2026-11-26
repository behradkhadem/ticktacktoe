import 'dart:math';

import '../models/board.dart';
import '../models/game_session.dart';
import '../models/player.dart';
import 'opponent_strategy.dart';

final class MinimaxStrategy implements OpponentStrategy {
  const MinimaxStrategy();

  static const _winScore = 10;

  @override
  int selectMove(GameSession session) {
    final moves = OpponentStrategy.legalMoves(session);
    final board = session.board;
    var bestMove = moves.first;
    var bestScore = -_winScore;
    for (final move in moves) {
      final score = _minimax(
        board.place(move, Player.computer),
        Player.human,
        0,
      );
      if (score > bestScore) {
        bestScore = score;
        bestMove = move;
      }
    }
    return bestMove;
  }

  int _minimax(Board board, Player turn, int depth) {
    // A shorter path to victory is better, and a longer path to defeat is better.
    final winner = board.winner;
    if (winner == Player.computer) return _winScore - depth;
    if (winner == Player.human) return depth - _winScore;
    if (board.isFull) return 0;

    final maximize = turn == Player.computer;
    var bestScore = maximize ? -_winScore : _winScore;
    for (final move in board.availableMoves) {
      final score = _minimax(board.place(move, turn), turn.other, depth + 1);
      bestScore = maximize ? max(bestScore, score) : min(bestScore, score);
    }
    return bestScore;
  }
}
