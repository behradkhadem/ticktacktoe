import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../model/data/game_session.dart';
import '../../model/data/game_status.dart';
import '../game_labels.dart';

class HistoryTile extends StatelessWidget {
  const HistoryTile({super.key, required this.session});

  final GameSession session;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dates = MaterialLocalizations.of(context);
    final endedAt = session.endedAt!.toLocal();
    final outcomeColor = switch (session.status) {
      GameStatus.humanWon => colors.primary,
      GameStatus.computerWon => colors.tertiary,
      _ => colors.onSurface,
    };
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.small),
      color: colors.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.medium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              session.status.label,
              style: theme.textTheme.titleMedium?.copyWith(color: outcomeColor),
            ),
            const SizedBox(height: AppSpacing.small),
            Text(
              '${session.difficulty.label} · ${dates.formatMediumDate(endedAt)} · '
              '${dates.formatTimeOfDay(TimeOfDay.fromDateTime(endedAt))}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
