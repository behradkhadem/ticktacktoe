import 'dart:developer' as developer;

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/game_settings.dart';
import '../model/data/difficulty.dart';
import '../model/data/game_session.dart';
import '../model/data/game_status.dart';
import '../model/data/player.dart';
import '../model/game_engine.dart';
import '../model/opponent/opponent_factory.dart';
import '../model/repository/game_repository.dart';

part 'game_event.dart';
part 'game_state.dart';

final class GameBloc extends Bloc<GameEvent, GameState> {
  GameBloc({
    required this._repository,
    required this._engine,
    required this._opponents,
    required this._now,
  }) : super(const GameState()) {
    on<GameEvent>((event, emit) async {
      if (_closing != null) return;
      await (_inFlight = _handle(event, emit));
    }, transformer: droppable());
  }

  final GameRepository _repository;
  final GameEngine _engine;
  final OpponentFactory _opponents;
  final DateTime Function() _now;
  Future<void>? _inFlight;
  Future<void>? _closing;

  Future<void> _handle(GameEvent event, Emitter<GameState> emit) async {
    switch (event) {
      case GameInitialized() when state.operation == GameOperation.initial:
        await _restore(emit, readFailure: GameFailure.load);
      case GameRetryRequested() when state.operation == GameOperation.failure:
        final readFailure = state.failure == GameFailure.load
            ? GameFailure.load
            : GameFailure.reconcile;
        await _restore(emit, readFailure: readFailure);
      case NewGameRequested(:final difficulty) when state.isReady:
        await _replace(difficulty, emit);
      case RestartRequested() when state.isReady && state.session != null:
        await _replace(state.session!.difficulty, emit);
      case HumanMoveRequested(:final index) when state.canMove:
        final session = state.session!;
        if (session.board.availableMoves.contains(index)) {
          await _playHuman(session, index, emit);
        }
      default:
        break;
    }
  }

  Future<void> _restore(
    Emitter<GameState> emit, {
    required GameFailure readFailure,
  }) async {
    final previous = state.session;
    emit(GameState(operation: GameOperation.loading, session: previous));
    final GameSession? active;
    try {
      active = await _repository.getActiveSession();
    } catch (error, stackTrace) {
      _fail(emit, readFailure, error, stackTrace);
      return;
    }
    if (active != null && active.currentTurn == Player.computer) {
      await _playOpponent(active, emit);
    } else {
      final completed = previous?.endedAt != null ? previous : null;
      emit(
        GameState(operation: GameOperation.ready, session: active ?? completed),
      );
    }
  }

  Future<void> _replace(Difficulty difficulty, Emitter<GameState> emit) async {
    emit(GameState(operation: GameOperation.busy, session: state.session));
    try {
      final session = await _repository.createOrReplaceActive(difficulty);
      emit(GameState(operation: GameOperation.ready, session: session));
    } catch (error, stackTrace) {
      _fail(emit, GameFailure.start, error, stackTrace);
    }
  }

  Future<void> _playHuman(
    GameSession session,
    int index,
    Emitter<GameState> emit,
  ) async {
    emit(GameState(operation: GameOperation.busy, session: session));
    final GameSession next;
    try {
      next = _engine.applyMove(session, index, Player.human, now: _now());
      await _repository.saveSession(next);
    } catch (error, stackTrace) {
      _fail(emit, GameFailure.move, error, stackTrace);
      return;
    }
    if (next.status == GameStatus.inProgress) {
      await _playOpponent(next, emit);
    } else {
      emit(GameState(operation: GameOperation.ready, session: next));
    }
  }

  Future<void> _playOpponent(
    GameSession session,
    Emitter<GameState> emit,
  ) async {
    emit(GameState(operation: GameOperation.busy, session: session));
    try {
      await Future<void>.delayed(computerMoveDelay);
      final strategy = _opponents.forDifficulty(session.difficulty);
      final index = strategy.selectMove(session);
      final next = _engine.applyMove(
        session,
        index,
        Player.computer,
        now: _now(),
      );
      await _repository.saveSession(next);
      emit(GameState(operation: GameOperation.ready, session: next));
    } catch (error, stackTrace) {
      _fail(emit, GameFailure.opponent, error, stackTrace);
    }
  }

  void _fail(
    Emitter<GameState> emit,
    GameFailure failure,
    Object error,
    StackTrace stackTrace,
  ) {
    developer.log(
      failure.message,
      name: 'GameBloc',
      error: error,
      stackTrace: stackTrace,
    );
    emit(
      GameState(
        operation: GameOperation.failure,
        session: state.session,
        failure: failure,
      ),
    );
  }

  @override
  // Let the accepted turn finish both writes before Bloc closes its emitter.
  Future<void> close() => _closing ??= (_inFlight ?? Future<void>.value())
      .whenComplete(() => super.close());
}
