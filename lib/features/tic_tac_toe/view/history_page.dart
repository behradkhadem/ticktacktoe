import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/history_cubit.dart';
import '../model/data/game_session.dart';
import 'game_labels.dart';
import 'widgets/retry_message.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('History')),
    body: SafeArea(
      child: BlocBuilder<HistoryCubit, HistoryState>(
        builder: (context, state) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (state.status == HistoryStatus.loading)
                const LinearProgressIndicator(),
              if (state.status == HistoryStatus.failure)
                RetryMessage(
                  message: 'Could not load history.',
                  onRetry: context.read<HistoryCubit>().retry,
                ),
              if (state.status == HistoryStatus.loaded &&
                  state.sessions.isEmpty)
                const Center(child: Text('No games in history yet.')),
              for (final session in state.sessions)
                _HistoryTile(key: ValueKey(session.id), session: session),
            ],
          );
        },
      ),
    ),
  );
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({super.key, required this.session});

  final GameSession session;

  @override
  Widget build(BuildContext context) {
    final dates = MaterialLocalizations.of(context);
    final endedAt = session.endedAt!.toLocal();
    return ListTile(
      title: Text(session.status.label),
      subtitle: Text(
        '${session.difficulty.label} · ${dates.formatMediumDate(endedAt)} · '
        '${dates.formatTimeOfDay(TimeOfDay.fromDateTime(endedAt))}',
      ),
    );
  }
}
