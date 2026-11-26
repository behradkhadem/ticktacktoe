import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../model/data/difficulty.dart';
import '../../model/data/game_status.dart';
import '../../model/data/player.dart';
import '../game_labels.dart';

class GameStatusIndicator extends StatelessWidget {
  const GameStatusIndicator({
    super.key,
    required this.difficulty,
    required this.status,
    required this.currentTurn,
  });

  final Difficulty difficulty;
  final GameStatus status;
  final Player currentTurn;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final statusText = status == GameStatus.inProgress
        ? switch (currentTurn) {
            Player.human => 'Your turn · X',
            Player.computer => 'Computer’s turn · O',
          }
        : status.label;
    return Column(
      children: [
        Text(
          difficulty.label,
          style: theme.textTheme.labelLarge?.copyWith(
            color: colors.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.small),
        Semantics(
          liveRegion: true,
          child: Text(
            statusText,
            style: theme.textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.medium,
          runSpacing: AppSpacing.small,
          children: [
            Text('You · X', style: TextStyle(color: colors.primary)),
            Text('Computer · O', style: TextStyle(color: colors.tertiary)),
          ],
        ),
      ],
    );
  }
}
