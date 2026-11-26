import 'package:ticktacktoe/features/tic_tac_toe/model/data/board.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/data/difficulty.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/data/game_session.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/data/game_status.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/data/player.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/opponent/opponent_strategy.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/repository/game_repository.dart';

final testTime = DateTime.utc(2026, 11, 26);

GameSession newSession(int id, Difficulty difficulty) => GameSession(
  id: id,
  board: Board.empty(),
  currentTurn: Player.human,
  status: GameStatus.inProgress,
  difficulty: difficulty,
  createdAt: testTime,
  updatedAt: testTime,
  endedAt: null,
);

final class FirstAvailableStrategy implements OpponentStrategy {
  int calls = 0;
  bool fails = false;

  @override
  int selectMove(GameSession session) {
    calls++;
    if (fails) throw StateError('strategy failed');
    return session.board.availableMoves.first;
  }
}

final class FakeGameRepository implements GameRepository {
  GameSession? active;
  final ended = <GameSession>[];
  final writes = <GameSession>[];
  final replacements = <Difficulty>[];
  int reads = 0;
  int nextId = 10;
  bool failRead = false;
  Future<void> Function(GameSession)? beforeSave;
  Future<void> Function(GameSession)? afterSave;
  Future<void> Function()? beforeReplace;
  Future<void> Function()? afterReplace;
  Stream<List<GameSession>> Function()? history;

  @override
  Future<GameSession?> getActiveSession() async {
    reads++;
    if (failRead) throw StateError('read failed');
    return active;
  }

  @override
  Future<GameSession> createOrReplaceActive(Difficulty difficulty) async {
    replacements.add(difficulty);
    await beforeReplace?.call();
    final previous = active;
    if (previous != null) {
      ended.insert(
        0,
        GameSession(
          id: previous.id,
          board: previous.board,
          currentTurn: previous.currentTurn,
          status: GameStatus.abandoned,
          difficulty: previous.difficulty,
          createdAt: previous.createdAt,
          updatedAt: testTime,
          endedAt: testTime,
        ),
      );
    }
    final next = newSession(nextId++, difficulty);
    active = next;
    await afterReplace?.call();
    return next;
  }

  @override
  Future<void> saveSession(GameSession session) async {
    writes.add(session);
    await beforeSave?.call(session);
    if (session.status == GameStatus.inProgress) {
      active = session;
    } else {
      active = null;
      ended.insert(0, session);
    }
    await afterSave?.call(session);
  }

  @override
  Stream<List<GameSession>> watchHistory() =>
      history?.call() ?? Stream.value(List.unmodifiable(ended));
}
