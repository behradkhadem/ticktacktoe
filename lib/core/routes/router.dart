import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/tic_tac_toe/bloc/game_bloc.dart';
import '../../features/tic_tac_toe/bloc/history_cubit.dart';
import '../../features/tic_tac_toe/view/game/game_page.dart';
import '../../features/tic_tac_toe/view/history/history_page.dart';
import '../../features/tic_tac_toe/view/home/home_page.dart';
import 'routes.dart';

GoRouter createRouter({
  required String title,
  required GameBloc gameBloc,
  required HistoryCubit Function() createHistory,
}) => GoRouter(
  initialLocation: Routes.homePath,
  overridePlatformDefaultLocation: true,
  routes: [
    GoRoute(
      path: Routes.homePath,
      name: Routes.home,
      builder: (_, _) => HomePage(title: title),
      routes: [
        GoRoute(
          path: Routes.gamePath,
          name: Routes.game,
          redirect: (_, _) =>
              gameBloc.state.session == null ? Routes.homePath : null,
          builder: (_, _) => const GamePage(),
        ),
        GoRoute(
          path: Routes.historyPath,
          name: Routes.history,
          builder: (_, _) => BlocProvider(
            create: (_) => createHistory(),
            child: const HistoryPage(),
          ),
        ),
      ],
    ),
  ],
);
