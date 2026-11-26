import '../data/difficulty.dart';
import '../data/game_session.dart';

abstract interface class GameRepository {
  Future<GameSession?> getActiveSession();
  Future<GameSession> createOrReplaceActive(Difficulty difficulty);
  Future<void> saveSession(GameSession session);
  Stream<List<GameSession>> watchHistory();
}
