import '../model/data/difficulty.dart';
import '../model/data/game_status.dart';
import '../model/data/player.dart';

extension DifficultyLabel on Difficulty {
  String get label => switch (this) {
    Difficulty.easy => 'Easy',
    Difficulty.medium => 'Medium',
    Difficulty.hard => 'Hard',
  };
}

extension GameResultLabel on GameStatus {
  String get label => switch (this) {
    GameStatus.humanWon => 'You won',
    GameStatus.computerWon => 'Computer won',
    GameStatus.draw => 'Draw',
    GameStatus.abandoned => 'Abandoned',
    GameStatus.inProgress => 'In progress',
  };
}

extension PlayerMark on Player {
  String get mark => switch (this) {
    Player.human => 'X',
    Player.computer => 'O',
  };
}
