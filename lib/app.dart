import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import 'core/routes/router.dart';
import 'core/theme/app_theme.dart';
import 'features/tic_tac_toe/bloc/game_bloc.dart';
import 'features/tic_tac_toe/bloc/history_cubit.dart';

class TickTackToeApp extends StatelessWidget {
  const TickTackToeApp({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => GetIt.instance<GameBloc>()..add(const GameInitialized()),
    child: const _RoutedApp(),
  );
}

class _RoutedApp extends StatefulWidget {
  const _RoutedApp();

  @override
  State<_RoutedApp> createState() => _RoutedAppState();
}

class _RoutedAppState extends State<_RoutedApp> {
  static const _title = 'Tick Tack Toe';

  late final _router = createRouter(
    title: _title,
    gameBloc: context.read<GameBloc>(),
    createHistory: () => GetIt.instance<HistoryCubit>(),
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: _title,
    locale: const Locale('en'),
    darkTheme: AppTheme.dark,
    themeMode: ThemeMode.dark,
    routerConfig: _router,
  );
}
