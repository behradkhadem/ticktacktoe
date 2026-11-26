import 'package:equatable/equatable.dart';

import 'player.dart';

final class Board extends Equatable {
  Board({required List<Player?> cells}) : cells = List.unmodifiable(cells) {
    if (this.cells.length != 9) {
      throw ArgumentError.value(
        cells.length,
        'cells.length',
        'Expected 9 cells',
      );
    }
  }

  Board.empty() : this(cells: List.filled(9, null));

  static const _lines = [
    [0, 1, 2],
    [3, 4, 5],
    [6, 7, 8],
    [0, 3, 6],
    [1, 4, 7],
    [2, 5, 8],
    [0, 4, 8],
    [2, 4, 6],
  ];

  final List<Player?> cells;

  List<int> get availableMoves => [
    for (var index = 0; index < cells.length; index++)
      if (cells[index] == null) index,
  ];

  bool get isFull => !cells.contains(null);

  List<int>? get winningLine {
    for (final line in _lines) {
      final mark = cells[line[0]];
      if (mark != null && mark == cells[line[1]] && mark == cells[line[2]]) {
        return line;
      }
    }
    return null;
  }

  Player? get winner {
    final line = winningLine;
    return line == null ? null : cells[line.first];
  }

  Board place(int index, Player player) {
    RangeError.checkValidIndex(index, cells);
    if (cells[index] != null) {
      throw StateError('Cell $index is occupied');
    }
    return Board(cells: [...cells]..[index] = player);
  }

  @override
  List<Object?> get props => [cells];
}
