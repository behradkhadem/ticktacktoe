import 'dart:async';
import 'dart:ui' show SemanticsAction, Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:ticktacktoe/app.dart';
import 'package:ticktacktoe/core/di/service_locator.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/data/difficulty.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/data/game_session.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/data/game_status.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/data/player.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/game_engine.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/opponent/opponent_factory.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/repository/game_repository.dart';
import 'package:ticktacktoe/features/tic_tac_toe/view/widgets/game_board.dart';

import 'features/tic_tac_toe/fake_game_repository.dart';

void main() {
  final locator = GetIt.instance;
  late FakeGameRepository repository;
  late FirstAvailableStrategy strategy;

  setUp(() async {
    repository = FakeGameRepository();
    await ServiceLocator.setup();
    await locator.unregister<GameRepository>();
    await locator.unregister<OpponentFactory>();
    locator.registerSingleton<GameRepository>(repository);
    strategy = FirstAvailableStrategy();
    locator.registerSingleton(
      OpponentFactory(easy: strategy, medium: strategy, hard: strategy),
    );
  });
  tearDown(locator.reset);

  Finder control(String key) => find.byKey(Key(key));

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(const TickTackToeApp());
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  GameSession playedSession(List<int> moves, {int id = 1}) {
    var session = newSession(id, Difficulty.hard);
    for (final move in moves) {
      session = const GameEngine().applyMove(
        session,
        move,
        session.currentTurn,
        now: testTime,
      );
    }
    return session;
  }

  testWidgets(
    'Home uses dark Material 3 and English LTR on a light RTL device',
    (tester) async {
      final dispatcher = tester.platformDispatcher;
      dispatcher.platformBrightnessTestValue = Brightness.light;
      dispatcher.localesTestValue = const [Locale('ar')];
      addTearDown(dispatcher.clearPlatformBrightnessTestValue);
      addTearDown(dispatcher.clearLocalesTestValue);

      await open(tester);

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.title, 'Tick Tack Toe');

      final heading = find.text('Tick Tack Toe');
      expect(heading, findsOneWidget);
      final context = tester.element(heading);
      expect(Theme.of(context).brightness, Brightness.dark);
      expect(Theme.of(context).useMaterial3, isTrue);
      expect(Localizations.localeOf(context).languageCode, 'en');
      expect(Directionality.of(context), TextDirection.ltr);
    },
  );

  for (final difficulty in Difficulty.values) {
    testWidgets('starts ${difficulty.name} with X and an empty board', (
      tester,
    ) async {
      await open(tester);
      final selector = find.byType(SegmentedButton<Difficulty>);
      expect(tester.widget<SegmentedButton<Difficulty>>(selector).selected, {
        Difficulty.medium,
      });
      await tap(tester, control('difficulty_${difficulty.name}'));
      await tap(tester, control('new_game'));
      expect(find.text('Your turn · X'), findsOneWidget);
      expect(repository.active!.difficulty, difficulty);
      for (var index = 0; index < 9; index++) {
        expect(
          tester.widget<OutlinedButton>(control('cell_$index')).onPressed,
          isNotNull,
        );
      }
    });
  }

  testWidgets('Saved game first appears on Home after starting and returning', (
    tester,
  ) async {
    await open(tester);
    final homeRoute = ModalRoute.of(tester.element(control('new_game')))!;
    final savedGame = find.text('Saved game · Medium', skipOffstage: false);

    await tester.tap(control('new_game'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(homeRoute.secondaryAnimation!.status, AnimationStatus.forward);
    expect(repository.active, isNotNull);
    expect(savedGame, findsNothing);

    await tester.pumpAndSettle();
    expect(find.text('Your turn · X'), findsOneWidget);
    await tap(tester, find.byType(BackButton));
    expect(savedGame, findsOneWidget);
    expect(control('continue_game'), findsOneWidget);
  });

  testWidgets('restore, Continue, and Back preserve the saved session', (
    tester,
  ) async {
    final original = playedSession([8]);
    repository.active = original;
    await open(tester);
    expect(find.text('Tick Tack Toe'), findsOneWidget);
    expect(find.text('Saved game · Hard'), findsOneWidget);
    final recovered = repository.active!;
    expect(recovered.id, original.id);
    expect(repository.writes, [recovered]);
    expect(recovered.board.cells[0], Player.computer);

    await tap(tester, control('continue_game'));
    expect(
      find.descendant(of: control('cell_8'), matching: find.text('X')),
      findsOneWidget,
    );
    expect(tester.widget<OutlinedButton>(control('cell_8')).onPressed, isNull);
    await tap(tester, find.byType(BackButton));
    await tap(tester, control('history'));
    expect(find.text('No games in history yet.'), findsOneWidget);
    await tap(tester, find.byType(BackButton));
    expect(control('continue_game'), findsOneWidget);
    expect(repository.active, recovered);
    expect(repository.reads, 1);
    expect(repository.ended, isEmpty);
  });

  testWidgets('waits 500 ms after saving X before calculating O', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, control('new_game'));

    await tester.tap(control('cell_8'));
    await tester.pump();
    expect(repository.writes.single.board.cells[8], Player.human);
    expect(find.bySemanticsLabel('Computer’s turn · O'), findsOneWidget);
    expect(tester.widget<OutlinedButton>(control('cell_0')).onPressed, isNull);

    await tester.pump(const Duration(milliseconds: 499));
    expect(strategy.calls, 0);
    expect(repository.writes, hasLength(1));

    await tester.pump(const Duration(milliseconds: 1));
    expect(strategy.calls, 1);
    expect(repository.writes, hasLength(2));
    expect(repository.active!.board.cells[0], Player.computer);
    await tester.pumpAndSettle();
    expect(find.text('Your turn · X'), findsOneWidget);
  });

  for (final (size, textScale) in [
    (const Size(390, 844), 1.0),
    (const Size(320, 568), 2.0),
  ]) {
    testWidgets('board stays in place through a turn at ${size.width}px', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final humanSave = Completer<void>();
      final computerSave = Completer<void>();
      addTearDown(() {
        if (!humanSave.isCompleted) humanSave.complete();
        if (!computerSave.isCompleted) computerSave.complete();
      });
      repository.beforeSave = (session) =>
          session.currentTurn == Player.computer
          ? humanSave.future
          : computerSave.future;

      await open(tester);
      await tap(tester, control('new_game'));
      final firstCell = control('cell_0');
      await tester.ensureVisible(firstCell);
      await tester.pumpAndSettle();
      final board = find.byType(GameBoard);
      final initialBounds = tester.getRect(board);

      await tester.tap(firstCell);
      await tester.pump();
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(tester.getRect(board), initialBounds, reason: 'Saving the X move');

      humanSave.complete();
      await tester.pump();
      expect(find.bySemanticsLabel('Computer’s turn · O'), findsOneWidget);
      expect(find.bySemanticsLabel('Your turn · X'), findsNothing);
      expect(tester.getRect(board), initialBounds, reason: 'Computer’s turn');

      computerSave.complete();
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Your turn · X'), findsOneWidget);
      expect(find.bySemanticsLabel('Computer’s turn · O'), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(tester.getRect(board), initialBounds, reason: 'Back to your turn');
    });
  }

  testWidgets(
    'both replacement paths confirm, archive once, and keep the right difficulty',
    (tester) async {
      final original = repository.active = newSession(1, Difficulty.hard);
      await open(tester);
      await tap(tester, control('difficulty_easy'));
      await tap(tester, control('new_game'));
      expect(
        find.textContaining('appear in History as Abandoned'),
        findsOneWidget,
      );
      await tap(tester, find.text('Cancel'));
      expect(repository.active, original);
      expect(repository.replacements, isEmpty);
      await tap(tester, control('new_game'));
      await tap(tester, control('confirm_replacement'));
      final first = repository.active!;
      expect(first.difficulty, Difficulty.easy);
      expect(first.id, isNot(original.id));
      expect(repository.ended.single.status, GameStatus.abandoned);
      expect(repository.ended.single.id, original.id);

      await tap(tester, control('cell_8'));
      final played = repository.active!;
      await tap(tester, control('restart_game'));
      await tap(tester, find.text('Cancel'));
      expect(repository.active, played);
      expect(repository.ended, hasLength(1));
      await tap(tester, control('restart_game'));
      await tap(tester, control('confirm_replacement'));
      final replacement = repository.active!;
      expect(replacement.id, isNot(played.id));
      expect(replacement.difficulty, played.difficulty);
      expect(replacement.board.availableMoves, hasLength(9));
      expect(repository.ended.map((session) => session.id), [
        played.id,
        original.id,
      ]);
      expect(repository.ended.first.board, played.board);

      await tap(tester, find.byType(BackButton));
      await tap(tester, control('history'));
      expect(find.text('Abandoned'), findsNWidgets(2));
    },
  );

  testWidgets('opening Game directly without a session returns to Home', (
    tester,
  ) async {
    await open(tester);
    final context = tester.element(find.text('Tick Tack Toe'));
    GoRouter.of(context).go('/game');
    await tester.pumpAndSettle();
    expect(find.text('Tick Tack Toe'), findsOneWidget);
    expect(control('cell_0'), findsNothing);
    expect(repository.replacements, isEmpty);
  });

  testWidgets('a pending Home start does not interrupt History', (
    tester,
  ) async {
    await open(tester);
    final replacing = Completer<void>();
    repository.beforeReplace = () => replacing.future;
    await tester.tap(control('new_game'));
    await tester.pump();
    expect(repository.replacements, [Difficulty.medium]);
    await tester.tap(control('history'));
    await tester.pump();
    replacing.complete();
    await tester.pumpAndSettle();
    expect(find.text('No games in history yet.'), findsOneWidget);
    expect(control('cell_0'), findsNothing);
    await tap(tester, find.byType(BackButton));
    expect(control('continue_game'), findsOneWidget);
  });

  testWidgets(
    'a failed replacement stays on Home and asks for fresh confirmation',
    (tester) async {
      final original = repository.active = newSession(1, Difficulty.easy);
      repository.beforeReplace = () async => throw StateError('write failed');
      await open(tester);
      await tap(tester, control('new_game'));
      await tap(tester, control('confirm_replacement'));
      expect(find.text('Could not start a new game.'), findsOneWidget);
      expect(control('cell_0'), findsNothing);
      expect(repository.active, original);
      await tap(tester, find.text('Retry'));
      expect(repository.replacements, [Difficulty.medium]);
      expect(repository.ended, isEmpty);
      expect(control('continue_game'), findsOneWidget);
      await tap(tester, control('new_game'));
      expect(control('confirm_replacement'), findsOneWidget);
    },
  );

  testWidgets('History error shows Retry and can recover an empty list', (
    tester,
  ) async {
    repository.history = () => Stream.error(StateError('read failed'));
    await open(tester);
    await tap(tester, control('history'));
    expect(find.text('Could not load history.'), findsOneWidget);
    expect(find.text('No games in history yet.'), findsNothing);
    repository.history = () => Stream<List<GameSession>>.value([]);
    await tap(tester, find.text('Retry'));
    expect(find.text('No games in history yet.'), findsOneWidget);
  });

  testWidgets('History presents all ended outcomes in repository order', (
    tester,
  ) async {
    repository.active = newSession(5, Difficulty.easy);
    final abandoned = newSession(4, Difficulty.medium);
    repository.ended.addAll([
      GameSession(
        id: abandoned.id,
        board: abandoned.board,
        currentTurn: abandoned.currentTurn,
        status: GameStatus.abandoned,
        difficulty: abandoned.difficulty,
        createdAt: testTime,
        updatedAt: testTime,
        endedAt: testTime,
      ),
      playedSession([0, 3, 1, 4, 2], id: 3),
      playedSession([0, 3, 1, 4, 8, 5], id: 2),
      playedSession([0, 1, 2, 4, 3, 5, 7, 6, 8]),
    ]);
    await open(tester);
    await tap(tester, control('history'));
    final positions = [
      for (final label in ['Abandoned', 'You won', 'Computer won', 'Draw'])
        tester.getTopLeft(find.text(label)).dy,
    ];
    expect(positions.toSet(), hasLength(4));
    expect(positions, orderedEquals([...positions]..sort()));
    expect(find.text('In progress'), findsNothing);
    expect(
      find.textContaining(RegExp(r'(Medium|Hard) · .* · ')),
      findsNWidgets(4),
    );
  });

  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(800, 1024),
  ]) {
    testWidgets(
      'screens remain usable at ${size.width.toInt()} px and 2× text',
      (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await open(tester);
        final selector = find.byType(SegmentedButton<Difficulty>);
        if (size.width < 400) {
          expect(
            tester.widget<SegmentedButton<Difficulty>>(selector).direction,
            Axis.vertical,
          );
        }
        expect(
          tester
              .getSemantics(find.bySemanticsLabel(RegExp('^Medium')))
              .flagsCollection
              .isSelected,
          Tristate.isTrue,
        );
        await tap(tester, control('difficulty_easy'));
        await tap(tester, control('new_game'));
        for (var index = 0; index < 9; index++) {
          final cell = control('cell_$index');
          await tester.ensureVisible(cell);
          await tester.pumpAndSettle();
          final label = find.bySemanticsLabel(
            'Row ${index ~/ 3 + 1}, column ${index % 3 + 1}, empty',
          );
          expect(label, findsOneWidget);
          expect(tester.getSize(cell).shortestSide, greaterThanOrEqualTo(48));
          expect(cell.hitTestable(), findsOneWidget);
          expect(
            tester
                .getSemantics(label)
                .getSemanticsData()
                .hasAction(SemanticsAction.tap),
            isTrue,
          );
        }
        expect(find.text('Your turn · X'), findsOneWidget);
        await tap(tester, control('cell_0'));
        final occupied = find.bySemanticsLabel('Row 1, column 1, X');
        expect(occupied, findsOneWidget);
        expect(
          tester
              .getSemantics(occupied)
              .getSemanticsData()
              .hasAction(SemanticsAction.tap),
          isFalse,
        );
        final colors = Theme.of(tester.element(control('cell_0'))).colorScheme;
        expect(
          tester.widget<Text>(find.text('X')).style?.color,
          colors.primary,
        );
        expect(
          tester.widget<Text>(find.text('O')).style?.color,
          colors.tertiary,
        );
        await tap(tester, control('restart_game'));
        await tap(tester, control('confirm_replacement'));
        await tap(tester, find.byType(BackButton));
        await tap(tester, control('history'));
        expect(find.text('Abandoned'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('difficulty selector lays out horizontally when labels fit', (
    tester,
  ) async {
    await open(tester);
    final selector = tester.widget<SegmentedButton<Difficulty>>(
      find.byType(SegmentedButton<Difficulty>),
    );
    expect(selector.direction, Axis.horizontal);
  });

  testWidgets(
    'a terminal board is read-only and Play again preserves its result',
    (tester) async {
      final semantics = tester.ensureSemantics();
      repository.active = playedSession([0, 3, 1, 4]);
      await open(tester);
      await tap(tester, control('continue_game'));
      await tap(tester, control('cell_2'));
      expect(find.text('You won'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('winning cell')), findsNWidgets(3));
      semantics.dispose();
      for (var index = 0; index < 9; index++) {
        expect(
          tester.widget<OutlinedButton>(control('cell_$index')).onPressed,
          isNull,
        );
      }
      expect(repository.writes, hasLength(1));
      await tap(tester, control('restart_game'));
      expect(control('confirm_replacement'), findsNothing);
      expect(repository.active!.difficulty, Difficulty.hard);
      expect(repository.active!.board.availableMoves, hasLength(9));
      await tap(tester, find.byType(BackButton));
      await tap(tester, control('history'));
      expect(find.text('You won'), findsOneWidget);
      expect(
        find.textContaining(RegExp(r'Hard · (Wed|Thu), Nov')),
        findsOneWidget,
      );
    },
  );

  testWidgets('a terminal write that threw after commit can recover to Home', (
    tester,
  ) async {
    final original = repository.active = playedSession([0, 3, 1, 4]);
    repository.afterSave = (_) async =>
        throw StateError('commit could not be confirmed');
    await open(tester);
    await tap(tester, control('continue_game'));
    await tap(tester, control('cell_2'));
    expect(find.text('Could not confirm your move.'), findsOneWidget);
    expect(
      find.descendant(of: control('cell_2'), matching: find.text('X')),
      findsNothing,
    );
    expect(repository.ended.single.id, original.id);
    await tap(tester, find.text('Retry'));
    expect(find.text('Tick Tack Toe'), findsOneWidget);
    expect(control('continue_game'), findsNothing);
    expect(repository.writes, hasLength(1));
    await tap(tester, control('history'));
    expect(find.text('You won'), findsOneWidget);
  });
}
