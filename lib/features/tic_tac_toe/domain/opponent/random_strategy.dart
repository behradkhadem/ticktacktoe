import 'dart:math';

import '../models/game_session.dart';
import 'opponent_strategy.dart';

final class RandomStrategy implements OpponentStrategy {
  const RandomStrategy({required this._random});

  final Random _random;

  @override
  int selectMove(GameSession session) {
    final moves = OpponentStrategy.legalMoves(session);
    return moves[_random.nextInt(moves.length)];
  }
}
