import 'package:drift/drift.dart';

@DataClassName('GameSessionRow')
class GameSessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get board => text()();
  TextColumn get currentTurn => text()();
  TextColumn get status => text()();
  TextColumn get difficulty => text()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get endedAt => integer().nullable()();

  @override
  List<String> get customConstraints => [
    "CHECK (length(board) = 9 AND length(CAST(board AS BLOB)) = 9 "
        "AND board NOT GLOB '*[^XO.]*')",
    // These enum names are part of the on-disk format.
    "CHECK (current_turn IN ('human', 'computer'))",
    "CHECK (status IN ('inProgress', 'humanWon', 'computerWon', 'draw', 'abandoned'))",
    "CHECK (difficulty IN ('easy', 'medium', 'hard'))",
    "CHECK ((status = 'inProgress') = (ended_at IS NULL))",
  ];
}
