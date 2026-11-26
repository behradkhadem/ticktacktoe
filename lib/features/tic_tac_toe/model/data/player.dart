enum Player {
  human,
  computer;

  Player get other => this == human ? computer : human;
}
