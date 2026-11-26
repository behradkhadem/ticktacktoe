import 'dart:async';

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

import 'features/tic_tac_toe/fake_game_repository.dart';

void main() {
  final locator = GetIt.instance;
  late FakeGameRepository repository;

  setUp(() async {
    repository = FakeGameRepository();
    await ServiceLocator.setup();
    await locator.unregister<GameRepository>();
    await locator.unregister<OpponentFactory>();
    locator.registerSingleton<GameRepository>(repository);
    final strategy = FirstAvailableStrategy();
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

  GameSession playedSession(List<int> moves) {
    var session = newSession(1, Difficulty.hard);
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
