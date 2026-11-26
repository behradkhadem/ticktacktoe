import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ticktacktoe/features/tic_tac_toe/bloc/history_cubit.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/data/difficulty.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/data/game_session.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/game_engine.dart';

import '../fake_game_repository.dart';

void main() {
  test('distinguishes empty, changing history, errors and retry', () async {
    final repository = FakeGameRepository();
    var subscriptions = 0;
    var cancellations = 0;
    final cancelling = Completer<void>();
    final first = StreamController<List<GameSession>>(
      onCancel: () {
        cancellations++;
        return cancelling.future;
      },
    );
    final second = StreamController<List<GameSession>>(
      onCancel: () => cancellations++,
    );
    repository.history = () =>
        subscriptions++ == 0 ? first.stream : second.stream;

    final cubit = HistoryCubit(repository: repository);
    expect(cubit.state.status, HistoryStatus.loading);
    expect(subscriptions, 1);
    final empty = cubit.stream.firstWhere(
      (state) => state.status == HistoryStatus.loaded,
    );
    first.add([]);
    expect((await empty).sessions, isEmpty);

    var completed = newSession(1, Difficulty.hard);
    for (final index in [0, 3, 1, 4, 2]) {
      completed = const GameEngine().applyMove(
        completed,
        index,
        completed.currentTurn,
        now: testTime,
      );
    }
    repository.active = newSession(2, Difficulty.medium);
    await repository.createOrReplaceActive(Difficulty.easy);
    final abandoned = repository.ended.single;
    final history = [abandoned, completed];
    final updated = cubit.stream.first;
    first.add(history);
    final loaded = await updated;
    expect(loaded.sessions, history);
    history.clear();
    expect(loaded.sessions, [abandoned, completed]);
    expect(() => loaded.sessions.clear(), throwsUnsupportedError);

    final failure = cubit.stream.first;
    first.addError(StateError('read failed'));
    final failed = await failure;
    expect(failed.status, HistoryStatus.failure);
    expect(failed.sessions, [abandoned, completed]);

    final retry = cubit.retry();
    await cubit.retry();
    expect(cubit.state.status, HistoryStatus.loading);
    expect(subscriptions, 1);
    expect(cancellations, 1);
    cancelling.complete();
    await retry;
    final refreshed = cubit.stream.first;
    second.add([abandoned, completed]);
    expect((await refreshed).status, HistoryStatus.loaded);
    expect(subscriptions, 2);
    await cubit.close();
    expect(cancellations, 2);
    await first.close();
    await second.close();
  });

  test(
    'closing during retry waits for cancellation and skips resubscription',
    () async {
      final repository = FakeGameRepository();
      final cancelling = Completer<void>();
      final stream = StreamController<List<GameSession>>(
        onCancel: () => cancelling.future,
      );
      var subscriptions = 0;
      repository.history = () {
        subscriptions++;
        return stream.stream;
      };
      final cubit = HistoryCubit(repository: repository);
      final failure = cubit.stream.first;
      stream.addError(StateError('read failed'));
      await failure;
      final retry = cubit.retry();
      var closed = false;
      final closing = cubit.close().then((_) => closed = true);
      await Future<void>.delayed(Duration.zero);
      expect(closed, isFalse);
      cancelling.complete();
      await retry;
      await closing;
      expect(subscriptions, 1);
      await stream.close();
    },
  );
}
