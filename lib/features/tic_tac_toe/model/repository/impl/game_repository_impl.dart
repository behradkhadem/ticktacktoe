import '../../../../../core/constants/game_settings.dart';
import '../../../../../core/database/game_session_record.dart';
import '../../../../../core/database/persistance_service.dart';
import '../../data/board.dart';
import '../../data/difficulty.dart';
import '../../data/game_session.dart';
import '../../data/game_status.dart';
import '../../data/player.dart';
import '../../game_engine.dart';
import '../../opponent/opponent_factory.dart';
import '../game_repository.dart';

final class GameRepositoryImpl implements GameRepository {
  GameRepositoryImpl({
    required this._persistanceService,
    required this._engine,
    required this._opponents,
    required this._now,
  });

  final PersistanceService _persistanceService;
  final GameEngine _engine;
  final OpponentFactory _opponents;
  final DateTime Function() _now;

  @override
  Future<GameSession?> getActiveSession() async {
    final record = await _persistanceService.getActiveSession();
    return record == null ? null : _decode(record);
  }

  @override
  Future<GameSession> createOrReplaceActive(Difficulty difficulty) async {
    final record = await _persistanceService.createOrReplaceActive(
      board: _encodeBoard(Board.empty()),
      currentTurn: Player.human.name,
      difficulty: difficulty.name,
      validate: _decode,
    );
    return _decode(record);
  }

  @override
  Future<GameSession> playHumanMove(GameSession session, int index) =>
      _playMove(session, index, Player.human);

  @override
  Future<GameSession> playOpponentMove(GameSession session) async {
    await Future<void>.delayed(computerMoveDelay);
    final strategy = _opponents.forDifficulty(session.difficulty);
    final index = strategy.selectMove(session);
    return _playMove(session, index, Player.computer);
  }

  Future<GameSession> _playMove(
    GameSession session,
    int index,
    Player player,
  ) async {
    final next = _engine.applyMove(session, index, player, now: _now());
    await saveSession(next);
    return next;
  }

  @override
  Future<void> saveSession(GameSession session) async {
    if (session.status == GameStatus.abandoned || !_isValid(session)) {
      throw ArgumentError.value(session, 'session', 'Invalid game snapshot');
    }
    await _persistanceService.saveSession(
      GameSessionRecord(
        id: session.id,
        board: _encodeBoard(session.board),
        currentTurn: session.currentTurn.name,
        status: session.status.name,
        difficulty: session.difficulty.name,
        createdAt: session.createdAt.millisecondsSinceEpoch,
        updatedAt: session.updatedAt.millisecondsSinceEpoch,
        endedAt: session.endedAt?.millisecondsSinceEpoch,
      ),
    );
  }

  @override
  Stream<List<GameSession>> watchHistory() => _persistanceService
      .watchHistory()
      .map((records) => List.unmodifiable(records.map(_decode)));

  GameSession _decode(GameSessionRecord record) {
    if (record.board.length != 9) {
      throw FormatException('Invalid board length for session ${record.id}');
    }
    final board = Board(
      cells: [
        for (final mark in record.board.split(''))
          switch (mark) {
            'X' => Player.human,
            'O' => Player.computer,
            '.' => null,
            _ => throw FormatException('Invalid mark for session ${record.id}'),
          },
      ],
    );
    final session = GameSession(
      id: record.id,
      board: board,
      currentTurn: _decodeEnum(Player.values, record.currentTurn),
      status: _decodeEnum(GameStatus.values, record.status),
      difficulty: _decodeEnum(Difficulty.values, record.difficulty),
      createdAt: _utcTimestamp(record.createdAt),
      updatedAt: _utcTimestamp(record.updatedAt),
      endedAt: record.endedAt == null ? null : _utcTimestamp(record.endedAt!),
    );
    if (!_isValid(session)) {
      throw FormatException('Invalid snapshot for session ${record.id}');
    }
    return session;
  }

  static T _decodeEnum<T extends Enum>(List<T> values, String name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    throw FormatException('Invalid stored ${T.toString()}');
  }

  static DateTime _utcTimestamp(int milliseconds) =>
      DateTime.fromMillisecondsSinceEpoch(milliseconds, isUtc: true);

  static String _encodeBoard(Board board) => board.cells.map((cell) {
    return switch (cell) {
      Player.human => 'X',
      Player.computer => 'O',
      null => '.',
    };
  }).join();

  static bool _isValid(GameSession session) {
    final board = session.board;
    final humanCount = board.cells.where((cell) => cell == Player.human).length;
    final computerCount = board.cells
        .where((cell) => cell == Player.computer)
        .length;
    final extraHuman = humanCount - computerCount;
    if (extraHuman < 0 || extraHuman > 1) return false;
    if ((session.status == GameStatus.inProgress) !=
        (session.endedAt == null)) {
      return false;
    }

    final winner = board.winner;
    if (winner != null) {
      // Mask the first winner to check for any line belonging to the other player.
      final otherMarks = Board(
        cells: [for (final cell in board.cells) cell == winner ? null : cell],
      );
      if (otherMarks.winner != null) return false;
    }

    return switch (session.status) {
      GameStatus.inProgress || GameStatus.abandoned =>
        winner == null &&
            !board.isFull &&
            session.currentTurn ==
                (extraHuman == 0 ? Player.human : Player.computer),
      GameStatus.humanWon =>
        winner == Player.human &&
            extraHuman == 1 &&
            session.currentTurn == Player.human,
      GameStatus.computerWon =>
        winner == Player.computer &&
            extraHuman == 0 &&
            session.currentTurn == Player.computer,
      GameStatus.draw =>
        winner == null && board.isFull && session.currentTurn == Player.human,
    };
  }
}
