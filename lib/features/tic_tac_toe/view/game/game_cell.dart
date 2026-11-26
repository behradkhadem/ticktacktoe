import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../model/data/player.dart';
import '../game_labels.dart';

class GameCell extends StatelessWidget {
  const GameCell({
    super.key,
    required this.index,
    required this.player,
    required this.winning,
    required this.onTap,
  });

  final int index;
  final Player? player;
  final bool winning;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final mark = player?.mark;
    final markColor = switch (player) {
      Player.human => colors.primary,
      Player.computer => colors.tertiary,
      null => colors.onSurface,
    };
    final tileColor = player == null
        ? colors.surfaceContainer
        : Color.alphaBlend(
            markColor.withValues(alpha: winning ? 0.22 : 0.08),
            colors.surfaceContainer,
          );
    final border = BorderSide(
      color: winning ? markColor : colors.outlineVariant,
      width: winning ? 2 : 1,
    );
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.small / 2),
      child: OutlinedButton(
        key: Key('cell_$index'),
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.all(AppSpacing.small),
          backgroundColor: tileColor,
          disabledBackgroundColor: tileColor,
          side: border,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.medium),
          ),
        ),
        child: Semantics(
          label:
              'Row ${index ~/ 3 + 1}, column ${index % 3 + 1}, ${mark ?? 'empty'}'
              '${winning ? ', winning cell' : ''}',
          child: ExcludeSemantics(
            child: mark == null
                ? Icon(
                    Icons.fiber_manual_record,
                    size: 6,
                    color: colors.outline,
                  )
                : FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      mark,
                      style: theme.textTheme.displaySmall?.copyWith(
                        color: markColor,
                        fontSize: 56,
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
