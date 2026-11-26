import '../data/difficulty.dart';
import '../data/game_session.dart';

abstract interface class GameRepository {
  Future<GameSession?> getActiveSession();
  Future<GameSession> createOrReplaceActive(Difficulty difficulty);

  /// Applies and saves the human move before returning the committed session.
  Future<GameSession> playHumanMove(GameSession session, int index);

  /// Waits for the opponent, then applies and saves its move before returning.
  Future<GameSession> playOpponentMove(GameSession session);

  Future<void> saveSession(GameSession session);
  Stream<List<GameSession>> watchHistory();
}
