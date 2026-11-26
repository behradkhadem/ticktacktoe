import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:ticktacktoe/features/tic_tac_toe/domain/game_engine.dart';
import 'package:ticktacktoe/features/tic_tac_toe/domain/models/difficulty.dart';
import 'package:ticktacktoe/features/tic_tac_toe/domain/models/game_session.dart';
import 'package:ticktacktoe/features/tic_tac_toe/domain/models/game_status.dart';
import 'package:ticktacktoe/features/tic_tac_toe/domain/models/player.dart';
import 'package:ticktacktoe/features/tic_tac_toe/domain/opponent/minimax_strategy.dart';
import 'package:ticktacktoe/features/tic_tac_toe/domain/opponent/opponent_factory.dart';
import 'package:ticktacktoe/features/tic_tac_toe/domain/opponent/random_strategy.dart';
import 'package:ticktacktoe/features/tic_tac_toe/domain/opponent/tactical_strategy.dart';

import 'session_fixture.dart';

void main() {
  final easy = RandomStrategy(random: Random(42));
  final medium = TacticalStrategy(random: Random(42));
  const hard = MinimaxStrategy();

  test('factory resolves the injected strategy for each difficulty', () {
    final factory = OpponentFactory(easy: easy, medium: medium, hard: hard);
    expect(factory.forDifficulty(Difficulty.easy), same(easy));
    expect(factory.forDifficulty(Difficulty.medium), same(medium));
    expect(factory.forDifficulty(Difficulty.hard), same(hard));
  });

  test(
    'all strategies reject invalid turn, ended session, or no legal cells',
    () {
      final invalidSessions = [
        sessionWith('.........'),
        sessionWith(
          'XX.OO.X..',
          turn: Player.computer,
          status: GameStatus.abandoned,
        ),
        sessionWith('XOXXOOOXX', turn: Player.computer),
      ];
      for (final strategy in [easy, medium, hard]) {
        for (final session in invalidSessions) {
          expect(() => strategy.selectMove(session), throwsStateError);
        }
      }
    },
  );

  test(
    'Easy chooses uniformly among legal cells using injected randomness',
    () {
      final session = _computerTurn('XO..X....');
      final legal = session.board.availableMoves;
      for (var index = 0; index < legal.length; index++) {
        final strategy = RandomStrategy(
          random: _IndexedRandom(index, legal.length),
        );
        expect(strategy.selectMove(session), legal[index]);
      }
      expect(session, _computerTurn('XO..X....'));
    },
  );

  test('Medium takes the first win before a block', () {
    expect(medium.selectMove(_computerTurn('XX.OO.X..')), 5);
    expect(medium.selectMove(_computerTurn('OOXXOXX..')), 7);
  });

  test('Medium blocks the first threat before center or corners', () {
    expect(medium.selectMove(_computerTurn('XX.O.....')), 2);
    expect(medium.selectMove(_computerTurn('XX.XOO...')), 2);
  });

  test('Medium prefers center, then random available corners, then sides', () {
    expect(medium.selectMove(_computerTurn('X........')), 4);
    final cornerBoard = _computerTurn('....X....');
    const corners = [0, 2, 6, 8];
    for (var index = 0; index < corners.length; index++) {
      final strategy = TacticalStrategy(
        random: _IndexedRandom(index, corners.length),
      );
      expect(strategy.selectMove(cornerBoard), corners[index]);
    }

    final sidesBoard = _computerTurn('O.XXXOO.X');
    final fallback = TacticalStrategy(random: _IndexedRandom(1, 2));
    expect(fallback.selectMove(sidesBoard), 7);
  });

  test(
    'Hard prefers an immediate win, delays a forced loss, and breaks ties by index',
    () {
      expect(hard.selectMove(_computerTurn('XOX.O.X..')), 7);
      expect(hard.selectMove(_computerTurn('XO.X.....')), 6);
      expect(hard.selectMove(_computerTurn('XOXOX....')), 5);
    },
  );

  test('Hard never loses across all legal human continuations', () {
    const engine = GameEngine();
    var draws = 0;
    var computerWins = 0;

    void playEveryHumanMove(GameSession session) {
      for (final move in session.board.availableMoves) {
        final afterHuman = engine.applyMove(
          session,
          move,
          Player.human,
          now: moveTime,
        );
        expect(afterHuman.status, isNot(GameStatus.humanWon));
        if (afterHuman.status == GameStatus.draw) {
          draws++;
          continue;
        }
        final reply = hard.selectMove(afterHuman);
        final afterComputer = engine.applyMove(
          afterHuman,
          reply,
          Player.computer,
          now: moveTime,
        );
        if (afterComputer.status == GameStatus.computerWon) {
          computerWins++;
        } else {
          playEveryHumanMove(afterComputer);
        }
      }
    }

    playEveryHumanMove(sessionWith('.........', difficulty: Difficulty.hard));
    expect(draws, greaterThan(0));
    expect(computerWins, greaterThan(0));
  });
}

GameSession _computerTurn(String marks) =>
    sessionWith(marks, turn: Player.computer);

class _IndexedRandom implements Random {
  _IndexedRandom(this.index, this.expectedLength);

  final int index;
  final int expectedLength;

  @override
  int nextInt(int max) {
    expect(max, expectedLength);
    return index;
  }

  @override
  bool nextBool() => throw UnsupportedError('Only nextInt is used');

  @override
  double nextDouble() => throw UnsupportedError('Only nextInt is used');
}
