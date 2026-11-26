import '../models/difficulty.dart';
import 'opponent_strategy.dart';

final class OpponentFactory {
  const OpponentFactory({
    required this._easy,
    required this._medium,
    required this._hard,
  });

  final OpponentStrategy _easy;
  final OpponentStrategy _medium;
  final OpponentStrategy _hard;

  OpponentStrategy forDifficulty(Difficulty difficulty) => switch (difficulty) {
    Difficulty.easy => _easy,
    Difficulty.medium => _medium,
    Difficulty.hard => _hard,
  };
}
