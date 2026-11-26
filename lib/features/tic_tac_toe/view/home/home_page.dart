import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routes/routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../bloc/game_bloc.dart';
import '../../model/data/difficulty.dart';
import '../../model/data/game_status.dart';
import '../game_labels.dart';
import '../widgets/replacement_dialog.dart';
import '../widgets/retry_message.dart';
import 'difficulty_selector.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.title});

  final String title;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  var _difficulty = Difficulty.medium;
  GameState? _beforeStart;
  Animation<double>? _gameTransition;

  Future<void> _startGame() async {
    final difficulty = _difficulty;
    final confirmed = await confirmReplacement(context, 'New game');
    if (!mounted ||
        !confirmed ||
        _beforeStart != null ||
        ModalRoute.isCurrentOf(context) != true) {
      return;
    }
    final bloc = context.read<GameBloc>();
    if (!bloc.state.isReady) return;
    _beforeStart = bloc.state;
    bloc.add(NewGameRequested(difficulty));
  }

  void _onGameTransition(AnimationStatus status) {
    if (status.isAnimating) return;
    _gameTransition?.removeStatusListener(_onGameTransition);
    setState(() {
      _gameTransition = null;
      _beforeStart = null;
    });
  }

  @override
  void dispose() {
    _gameTransition?.removeStatusListener(_onGameTransition);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<GameBloc, GameState>(
      listener: (context, state) {
        if (_beforeStart == null ||
            _gameTransition != null ||
            state.isWorking) {
          return;
        }
        final route = ModalRoute.of(context);
        if (state.isReady && route != null && route.isCurrent) {
          // Home remains visible underneath Game during the forward animation.
          final transition = route.secondaryAnimation!;
          _gameTransition = transition;
          transition.addStatusListener(_onGameTransition);
          context.goNamed(Routes.game);
        } else {
          _beforeStart = null;
        }
      },
      builder: (context, state) {
        final theme = Theme.of(context);
        final colors = theme.colorScheme;
        final session = (_beforeStart ?? state).session;
        final active = session?.status == GameStatus.inProgress;
        final canInteract = state.isReady && _beforeStart == null;
        final newGameAction = canInteract ? _startGame : null;
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.large),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppSpacing.contentWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _HomeHero(title: widget.title),
                      const SizedBox(height: AppSpacing.large),
                      if (state.isWorking)
                        const LinearProgressIndicator(
                          semanticsLabel: 'Loading game',
                        ),
                      if (state.failure case final failure?)
                        RetryMessage(
                          message: failure.message,
                          onRetry: () => context.read<GameBloc>().add(
                            const GameRetryRequested(),
                          ),
                        ),
                      if (active) ...[
                        Card(
                          margin: EdgeInsets.zero,
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.medium),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Saved game · ${session!.difficulty.label}',
                                  style: theme.textTheme.titleMedium,
                                ),
                                const SizedBox(height: AppSpacing.small),
                                FilledButton.icon(
                                  key: const Key('continue_game'),
                                  onPressed: canInteract
                                      ? () => context.goNamed(Routes.game)
                                      : null,
                                  icon: const Icon(Icons.play_arrow_rounded),
                                  label: const Text('Continue game'),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.large),
                      ] else if (session != null)
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppSpacing.medium,
                          ),
                          child: Text(
                            session.status.label,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      Text(
                        'Difficulty',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.small),
                      DifficultySelector(
                        selected: _difficulty,
                        onChanged: canInteract
                            ? (difficulty) =>
                                  setState(() => _difficulty = difficulty)
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.medium),
                      if (active)
                        OutlinedButton.icon(
                          key: const Key('new_game'),
                          onPressed: newGameAction,
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('New game'),
                        )
                      else
                        FilledButton.icon(
                          key: const Key('new_game'),
                          onPressed: newGameAction,
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('New game'),
                        ),
                      const SizedBox(height: AppSpacing.small),
                      TextButton.icon(
                        key: const Key('history'),
                        onPressed: () => context.goNamed(Routes.history),
                        icon: const Icon(Icons.history_rounded),
                        label: const Text('History'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HomeHero extends StatelessWidget {
  const _HomeHero({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    const marks = ['X', '', 'O', '', 'X', '', 'O', '', ''];

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.large),
        border: Border.all(color: colors.outlineVariant),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [colors.primaryContainer, colors.surfaceContainerLow],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.large),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: SizedBox(
                width: 128,
                child: Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final mark in marks)
                      Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: colors.surface.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(AppSpacing.small),
                        ),
                        child: Icon(
                          switch (mark) {
                            'X' => Icons.close_rounded,
                            'O' => Icons.circle_outlined,
                            _ => Icons.fiber_manual_record,
                          },
                          size: mark.isEmpty ? 4 : 23,
                          color: switch (mark) {
                            'X' => colors.primary,
                            'O' => colors.tertiary,
                            _ => colors.outline,
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.medium),
            Semantics(
              header: true,
              child: Text(title, style: theme.textTheme.displaySmall),
            ),
          ],
        ),
      ),
    );
  }
}
