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
                HistoryStatus.loaded when state.sessions.isEmpty => const Text(
                  'No games in history yet.',
                  textAlign: TextAlign.center,
                ),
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
