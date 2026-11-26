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
    final (icon, accent) = switch (session.status) {
      GameStatus.humanWon => (Icons.emoji_events_outlined, colors.primary),
      GameStatus.computerWon => (Icons.circle_outlined, colors.tertiary),
      GameStatus.draw => (Icons.drag_handle_rounded, colors.onSurfaceVariant),
      GameStatus.abandoned => (Icons.archive_outlined, colors.onSurfaceVariant),
      GameStatus.inProgress => (
        Icons.schedule_rounded,
        colors.onSurfaceVariant,
      ),
    };
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.small),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.medium),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppSpacing.medium),
                color: accent.withValues(alpha: 0.12),
              ),
              child: Icon(icon, size: 22, color: accent),
            ),
            const SizedBox(width: AppSpacing.medium),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session.status.label,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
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
          ],
        ),
      ),
    );
  }
}
