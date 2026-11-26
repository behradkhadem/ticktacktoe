import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ticktacktoe/features/tic_tac_toe/bloc/game_bloc.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/data/difficulty.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/data/game_session.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/data/game_status.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/data/player.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/game_engine.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/opponent/opponent_factory.dart';

import '../fake_game_repository.dart';

void main() {
  const engine = GameEngine();
  late FakeGameRepository repository;
  late GameBloc bloc;
  late FirstAvailableStrategy easy;
  late FirstAvailableStrategy medium;
  late FirstAvailableStrategy hard;

  setUp(() {
    repository = FakeGameRepository();
    easy = FirstAvailableStrategy();
    medium = FirstAvailableStrategy();
    hard = FirstAvailableStrategy();
    bloc = GameBloc(
      repository: repository,
      engine: engine,
      opponents: OpponentFactory(easy: easy, medium: medium, hard: hard),
      now: () => testTime,
    );
    addTearDown(() async {
      if (!bloc.isClosed) await bloc.close();
    });
  });

  Future<GameState> dispatch(GameEvent event, GameOperation operation) {
    final result = bloc.stream.firstWhere(
      (state) => state.operation == operation,
    );
    bloc.add(event);
    return result;
  }

  Future<void> initialize() async {
    await dispatch(const GameInitialized(), GameOperation.ready);
  }

  GameSession play(GameSession session, List<int> moves) {
    for (final index in moves) {
      session = engine.applyMove(
        session,
        index,
        session.currentTurn,
        now: testTime,
      );
    }
    return session;
  }

  for (final difficulty in Difficulty.values) {
    test('starts an empty ${difficulty.name} game with X first', () async {
      await initialize();
      final state = await dispatch(
        NewGameRequested(difficulty),
        GameOperation.ready,
      );
      expect(state.session, repository.active);
      expect(state.session!.board.availableMoves, hasLength(9));
      expect(state.session!.currentTurn, Player.human);
      expect(state.session!.difficulty, difficulty);
      await dispatch(const HumanMoveRequested(8), GameOperation.ready);
      expect(
        [easy.calls, medium.calls, hard.calls],
        [for (final item in Difficulty.values) item == difficulty ? 1 : 0],
      );
    });
  }

  test(
    'commits X and O separately and drops overlaps during either save',
    () async {
      final initial = repository.active = newSession(1, Difficulty.easy);
      await initialize();
      final xSaving = Completer<void>();
      final oSaving = Completer<void>();
      final oStarted = Completer<void>();
      repository.beforeSave = (session) {
        if (session.currentTurn == Player.computer) return xSaving.future;
        oStarted.complete();
        return oSaving.future;
      };
      final busy = dispatch(const HumanMoveRequested(8), GameOperation.busy);
      addTearDown(() {
        if (!xSaving.isCompleted) xSaving.complete();
        if (!oSaving.isCompleted) oSaving.complete();
      });
      expect((await busy).session, initial);
      expect(repository.active, initial);
      bloc
        ..add(const HumanMoveRequested(8))
        ..add(const NewGameRequested(Difficulty.hard))
        ..add(const GameRetryRequested());
      await Future<void>.delayed(Duration.zero);
      xSaving.complete();
      await oStarted.future;
      expect(bloc.state.operation, GameOperation.busy);
      expect(bloc.state.session!.board.cells[8], Player.human);
      expect(bloc.state.session!.board.cells[0], isNull);
      expect(bloc.state.session, repository.active);
      bloc
        ..add(const RestartRequested())
        ..add(const HumanMoveRequested(7));
      await Future<void>.delayed(Duration.zero);
      final ready = bloc.stream.firstWhere(
        (state) => state.operation == GameOperation.ready,
      );
      oSaving.complete();
      expect((await ready).session!.board.cells[0], Player.computer);
      expect(repository.writes, hasLength(2));
      expect(repository.replacements, isEmpty);
      expect(repository.reads, 1);
    },
  );

  test('restores pending O with persisted difficulty exactly once', () async {
    final saved = repository.active = play(newSession(1, Difficulty.hard), [4]);
    await initialize();
    expect(bloc.state.session!.id, saved.id);
    expect(bloc.state.session!.board.cells[4], Player.human);
    expect(bloc.state.session!.currentTurn, Player.human);
    expect(repository.writes, hasLength(1));
    expect([easy.calls, medium.calls, hard.calls], [0, 0, 1]);
    bloc
      ..add(const GameInitialized())
      ..add(const GameRetryRequested());
    await Future<void>.delayed(Duration.zero);
    expect(repository.reads, 1);
    expect(repository.ended, isEmpty);
  });

  test('pending O can complete a restored game', () async {
    repository.active = play(newSession(1, Difficulty.hard), [4, 0, 5, 1, 8]);
    await initialize();
    expect(bloc.state.session!.status, GameStatus.computerWon);
    expect(repository.active, isNull);
    expect(repository.ended, [bloc.state.session]);
    expect(hard.calls, 1);
  });

  test(
    'illegal and terminal taps do not write and a terminal X skips O',
    () async {
      repository.active = play(newSession(1, Difficulty.easy), [0, 3, 1, 4]);
      await initialize();
      final original = bloc.state;
      bloc
        ..add(const HumanMoveRequested(-1))
        ..add(const HumanMoveRequested(9))
        ..add(const HumanMoveRequested(0));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state, original);
      expect(repository.writes, isEmpty);
      final won = await dispatch(
        const HumanMoveRequested(2),
        GameOperation.ready,
      );
      expect(won.session!.status, GameStatus.humanWon);
      bloc.add(const HumanMoveRequested(5));
      await Future<void>.delayed(Duration.zero);
      expect(repository.writes, [won.session]);
      expect(easy.calls, 0);
      final restarted = await dispatch(
        const RestartRequested(),
        GameOperation.ready,
      );
      expect(restarted.session!.difficulty, Difficulty.easy);
      expect(restarted.session!.id, isNot(won.session!.id));
      expect(repository.ended, [won.session]);
    },
  );

  test('initial read failure blocks writes until a successful retry', () async {
    repository.failRead = true;
    final failure = await dispatch(
      const GameInitialized(),
      GameOperation.failure,
    );
    expect(failure.failure, GameFailure.load);
    bloc.add(const NewGameRequested(Difficulty.easy));
    await Future<void>.delayed(Duration.zero);
    expect(repository.replacements, isEmpty);
    repository.failRead = false;
    expect(
      (await dispatch(const GameRetryRequested(), GameOperation.ready)).session,
      isNull,
    );
  });

  test(
    'failed X save keeps old board and reloads before permitting another tap',
    () async {
      final original = repository.active = newSession(1, Difficulty.easy);
      await initialize();
      repository.beforeSave = (_) async => throw StateError('save failed');
      final failed = await dispatch(
        const HumanMoveRequested(8),
        GameOperation.failure,
      );
      expect(failed.failure, GameFailure.move);
      expect(failed.session, original);
      bloc.add(const HumanMoveRequested(7));
      await Future<void>.delayed(Duration.zero);
      expect(repository.writes, hasLength(1));
      expect(easy.calls, 0);
      repository.failRead = true;
      final reload = await dispatch(
        const GameRetryRequested(),
        GameOperation.failure,
      );
      expect(reload.failure, GameFailure.reconcile);
      expect(reload.session, original);
      repository.failRead = false;
      repository.beforeSave = null;
      expect(
        (await dispatch(
          const GameRetryRequested(),
          GameOperation.ready,
        )).session,
        original,
      );
      expect(repository.writes, hasLength(1));
    },
  );

  for (final strategyFails in [false, true]) {
    test(
      'recovers pending O after ${strategyFails ? 'strategy' : 'save'} failure',
      () async {
        repository.active = newSession(1, Difficulty.easy);
        await initialize();
        easy.fails = strategyFails;
        repository.beforeSave = (session) async {
          if (session.currentTurn == Player.human) {
            throw StateError('save failed');
          }
        };
        final failed = await dispatch(
          const HumanMoveRequested(8),
          GameOperation.failure,
        );
        expect(failed.failure, GameFailure.opponent);
        expect(failed.session, repository.active);
        expect(failed.session!.board.cells[8], Player.human);
        expect(failed.session!.board.cells[0], isNull);
        bloc.add(const HumanMoveRequested(7));
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state, failed);
        repository.beforeSave = null;
        easy.fails = false;
        final recovered = await dispatch(
          const GameRetryRequested(),
          GameOperation.ready,
        );
        expect(recovered.session!.board.cells[0], Player.computer);
        expect(recovered.session!.board.cells[8], Player.human);
        expect(
          repository.writes.where(
            (session) => session.currentTurn == Player.computer,
          ),
          hasLength(1),
        );
      },
    );
  }

  test('recovery of a committed O write does not play O again', () async {
    repository.active = newSession(1, Difficulty.easy);
    await initialize();
    repository.afterSave = (session) async {
      if (session.currentTurn == Player.human) {
        throw StateError('ambiguous save');
      }
    };
    final failed = await dispatch(
      const HumanMoveRequested(8),
      GameOperation.failure,
    );
    expect(failed.session!.board.cells[0], isNull);
    final recovered = await dispatch(
      const GameRetryRequested(),
      GameOperation.ready,
    );
    expect(recovered.session!.board.cells[0], Player.computer);
    expect(repository.writes, hasLength(2));
    expect(easy.calls, 1);
  });

  for (final committed in [false, true]) {
    test(
      'reconciles ${committed ? 'committed' : 'rolled back'} replacement without replay',
      () async {
        final original = repository.active = play(
          newSession(1, Difficulty.easy),
          [0, 4],
        );
        await initialize();
        Future<void> fail() async => throw StateError('replacement failed');
        if (committed) {
          repository.afterReplace = fail;
        } else {
          repository.beforeReplace = fail;
        }
        final failed = await dispatch(
          const NewGameRequested(Difficulty.hard),
          GameOperation.failure,
        );
        expect(failed.failure, GameFailure.start);
        expect(failed.session, original);
        final recovered = await dispatch(
          const GameRetryRequested(),
          GameOperation.ready,
        );
        expect(recovered.session, repository.active);
        expect(
          recovered.session!.difficulty,
          committed ? Difficulty.hard : Difficulty.easy,
        );
        expect(repository.replacements, [Difficulty.hard]);
        expect(repository.ended, hasLength(committed ? 1 : 0));
        if (committed) expect(repository.ended.single.id, original.id);
      },
    );
  }

  test('closing waits for an accepted turn and ignores new events', () async {
    repository.active = newSession(1, Difficulty.easy);
    await initialize();
    final saving = Completer<void>();
    repository.beforeSave = (_) => saving.future;
    await dispatch(const HumanMoveRequested(8), GameOperation.busy);
    var closed = false;
    final closing = bloc.close().then((_) => closed = true);
    bloc.add(const RestartRequested());
    await Future<void>.delayed(Duration.zero);
    expect(closed, isFalse);
    saving.complete();
    await closing;
    expect(repository.writes, hasLength(2));
    expect(repository.replacements, isEmpty);
  });
}
