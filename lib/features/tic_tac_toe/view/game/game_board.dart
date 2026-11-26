import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../model/data/board.dart';
import 'game_cell.dart';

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
    final colors = Theme.of(context).colorScheme;
    final winningLine = board.winningLine;
    return AspectRatio(
      aspectRatio: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppSpacing.large),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.small),
          child: Column(
            children: [
              for (var row = 0; row < 3; row++)
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var index = 3 * row; index < 3 * row + 3; index++)
                        Expanded(
                          child: GameCell(
                            index: index,
                            player: board.cells[index],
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
        ),
      ),
    );
  }
}
