import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:ticktacktoe/core/database/impl/drift_persistance_service.dart';
import 'package:ticktacktoe/core/database/persistance_service.dart';
import 'package:ticktacktoe/core/di/service_locator.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/data/difficulty.dart';
import 'package:ticktacktoe/features/tic_tac_toe/model/repository/game_repository.dart';

void main() {
  test('the repository uses the configured core persistence service', () async {
    final locator = GetIt.instance;
    addTearDown(locator.reset);

    await ServiceLocator.setup();
    await locator.unregister<PersistanceService>();
    final database = DriftPersistanceService(
      executor: NativeDatabase.memory(),
      now: () => DateTime.utc(2026, 11, 26),
    );
    locator.registerSingleton<PersistanceService>(
      database,
      dispose: (service) => service.close(),
    );

    final repository = locator<GameRepository>();
    final session = await repository.createOrReplaceActive(Difficulty.hard);
    final record = await database.getActiveSession();
    expect(locator<GameRepository>(), same(repository));
    expect(record?.id, session.id);
    expect(record?.difficulty, 'hard');
  });
}
