# Tick Tack Toe architecture

**Status:** Owner approved. The layout includes the planned ViewModels and screens. See [PROGRESS.md](PROGRESS.md) for implementation and verification status.

The target architecture is Model–View–ViewModel (MVVM) with `Bloc` and `Cubit` as ViewModels. Home, Game and History belong to one `tic_tac_toe` feature. The feature owns game rules and screen state. `core` owns app-wide infrastructure, including the local database.

## Directory layout

The tree shows the target layout. Create directories when they have a file to hold.

```text
lib/
├── main.dart
├── app.dart
├── core/
│   ├── constants/game_settings.dart
│   ├── database/
│   │   ├── persistance_service.dart
│   │   ├── game_session_record.dart
│   │   └── impl/
│   │       ├── drift_persistance_service.dart
│   │       ├── drift_persistance_service.g.dart
│   │       └── tables/game_sessions.dart
│   ├── di/service_locator.dart
│   ├── routes/
│   │   ├── routes.dart
│   │   └── router.dart
│   └── theme/
│       ├── app_theme.dart
│       └── app_spacing.dart
└── features/tic_tac_toe/
    ├── bloc/                  # ViewModels, including this feature's Cubit
    │   ├── game_bloc.dart
    │   ├── game_event.dart
    │   ├── game_state.dart
    │   ├── history_cubit.dart
    │   └── history_state.dart
    ├── model/
    │   ├── data/             # Board, GameSession, Player, Difficulty, GameStatus
    │   ├── repository/
    │   │   ├── game_repository.dart
    │   │   └── impl/game_repository_impl.dart
    │   ├── game_engine.dart
    │   └── opponent/         # Strategy contract, implementations and factory
    └── view/
        ├── game_labels.dart
        ├── home/
        │   ├── home_page.dart
        │   └── difficulty_selector.dart
        ├── game/
        │   ├── game_page.dart
        │   ├── game_board.dart
        │   ├── game_cell.dart
        │   └── game_status_indicator.dart
        ├── history/
        │   ├── history_page.dart
        │   └── history_tile.dart
        └── widgets/           # Shared across screens
            ├── replacement_dialog.dart
            └── retry_message.dart
```

Use `bloc/` for a feature that uses Bloc, and `cubit/` for a Cubit-only feature. Keep both controller types in `tic_tac_toe/bloc/` so the feature has three top-level directories. Mirror the relevant structure in `test/`.

## Responsibilities and dependencies

```text
View → GameBloc / HistoryCubit → GameRepository
       GameRepositoryImpl → PersistanceService / GameEngine / OpponentFactory / clock
       DriftPersistanceService implements PersistanceService
```

| Area | Responsibility |
|---|---|
| View | Render ViewModel state, forward user intents and handle navigation, confirmations and other UI effects. Read immutable model values for display. Keep data access and game rules out of widgets. |
| ViewModel | Handle intents, manage subscriptions and recovery, and expose immutable UI state. `GameBloc` and `HistoryCubit` depend on `GameRepository`. |
| Model | `data/` holds immutable game values. `GameEngine` applies the rules, and the opponent strategies propose moves. The repository coordinates engine, opponent and storage operations, and maps storage records to game values. |
| Core | Own app-wide services and infrastructure. Put a service's abstract interface in its own core directory and its implementation in `impl/`. Core services have no feature imports. Feature-to-feature imports are disallowed. App wiring in `core/di` and `core/routes` can assemble features. |

The Waggy reference informs the feature layout, dependency direction, constructor injection and controller conventions. The engine and strategies are independently testable pure Dart components. The repository lets operation failures propagate to the ViewModel, which logs them and publishes actionable UI state.

## Persistence boundary

- `GameRepository` exposes `getActiveSession`, `createOrReplaceActive`, `playHumanMove`, `playOpponentMove`, `saveSession` and `watchHistory`. The two play operations each return a committed snapshot.
- `GameRepositoryImpl` uses an injected `PersistanceService`, `GameEngine`, `OpponentFactory` and clock. It converts between feature values and `GameSessionRecord`, including stable encodings for marks, enums and UTC timestamps. Keep decoded-session validation in the feature model.
- `PersistanceService` defines typed local storage operations and `close()`. `GameSessionRecord` describes the persisted fields using Dart value types. It carries no Drift or feature types. The service no longer inherits `GameRepository`, and the repository and service are separate instances.
- `DriftPersistanceService` owns SQLite opening and closing, schema, constraints, queries, reactive history and transactions. It maps generated Drift rows to the storage record. Keep archive-and-replace as one service operation. Apply the repository's synchronous record validation inside that transaction before modifying a prior snapshot and before returning the replacement, so decode failures still roll back the whole operation.
- Preserve `tick_tack_toe.sqlite`, schema version 1, the one-active-session index, snapshot encodings and history ordering. To select another backend, implement the service contract in `core/database/impl/` and change the composition root. Feature code and the existing backend require no changes.

## Controller behavior and lifetimes

- `GameBloc` uses one `on<GameEvent>` bucket with `droppable()` for initialization, start, restart, moves and retry. Await the full operation, including the NPC response and writes. Emit each move as committed after its save succeeds, retain the last committed state on failures and follow SPEC recovery before accepting further writes.
- Use a single immutable `GameState` to retain the committed session during loading, busy and failure states. Keep event and state files as Dart `part`s of their controllers. `HistoryCubit` owns one repository subscription per History route, closes it on disposal and preserves the last list on an error.
- Keep route names and paths in `core/routes/`. Create and initialize one `GameBloc` above the router so it survives Home, Game and History navigation. Create `HistoryCubit` in the History route provider. Providers own controller disposal.
- Keep all `get_it` registrations in `core/di/service_locator.dart`. `main` awaits setup. Register the core service, engine and opponent factory, then the repository by its interface, and finally the controller factories. Use an app-scoped lazy singleton for the persistence service and repository. Close the database during locator teardown after controllers finish using it. Resolve dependencies in composition and provider wiring. Use named constructor arguments and private dependency fields in consumers.

## Verification

Check MVVM boundaries against AC12 and persistence against AC08–AC10, AC14 and AC22. Exercise the repository through real SQLite, including restore from a schema-v1 file, reactive history and rollback when replacement fails. Verify DI with a substituted backend. See [PRD](PRD.md) and the [SPEC acceptance criteria](SPEC.md#7-acceptance-criteria-and-verification-matrix).
