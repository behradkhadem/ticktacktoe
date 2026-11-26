import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../bloc/history_cubit.dart';
import '../widgets/retry_message.dart';
import 'history_tile.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('History')),
    body: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.contentWidth + 2 * AppSpacing.large,
          ),
          child: BlocBuilder<HistoryCubit, HistoryState>(
            builder: (context, state) {
              final Widget? message = switch (state.status) {
                HistoryStatus.loading => const LinearProgressIndicator(
                  semanticsLabel: 'Loading history',
                ),
                HistoryStatus.failure => RetryMessage(
                  message: 'Could not load history.',
                  onRetry: context.read<HistoryCubit>().retry,
                ),
                HistoryStatus.loaded when state.sessions.isEmpty =>
                  const _EmptyHistory(),
                HistoryStatus.loaded => null,
              };
              return ListView.builder(
                padding: const EdgeInsets.all(AppSpacing.large),
                itemCount: state.sessions.length + (message == null ? 0 : 1),
                itemBuilder: (context, index) {
                  if (message != null && index == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.medium),
                      child: message,
                    );
                  }
                  final session =
                      state.sessions[message == null ? index : index - 1];
                  return HistoryTile(
                    key: ValueKey(session.id),
                    session: session,
                  );
                },
              );
            },
          ),
        ),
      ),
    ),
  );
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.large),
        child: Column(
          children: [
            Icon(
              Icons.history_rounded,
              size: 36,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: AppSpacing.medium),
            Text(
              'No games in history yet.',
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
