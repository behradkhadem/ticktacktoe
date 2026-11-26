import 'package:ticktacktoe/features/tic_tac_toe/model/data/board.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/data/difficulty.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/data/game_session.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/data/game_status.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/data/player.dart';

final createdAt = DateTime.utc(2026, 11, 26);
final moveTime = createdAt.add(const Duration(seconds: 1));

GameSession sessionWith(
  String marks, {
  Player turn = Player.human,
  GameStatus status = GameStatus.inProgress,
  Difficulty difficulty = Difficulty.medium,
}) {
  return GameSession(
    id: 42,
    board: Board(
      cells: marks
          .split('')
          .map(
            (mark) => switch (mark) {
              'X' => Player.human,
              'O' => Player.computer,
              '.' => null,
              _ => throw ArgumentError.value(mark),
            },
          )
          .toList(),
    ),
    currentTurn: turn,
    status: status,
    difficulty: difficulty,
    createdAt: createdAt,
    updatedAt: createdAt,
    endedAt: status == GameStatus.inProgress ? null : createdAt,
  );
}
