import 'dart:async';
import 'dart:developer' as developer;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../model/data/game_session.dart';
import '../model/repository/game_repository.dart';

part 'history_state.dart';

final class HistoryCubit extends Cubit<HistoryState> {
  HistoryCubit({required this._repository})
    : super(HistoryState(status: HistoryStatus.loading)) {
    _subscribe();
  }

  final GameRepository _repository;
  StreamSubscription<List<GameSession>>? _subscription;
  Future<void>? _retrying;
  Future<void>? _closing;

  void _subscribe() {
    try {
      _subscription = _repository.watchHistory().listen(
        (sessions) {
          if (_closing == null && state.status != HistoryStatus.failure) {
            emit(
              HistoryState(status: HistoryStatus.loaded, sessions: sessions),
            );
          }
        },
        onError: _fail,
        onDone: () {
          _subscription = null;
          if (state.status == HistoryStatus.loading) {
            _fail(
              StateError('History closed before emitting a list'),
              StackTrace.current,
            );
          }
        },
      );
    } catch (error, stackTrace) {
      _fail(error, stackTrace);
    }
  }

  Future<void> retry() async {
    if (_closing != null || state.status != HistoryStatus.failure) return;
    emit(HistoryState(status: HistoryStatus.loading, sessions: state.sessions));
    await (_retrying = _resubscribe());
  }

  Future<void> _resubscribe() async {
    final subscription = _subscription;
    _subscription = null;
    try {
      await subscription?.cancel();
      if (_closing == null) _subscribe();
    } catch (error, stackTrace) {
      _fail(error, stackTrace);
    }
  }

  void _fail(Object error, StackTrace stackTrace) {
    if (_closing != null) return;
    developer.log(
      'Could not load history.',
      name: 'HistoryCubit',
      error: error,
      stackTrace: stackTrace,
    );
    emit(HistoryState(status: HistoryStatus.failure, sessions: state.sessions));
  }

  @override
  Future<void> close() =>
      _closing ??= _cancelHistory().whenComplete(() => super.close());

  Future<void> _cancelHistory() async {
    await _retrying;
    await _subscription?.cancel();
  }
}
