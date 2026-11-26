import 'dart:io';
import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ticktacktoe/app.dart';
import 'package:ticktacktoe/core/database/impl/drift_persistance_service.dart';
import 'package:ticktacktoe/core/database/persistance_service.dart';
import 'package:ticktacktoe/core/di/service_locator.dart';
import 'package:ticktacktoe/core/routes/routes.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/data/game_session.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/opponent/minimax_strategy.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/opponent/opponent_factory.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/opponent/opponent_strategy.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/opponent/tactical_strategy.dart';
import 'package:ticktacktoe/features/tic_tac_toe/view/history/history_tile.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.onlyPumps;

  testWidgets('a completed game appears in real history exactly once', (
    tester,
  ) async {
    await _withApp(tester, () async {
      final router = GoRouter.of(tester.element(_control('new_game')));
      router.goNamed(Routes.game);
      await _settle(tester);
      expect(router.routeInformationProvider.value.uri.path, Routes.homePath);
      expect(_control('cell_0'), findsNothing);

      await _startEasy(tester);
      await tester.tap(_control('cell_0'));
      await tester.tap(_control('cell_8'));
      await _waitFor(tester, _mark(3, 'O'));
      _expectBoard(['X', '', '', 'O', '', '', '', '', '']);

      await _tap(tester, _control('cell_1'));
      await _waitFor(tester, _mark(4, 'O'));
      _expectBoard(['X', 'X', '', 'O', 'O', '', '', '', '']);

      await _tap(tester, _control('cell_2'));
      await _waitFor(tester, find.text('You won'));
      _expectBoard(['X', 'X', 'X', 'O', 'O', '', '', '', '']);
      for (var index = 0; index < 9; index++) {
        expect(
          tester.widget<OutlinedButton>(_control('cell_$index')).onPressed,
          isNull,
        );
      }

      await _tap(tester, find.byType(BackButton));
      expect(_control('continue_game'), findsNothing);
      await _tap(tester, _control('history'));
      await _expectHistory(tester, 'You won');
    });
  });

  testWidgets('Back preserves progress and Restart archives one session', (
    tester,
  ) async {
    await _withApp(tester, () async {
      await _startEasy(tester);
      await _tap(tester, _control('cell_0'));
      await _waitFor(tester, _mark(3, 'O'));

      await _tap(tester, find.byType(BackButton));
      expect(find.text('Saved game · Easy'), findsOneWidget);
      await _tap(tester, _control('continue_game'));
      _expectBoard(['X', '', '', 'O', '', '', '', '', '']);

      await _tap(tester, _control('restart_game'));
      expect(find.text('Restart?'), findsOneWidget);
      await _tap(tester, _control('confirm_replacement'));
      await _waitFor(tester, _mark(0, ''));
      _expectBoard(List.filled(9, ''));
      expect(find.text('Your turn · X'), findsOneWidget);
      expect(find.text('Easy'), findsOneWidget);

      await _tap(tester, find.byType(BackButton));
      expect(_control('continue_game'), findsOneWidget);
      await _tap(tester, _control('history'));
      await _expectHistory(tester, 'Abandoned');
      await _tap(tester, find.byType(BackButton));
      expect(_control('continue_game'), findsOneWidget);
    });
  });
}

Future<void> _withApp(WidgetTester tester, Future<void> Function() run) async {
  final locator = GetIt.instance;
  final directory = await Directory.systemTemp.createTemp('tick_tack_toe_');
  try {
    await ServiceLocator.setup();
    await locator.unregister<PersistanceService>();
    await locator.unregister<OpponentFactory>();
    locator.registerSingleton<PersistanceService>(
      DriftPersistanceService(
        executor: NativeDatabase.createInBackground(
          File.fromUri(directory.uri.resolve('game.sqlite')),
        ),
        now: DateTime.now,
      ),
      dispose: (service) => service.close(),
    );
    locator.registerSingleton(
      OpponentFactory(
        easy: const _RowTwoOpponent(),
        medium: TacticalStrategy(random: Random(0)),
        hard: const MinimaxStrategy(),
      ),
    );

    await tester.pumpWidget(const TickTackToeApp());
    await _waitFor(
      tester,
      find.byWidgetPredicate(
        (widget) =>
            widget is FilledButton &&
            widget.key == const Key('new_game') &&
            widget.onPressed != null,
        description: 'enabled New game button',
      ),
    );
    await run();
  } finally {
    await tester.pumpWidget(const SizedBox.shrink());
    await _settle(tester);
    await locator.reset();
    await directory.delete(recursive: true);
  }
}

Future<void> _startEasy(WidgetTester tester) async {
  await _tap(tester, _control('difficulty_easy'));
  await _tap(tester, _control('new_game'));
  await _waitFor(tester, _control('cell_0'));
  expect(find.text('Easy'), findsOneWidget);
  expect(find.text('Your turn · X'), findsOneWidget);
  _expectBoard(List.filled(9, ''));
}

Finder _control(String key) => find.byKey(Key(key));

Finder _mark(int index, String mark) => find.descendant(
  of: _control('cell_$index'),
  matching: mark.isEmpty
      ? find.bySemanticsLabel(RegExp(r', empty$'))
      : find.text(mark),
  matchRoot: true,
);

void _expectBoard(List<String> marks) {
  for (var index = 0; index < marks.length; index++) {
    expect(_mark(index, marks[index]), findsOneWidget, reason: 'Cell $index');
  }
}

Future<void> _expectHistory(WidgetTester tester, String outcome) async {
  await _waitFor(tester, find.text(outcome));
  final tile = find.byType(HistoryTile);
  expect(tile, findsOneWidget);
  expect(
    find.descendant(of: tile, matching: find.text(outcome)),
    findsOneWidget,
  );
  expect(
    find.descendant(of: tile, matching: find.textContaining('Easy · ')),
    findsOneWidget,
  );
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) => tester.pumpAndSettle(
  const Duration(milliseconds: 100),
  EnginePhase.sendSemanticsUpdate,
  const Duration(seconds: 15),
);

Future<void> _waitFor(WidgetTester tester, Finder finder) async {
  final elapsed = Stopwatch()..start();
  while (finder.evaluate().isEmpty &&
      elapsed.elapsed < const Duration(seconds: 15)) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(finder, findsOneWidget);
}

final class _RowTwoOpponent implements OpponentStrategy {
  const _RowTwoOpponent();

  @override
  int selectMove(GameSession session) =>
      [3, 4].firstWhere(session.board.availableMoves.contains);
}
