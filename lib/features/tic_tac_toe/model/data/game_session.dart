import 'package:equatable/equatable.dart';

import 'board.dart';
import 'difficulty.dart';
import 'game_status.dart';
import 'player.dart';

final class GameSession extends Equatable {
  const GameSession({
    required this.id,
    required this.board,
    required this.currentTurn,
    required this.status,
    required this.difficulty,
    required this.createdAt,
    required this.updatedAt,
    required this.endedAt,
  });

  final int id;
  final Board board;
  final Player currentTurn;
  final GameStatus status;
  final Difficulty difficulty;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? endedAt;

  @override
  List<Object?> get props => [
    id,
    board,
    currentTurn,
    status,
    difficulty,
    createdAt,
    updatedAt,
    endedAt,
  ];
}
