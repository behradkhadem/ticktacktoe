import 'dart:math';

import '../models/game_session.dart';
import '../models/player.dart';
import 'opponent_strategy.dart';

final class TacticalStrategy implements OpponentStrategy {
  const TacticalStrategy({required this._random});

  static const _center = 4;
  static const _corners = {0, 2, 6, 8};

  final Random _random;

  @override
  int selectMove(GameSession session) {
    final moves = OpponentStrategy.legalMoves(session);
    final board = session.board;

    for (final move in moves) {
      if (board.place(move, Player.computer).winner == Player.computer) {
        return move;
      }
    }
    for (final move in moves) {
      if (board.place(move, Player.human).winner == Player.human) {
        return move;
      }
    }
    if (moves.contains(_center)) {
      return _center;
    }

    final corners = moves.where(_corners.contains).toList();
    final choices = corners.isEmpty ? moves : corners;
    return choices[_random.nextInt(choices.length)];
  }
}
