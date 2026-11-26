import 'package:flutter/material.dart';

import '../../model/data/board.dart';
import '../game_labels.dart';

class GameBoard extends StatelessWidget {
  const GameBoard({
    super.key,
    required this.board,
    required this.enabled,
    required this.onCellTap,
  });

  final Board board;
  final bool enabled;
  final ValueChanged<int> onCellTap;

  @override
  Widget build(BuildContext context) {
    final winningLine = board.winningLine;
    return AspectRatio(
      aspectRatio: 1,
      child: Column(
        children: [
          for (var row = 0; row < 3; row++)
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var index = 3 * row; index < 3 * row + 3; index++)
                    Expanded(
                      child: _GameCell(
                        index: index,
                        mark: board.cells[index]?.mark,
                        winning: winningLine?.contains(index) ?? false,
                        onTap: enabled && board.cells[index] == null
                            ? () => onCellTap(index)
                            : null,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _GameCell extends StatelessWidget {
  const _GameCell({
    required this.index,
    required this.mark,
    required this.winning,
    required this.onTap,
  });

  final int index;
  final String? mark;
  final bool winning;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(3),
      child: Semantics(
        label:
            'Row ${index ~/ 3 + 1}, column ${index % 3 + 1}, ${mark ?? 'empty'}'
            '${winning ? ', winning cell' : ''}',
        child: OutlinedButton(
          key: Key('cell_$index'),
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            disabledForegroundColor: colors.onSurface,
            disabledBackgroundColor: winning ? colors.primaryContainer : null,
          ),
          child: ExcludeSemantics(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(mark ?? '', style: const TextStyle(fontSize: 28)),
            ),
          ),
        ),
      ),
    );
  }
}
