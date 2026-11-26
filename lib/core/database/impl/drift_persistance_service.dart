import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';

import '../game_session_record.dart';
import '../persistance_service.dart';
import 'tables/game_sessions.dart';

part 'drift_persistance_service.g.dart';

@DriftDatabase(tables: [GameSessions])
final class DriftPersistanceService extends _$DriftPersistanceService
    implements PersistanceService {
  DriftPersistanceService({required QueryExecutor executor, required this._now})
    : super(executor);

  DriftPersistanceService.local({required DateTime Function() now})
    : this(
        now: now,
        executor: LazyDatabase(() async {
          final directory = await getApplicationSupportDirectory();
          final file = File.fromUri(
            directory.uri.resolve('tick_tack_toe.sqlite'),
          );
          return NativeDatabase.createInBackground(file);
        }),
      );

  static const _activeStatus = 'inProgress';
  static const _abandonedStatus = 'abandoned';
  static const _endedStatuses = [
    'humanWon',
    'computerWon',
    'draw',
    _abandonedStatus,
  ];

  final DateTime Function() _now;

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => transaction(() async {
      await migrator.createAll();
      await customStatement('''
        CREATE UNIQUE INDEX IF NOT EXISTS one_active_session
        ON game_sessions(status)
        WHERE status = '$_activeStatus'
      ''');
    }),
  );

  @override
  Future<GameSessionRecord?> getActiveSession() async {
    final row = await (select(
      gameSessions,
    )..where((table) => table.status.equals(_activeStatus))).getSingleOrNull();
    return row == null ? null : _toRecord(row);
  }

  @override
  Future<GameSessionRecord> createOrReplaceActive({
    required String board,
    required String currentTurn,
    required String difficulty,
    required void Function(GameSessionRecord) validate,
  }) {
    return transaction(() async {
      final active = await getActiveSession();
      final timestamp = _now().millisecondsSinceEpoch;
      if (active != null) {
        validate(active);
        await _updateActive(
          active.id,
          GameSessionsCompanion(
            status: const Value(_abandonedStatus),
            updatedAt: Value(timestamp),
            endedAt: Value(timestamp),
          ),
        );
      }

      final row = await into(gameSessions).insertReturning(
        GameSessionsCompanion.insert(
          board: board,
          currentTurn: currentTurn,
          status: _activeStatus,
          difficulty: difficulty,
          createdAt: timestamp,
          updatedAt: timestamp,
        ),
      );
      final record = _toRecord(row);
      validate(record);
      return record;
    });
  }

  @override
  Future<void> saveSession(GameSessionRecord session) async {
    if (session.status == _abandonedStatus) {
      throw ArgumentError.value(
        session.status,
        'status',
        'Use replacement to abandon a game',
      );
    }
    await _updateActive(
      session.id,
      GameSessionsCompanion(
        board: Value(session.board),
        currentTurn: Value(session.currentTurn),
        status: Value(session.status),
        difficulty: Value(session.difficulty),
        createdAt: Value(session.createdAt),
        updatedAt: Value(session.updatedAt),
        endedAt: Value(session.endedAt),
      ),
    );
  }

  Future<void> _updateActive(int id, GameSessionsCompanion changes) async {
    final count =
        await (update(gameSessions)..where(
              (table) =>
                  table.id.equals(id) & table.status.equals(_activeStatus),
            ))
            .write(changes);
    if (count != 1) {
      throw StateError('Session $id is no longer active');
    }
  }

  @override
  Stream<List<GameSessionRecord>> watchHistory() {
    final query = select(gameSessions)
      ..where((table) => table.status.isIn(_endedStatuses))
      ..orderBy([
        (table) => OrderingTerm.desc(table.endedAt),
        (table) => OrderingTerm.desc(table.id),
      ]);
    return query.watch().map((rows) => List.unmodifiable(rows.map(_toRecord)));
  }

  static GameSessionRecord _toRecord(GameSessionRow row) => GameSessionRecord(
    id: row.id,
    board: row.board,
    currentTurn: row.currentTurn,
    status: row.status,
    difficulty: row.difficulty,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
    endedAt: row.endedAt,
  );
}
