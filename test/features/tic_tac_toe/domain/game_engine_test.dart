import 'package:flutter_test/flutter_test.dart';
import 'package:ticktacktoe/features/tic_tac_toe/domain/game_engine.dart';
import 'package:ticktacktoe/features/tic_tac_toe/domain/models/board.dart';
import 'package:ticktacktoe/features/tic_tac_toe/domain/models/game_status.dart';
import 'package:ticktacktoe/features/tic_tac_toe/domain/models/player.dart';

import 'session_fixture.dart';

void main() {
  const engine = GameEngine();

  test(
    'board copies input, protects cells and places marks on a new board',
    () {
      final cells = List<Player?>.filled(9, null);
      final board = Board(cells: cells);
      cells[0] = Player.human;

      expect(board, Board.empty());
      expect(board.hashCode, Board.empty().hashCode);
      expect(board.availableMoves, orderedEquals(List.generate(9, (i) => i)));
      expect(() => board.cells[0] = Player.human, throwsUnsupportedError);
      expect(() => Board(cells: cells.sublist(1)), throwsArgumentError);
      expect(() => Board(cells: [...cells, null]), throwsArgumentError);
      expect(() => board.place(-1, Player.human), throwsRangeError);
      expect(() => board.place(9, Player.human), throwsRangeError);

      final placed = board.place(4, Player.computer);
      expect(placed.cells[4], Player.computer);
      expect(placed.availableMoves, [0, 1, 2, 3, 5, 6, 7, 8]);
      expect(() => placed.place(4, Player.human), throwsStateError);
      expect(board.cells.every((cell) => cell == null), isTrue);
    },
  );

  test('accepted moves alternate turns and preserve the original snapshot', () {
    final initial = sessionWith('.........');
    final afterHuman = engine.applyMove(
      initial,
      4,
      Player.human,
      now: moveTime,
    );
    final afterComputer = engine.applyMove(
      afterHuman,
      0,
      Player.computer,
      now: moveTime,
    );

    expect(afterHuman.currentTurn, Player.computer);
    expect(afterHuman.board, sessionWith('....X....').board);
    expect(afterComputer.currentTurn, Player.human);
    expect(afterComputer.board, sessionWith('O...X....').board);
    expect(afterComputer.status, GameStatus.inProgress);
    expect(afterComputer.id, initial.id);
    expect(afterComputer.difficulty, initial.difficulty);
    expect(afterComputer.createdAt, createdAt);
    expect(afterComputer.updatedAt, moveTime);
    expect(afterComputer.endedAt, isNull);
    expect(initial, sessionWith('.........'));
    expect(initial.hashCode, sessionWith('.........').hashCode);
  });

  test('rejects wrong actor, occupied cell and out-of-range cells', () {
    final session = sessionWith('XO.......');
    expect(
      () => engine.applyMove(session, 4, Player.computer, now: moveTime),
      throwsStateError,
    );
    expect(
      () => engine.applyMove(session, 0, Player.human, now: moveTime),
      throwsStateError,
    );
    for (final index in [-1, 9]) {
      expect(
        () => engine.applyMove(session, index, Player.human, now: moveTime),
        throwsRangeError,
      );
    }
    expect(session, sessionWith('XO.......'));
  });

  final endedBoards = {
    GameStatus.humanWon: 'XXXOO....',
    GameStatus.computerWon: 'OOOXX.X..',
    GameStatus.draw: 'XOXXOOOXX',
    GameStatus.abandoned: 'XO.......',
  };
  for (final MapEntry(:key, :value) in endedBoards.entries) {
    test('rejects moves in ${key.name} sessions', () {
      final turn = key == GameStatus.computerWon
          ? Player.computer
          : Player.human;
      final session = sessionWith(value, turn: turn, status: key);
      expect(
        () => engine.applyMove(session, 8, turn, now: moveTime),
        throwsStateError,
      );
      expect(session, sessionWith(value, turn: turn, status: key));
    });
  }

  const wins = [
    ([0, 1, 2], 'XX.OO....', 'OO.XX.X..'),
    ([3, 4, 5], 'OO.XX....', 'XX.OO.X..'),
    ([6, 7, 8], 'OO....XX.', 'XX.X..OO.'),
    ([0, 3, 6], 'XOOX.....', 'OXXOX....'),
    ([1, 4, 7], 'OXO.X....', 'XOXXO....'),
    ([2, 5, 8], 'OOX..X...', 'XXOX.O...'),
    ([0, 4, 8], 'XOO.X....', 'OXXXO....'),
    ([2, 4, 6], 'OOX.X....', 'XXOXO....'),
  ];
  for (final (line, humanBoard, computerBoard) in wins) {
    for (final player in Player.values) {
      test('${player.name} wins with line $line', () {
        final isHuman = player == Player.human;
        final session = sessionWith(
          isHuman ? humanBoard : computerBoard,
          turn: player,
        );
        final result = engine.applyMove(
          session,
          line.last,
          player,
          now: moveTime,
        );

        expect(
          result.status,
          isHuman ? GameStatus.humanWon : GameStatus.computerWon,
        );
        expect(result.board.winner, player);
        expect(result.board.winningLine, line);
        expect(() => result.board.winningLine![0] = 8, throwsUnsupportedError);
        expect(result.currentTurn, player);
        expect(result.updatedAt, moveTime);
        expect(result.endedAt, moveTime);
        expect(session.board.winner, isNull);
      });
    }
  }

  test('full board with no winner ends in a draw', () {
    final result = engine.applyMove(
      sessionWith('XOXXOOOX.'),
      8,
      Player.human,
      now: moveTime,
    );
    expect(result.board.isFull, isTrue);
    expect(result.board.winner, isNull);
    expect(result.board.winningLine, isNull);
    expect(result.status, GameStatus.draw);
    expect(result.currentTurn, Player.human);
    expect(result.endedAt, moveTime);
  });

  test('last cell can win and multiple lines follow the specified order', () {
    final result = engine.applyMove(
      sessionWith('XOXO.OXOX'),
      4,
      Player.human,
      now: moveTime,
    );
    expect(result.board.isFull, isTrue);
    expect(result.status, GameStatus.humanWon);
    expect(result.board.winningLine, [0, 4, 8]);
  });
}
