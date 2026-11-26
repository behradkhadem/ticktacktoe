import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ticktacktoe/core/database/impl/drift_persistance_service.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/game_engine.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/data/board.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/data/difficulty.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/data/game_session.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/data/game_status.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/data/player.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/opponent/opponent_factory.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/opponent/opponent_strategy.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/repository/game_repository.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/repository/impl/game_repository_impl.dart';

void main() {
  final start = DateTime.utc(2026, 11, 26, 12);
  late DateTime now;
  late DriftPersistanceService database;
  late GameRepository repository;

  GameRepository buildRepository(
    DriftPersistanceService service, {
    int hardMove = 0,
  }) => GameRepositoryImpl(
    persistanceService: service,
    engine: const GameEngine(),
    opponents: OpponentFactory(
      easy: const _FixedOpponent(3),
      medium: const _FixedOpponent(4),
      hard: _FixedOpponent(hardMove),
    ),
    now: () => now,
  );

  Future<GameSession> play(GameSession session, List<int> moves) async {
    for (final index in moves) {
      now = now.add(const Duration(milliseconds: 1));
      session = const GameEngine().applyMove(
        session,
        index,
        session.currentTurn,
        now: now,
      );
      await repository.saveSession(session);
      expect(
        await repository.getActiveSession(),
        session.status == GameStatus.inProgress ? session : isNull,
      );
    }
    return session;
  }

  group('in-memory database', () {
    setUp(() {
      now = start;
      database = DriftPersistanceService(
        executor: NativeDatabase.memory(),
        now: () => now,
      );
      repository = buildRepository(database);
      addTearDown(database.close);
    });

    test('commits each move using the clock and stored difficulty', () async {
      final initial = await repository.createOrReplaceActive(Difficulty.hard);
      now = start.add(const Duration(seconds: 1));
      final human = await repository.playHumanMove(initial, 8);
      expect(human.board.cells[8], Player.human);
      expect(human.currentTurn, Player.computer);
      expect(human.updatedAt, now);
      final restored = await repository.getActiveSession();
      expect(restored, human);

      now = start.add(const Duration(seconds: 2));
      final computer = await repository.playOpponentMove(restored!);
      expect(computer.board.cells[0], Player.computer);
      expect(computer.currentTurn, Player.human);
      expect(computer.updatedAt, now);
      expect(await repository.getActiveSession(), computer);
    });

    testWidgets('waits 500 ms and rejects an illegal opponent proposal', (
      tester,
    ) async {
      final human = (await tester.runAsync(() async {
        final initial = await repository.createOrReplaceActive(Difficulty.hard);
        return repository.playHumanMove(initial, 8);
      }))!;
      final invalidOpponentRepository = buildRepository(database, hardMove: 8);
      Object? failure;
      final pending = invalidOpponentRepository
          .playOpponentMove(human)
          .then<void>(
            (_) => fail('An occupied cell should be rejected'),
            onError: (Object error) {
              failure = error;
            },
          );

      await tester.pump(const Duration(milliseconds: 499));
      expect(failure, isNull);
      await tester.pump(const Duration(milliseconds: 1));
      expect(failure, isA<StateError>());
      await pending;
      expect(await tester.runAsync(repository.getActiveSession), human);
    });

    for (final difficulty in Difficulty.values) {
      test('starts and restores an empty ${difficulty.name} game', () async {
        expect(await repository.getActiveSession(), isNull);
        final session = await repository.createOrReplaceActive(difficulty);
        expect(session.id, greaterThan(0));
        expect(session.board, Board.empty());
        expect(session.currentTurn, Player.human);
        expect(session.status, GameStatus.inProgress);
        expect(session.difficulty, difficulty);
        expect(session.createdAt, start);
        expect(session.updatedAt, start);
        expect(session.endedAt, isNull);
        expect(await repository.getActiveSession(), session);
        expect(await repository.watchHistory().first, isEmpty);
      });
    }

    test(
      'archives empty and played games, preserving the original data',
      () async {
        final empty = await repository.createOrReplaceActive(Difficulty.easy);
        now = start.add(const Duration(minutes: 1));
        final emptyEndedAt = now;
        final played = await play(
          await repository.createOrReplaceActive(Difficulty.medium),
          [4],
        );
        now = start.add(const Duration(minutes: 2));
        final replacement = await repository.createOrReplaceActive(
          Difficulty.hard,
        );

        expect(await repository.getActiveSession(), replacement);
        expect(replacement.board, Board.empty());
        expect(await repository.watchHistory().first, [
          _abandoned(played, now),
          _abandoned(empty, emptyEndedAt),
        ]);
        await expectLater(repository.saveSession(played), throwsStateError);
        await expectLater(
          repository.saveSession(_abandoned(replacement, now)),
          throwsArgumentError,
        );
        expect(await repository.getActiveSession(), replacement);
      },
    );

    test(
      'publishes all outcomes once and sorts tied end times by ID',
      () async {
        final history = StreamIterator(repository.watchHistory());
        addTearDown(history.cancel);
        expect(await history.moveNext(), isTrue);
        expect(history.current, isEmpty);

        final win = await play(
          await repository.createOrReplaceActive(Difficulty.easy),
          [0, 3, 1, 4, 2],
        );
        do {
          expect(await history.moveNext(), isTrue);
        } while (history.current.isEmpty);
        expect(history.current, [win]);
        await history.cancel();
        final loss = await play(
          await repository.createOrReplaceActive(Difficulty.medium),
          [0, 3, 1, 4, 8, 5],
        );
        final draw = await play(
          await repository.createOrReplaceActive(Difficulty.hard),
          [0, 1, 2, 4, 3, 5, 7, 6, 8],
        );
        final other = await repository.createOrReplaceActive(Difficulty.easy);
        final replacement = await repository.createOrReplaceActive(
          Difficulty.hard,
        );

        final rows = await repository.watchHistory().first;
        expect(rows, [_abandoned(other, draw.endedAt!), draw, loss, win]);
        expect(rows.map((row) => row.status), [
          GameStatus.abandoned,
          GameStatus.draw,
          GameStatus.computerWon,
          GameStatus.humanWon,
        ]);
        expect(() => rows.clear(), throwsUnsupportedError);
        await expectLater(repository.saveSession(win), throwsStateError);
        expect(await repository.getActiveSession(), replacement);
      },
    );

    test('the database rejects a second active row', () async {
      final session = await repository.createOrReplaceActive(Difficulty.easy);
      await expectLater(
        database.customStatement('''
        INSERT INTO game_sessions
          (board, current_turn, status, difficulty, created_at, updated_at)
        VALUES ('.........', 'human', 'inProgress', 'hard', 0, 0)
      '''),
        throwsA(predicate((error) => error.toString().contains('UNIQUE'))),
      );
      expect(await repository.getActiveSession(), session);
    });

    test('schema rejects malformed board, enum, and end-time values', () async {
      final active = await repository.createOrReplaceActive(Difficulty.easy);
      final invalidValues = <(String, Object?)>[
        ('board', '........'),
        ('board', '........?'),
        ('board', '.........\x00'),
        ('current_turn', 'x'),
        ('difficulty', 'unknown'),
        ('status', 'unknown'),
        ('status', 'draw'),
        ('ended_at', 1),
      ];
      for (final (column, value) in invalidValues) {
        await expectLater(
          database.customStatement(
            'UPDATE game_sessions SET $column = ? WHERE id = ?',
            [value, active.id],
          ),
          throwsA(predicate((error) => error.toString().contains('CHECK'))),
        );
      }
      expect(await repository.getActiveSession(), active);
    });

    test('a failed insertion rolls back the preceding archive', () async {
      final active = await play(
        await repository.createOrReplaceActive(Difficulty.medium),
        [4, 0],
      );
      await database.customStatement('''
      CREATE TRIGGER fail_insert BEFORE INSERT ON game_sessions
      BEGIN
        SELECT RAISE(ABORT, 'test insert failure');
      END
    ''');
      await expectLater(
        repository.createOrReplaceActive(Difficulty.hard),
        throwsA(
          predicate(
            (error) => error.toString().contains('test insert failure'),
          ),
        ),
      );
      expect(await repository.getActiveSession(), active);
      expect(await repository.watchHistory().first, isEmpty);
    });

    test('rejecting the new record rolls back the replacement', () async {
      final active = await repository.createOrReplaceActive(Difficulty.easy);
      await expectLater(
        database.createOrReplaceActive(
          board: '.........',
          currentTurn: 'human',
          difficulty: 'hard',
          validate: (record) {
            if (record.id != active.id) {
              throw const FormatException('Replacement record rejected');
            }
          },
        ),
        throwsFormatException,
      );
      expect(await repository.getActiveSession(), active);
      expect(await repository.watchHistory().first, isEmpty);
    });

    test(
      'fails restoration and replacement of an invalid active row',
      () async {
        final active = await repository.createOrReplaceActive(Difficulty.easy);
        await database.customStatement(
          "UPDATE game_sessions SET board = 'OO.......' WHERE id = ?",
          [active.id],
        );
        await expectLater(repository.getActiveSession(), throwsFormatException);
        await expectLater(
          repository.createOrReplaceActive(Difficulty.hard),
          throwsFormatException,
        );
        expect(await repository.watchHistory().first, isEmpty);
      },
    );

    test(
      'reports a history error for a board with simultaneous winners',
      () async {
        final win = await play(
          await repository.createOrReplaceActive(Difficulty.easy),
          [0, 3, 1, 4, 2],
        );
        await database.customStatement(
          "UPDATE game_sessions SET board = 'XXXOOOX..' WHERE id = ?",
          [win.id],
        );
        await expectLater(
          repository.watchHistory().first,
          throwsFormatException,
        );
      },
    );
  });

  test('restores an existing schema-v1 snapshot', () async {
    final directory = await Directory.systemTemp.createTemp('ticktacktoe_v1_');
    addTearDown(() => directory.delete(recursive: true));
    final file = File.fromUri(directory.uri.resolve('tick_tack_toe.sqlite'));
    final executor = NativeDatabase(
      file,
      setup: (sqlite) {
        sqlite.execute('''
          CREATE TABLE game_sessions (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            board TEXT NOT NULL,
            current_turn TEXT NOT NULL,
            status TEXT NOT NULL,
            difficulty TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            ended_at INTEGER NULL,
            CHECK (length(board) = 9 AND length(CAST(board AS BLOB)) = 9
                   AND board NOT GLOB '*[^XO.]*'),
            CHECK (current_turn IN ('human', 'computer')),
            CHECK (status IN ('inProgress', 'humanWon', 'computerWon', 'draw', 'abandoned')),
            CHECK (difficulty IN ('easy', 'medium', 'hard')),
            CHECK ((status = 'inProgress') = (ended_at IS NULL))
          );
          CREATE UNIQUE INDEX one_active_session ON game_sessions(status)
          WHERE status = 'inProgress';
          INSERT INTO game_sessions
            (id, board, current_turn, status, difficulty, created_at, updated_at)
          VALUES (42, '....X....', 'computer', 'inProgress', 'hard', 0, 1);
          PRAGMA user_version = 1;
        ''');
      },
    );
    final legacy = DriftPersistanceService(
      executor: executor,
      now: () => start,
    );
    // Open once to create the fixture, then use a fresh connection to restore it.
    try {
      await legacy.customSelect('PRAGMA user_version').getSingle();
    } finally {
      await legacy.close();
    }

    final database = DriftPersistanceService(
      executor: NativeDatabase.createInBackground(file),
      now: () => start,
    );
    addTearDown(database.close);
    final repository = buildRepository(database);
    expect(
      await repository.getActiveSession(),
      GameSession(
        id: 42,
        board: Board.empty().place(4, Player.human),
        currentTurn: Player.computer,
        status: GameStatus.inProgress,
        difficulty: Difficulty.hard,
        createdAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(1, isUtc: true),
        endedAt: null,
      ),
    );
  });

  for (final moves in [
    [4],
    [4, 0],
  ]) {
    test('reopens a file after ${moves.length} committed moves', () async {
      now = start;
      final directory = await Directory.systemTemp.createTemp('ticktacktoe_');
      addTearDown(() => directory.delete(recursive: true));
      final file = File.fromUri(directory.uri.resolve('game.sqlite'));
      final original = DriftPersistanceService(
        executor: NativeDatabase.createInBackground(file),
        now: () => now,
      );
      GameSession expected;
      try {
        repository = buildRepository(original);
        expected = await play(
          await repository.createOrReplaceActive(Difficulty.hard),
          moves,
        );
      } finally {
        await original.close();
      }

      final reopened = DriftPersistanceService(
        executor: NativeDatabase.createInBackground(file),
        now: () => now,
      );
      addTearDown(reopened.close);
      repository = buildRepository(reopened);
      expect(await repository.getActiveSession(), expected);
      expect(
        expected.currentTurn,
        moves.length == 1 ? Player.computer : Player.human,
      );
      expect(await repository.watchHistory().first, isEmpty);
    });
  }
}

final class _FixedOpponent implements OpponentStrategy {
  const _FixedOpponent(this.index);

  final int index;

  @override
  int selectMove(GameSession session) => index;
}

GameSession _abandoned(GameSession session, DateTime endedAt) => GameSession(
  id: session.id,
  board: session.board,
  currentTurn: session.currentTurn,
  status: GameStatus.abandoned,
  difficulty: session.difficulty,
  createdAt: session.createdAt,
  updatedAt: endedAt,
  endedAt: endedAt,
);
