/// The persisted fields of a game session, independent of the database driver.
final class GameSessionRecord {
  const GameSessionRecord({
    required this.id,
    required this.board,
    required this.currentTurn,
    required this.status,
    required this.difficulty,
    required this.createdAt,
    required this.updatedAt,
    required this.endedAt,
  });

  final int id;
  final String board;
  final String currentTurn;
  final String status;
  final String difficulty;

  /// Timestamps use UTC epoch milliseconds.
  final int createdAt;
  final int updatedAt;
  final int? endedAt;
}
