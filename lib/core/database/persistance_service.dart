import 'game_session_record.dart';

abstract interface class PersistanceService {
  Future<GameSessionRecord?> getActiveSession();

  /// Checks the prior active record and the new record inside the transaction.
  /// If validation throws, the backend rolls back the replacement.
  Future<GameSessionRecord> createOrReplaceActive({
    required String board,
    required String currentTurn,
    required String difficulty,
    required void Function(GameSessionRecord) validate,
  });

  Future<void> saveSession(GameSessionRecord session);
  Stream<List<GameSessionRecord>> watchHistory();
  Future<void> close();
}
