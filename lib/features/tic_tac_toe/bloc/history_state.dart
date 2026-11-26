part of 'history_cubit.dart';

enum HistoryStatus { loading, loaded, failure }

final class HistoryState extends Equatable {
  HistoryState({required this.status, List<GameSession> sessions = const []})
    : sessions = List.unmodifiable(sessions);

  final HistoryStatus status;
  final List<GameSession> sessions;

  @override
  List<Object?> get props => [status, sessions];
}
