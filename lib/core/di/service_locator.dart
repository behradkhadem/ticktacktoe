import 'dart:math';

import 'package:get_it/get_it.dart';

import '../../features/tic_tac_toe/bloc/game_bloc.dart';
import '../../features/tic_tac_toe/bloc/history_cubit.dart';
import '../../features/tic_tac_toe/model/game_engine.dart';
import '../../features/tic_tac_toe/model/opponent/minimax_strategy.dart';
import '../../features/tic_tac_toe/model/opponent/opponent_factory.dart';
import '../../features/tic_tac_toe/model/opponent/random_strategy.dart';
import '../../features/tic_tac_toe/model/opponent/tactical_strategy.dart';
import '../../features/tic_tac_toe/model/repository/game_repository.dart';
import '../../features/tic_tac_toe/model/repository/impl/game_repository_impl.dart';
import '../database/impl/drift_persistance_service.dart';
import '../database/persistance_service.dart';

abstract final class ServiceLocator {
  static Future<void> setup() async {
    final locator = GetIt.instance;
    locator.registerLazySingleton<PersistanceService>(
      () => DriftPersistanceService.local(now: DateTime.now),
      dispose: (service) => service.close(),
    );
    locator.registerLazySingleton<GameRepository>(
      () =>
          GameRepositoryImpl(persistanceService: locator<PersistanceService>()),
    );
    locator.registerSingleton(const GameEngine());
    locator.registerLazySingleton(
      () => OpponentFactory(
        easy: RandomStrategy(random: Random()),
        medium: TacticalStrategy(random: Random()),
        hard: const MinimaxStrategy(),
      ),
    );
    locator.registerFactory(
      () => GameBloc(
        repository: locator<GameRepository>(),
        engine: locator<GameEngine>(),
        opponents: locator<OpponentFactory>(),
        now: DateTime.now,
      ),
    );
    locator.registerFactory(
      () => HistoryCubit(repository: locator<GameRepository>()),
    );
  }
}
