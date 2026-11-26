# AGENTS.md — Tick Tack Toe

## Project and source of truth

An existing Flutter project for the Fitlisten mobile developer technical assignment: Tick Tack Toe, an offline Tic-Tac-Toe game against an NPC on Android and iOS. The submission deadline is five calendar days. The owner must be able to explain and modify all code in a follow-up technical review.

- Read `docs/PRD.md` for product scope and requirements, then `docs/SPEC.md` for behavior, acceptance criteria, architecture decisions and the implementation sequence. Paths in these documents are relative to the repository root.
- The assignment and explicit owner decisions define scope. The PRD defines what to build; the SPEC defines how and how to verify it; this file defines engineering conventions. Resolve conflicts with the owner before changing behavior; never silently relax acceptance criteria.
- **Simplicity is the highest engineering priority.** Prefer readable, direct code over speculative extensibility. Do not add layers, dependencies, design patterns, configuration or features without a concrete current requirement.
- Inspect the existing project (`pubspec.yaml`, SDK constraints, platform files, Git status) before editing. Set the user-facing display name to Tick Tack Toe on Android/iOS and in the app; preserve the existing Dart package name, package IDs and other platform configuration unless explicitly approved. Do not recreate the Flutter project.

## Spec-driven workflow

1. Read the relevant requirement and acceptance criteria; inspect the code and existing tests.
2. Identify the smallest coherent change and the requirement IDs it addresses. Ask the owner about material ambiguity, changes to scope or conflicting requirements; do not invent new product behavior. Minor implementation choices can be documented without a separate approval round.
3. For behavior changes, write or update focused tests first where practical; implement the smallest passing solution. Keep tests meaningful, deterministic and independent of execution order.
4. Format, analyze and run relevant tests. Run the full suite before declaring a milestone complete. Verify native builds when applicable. Report commands actually run and any failures or unavailable tooling; never claim unexecuted checks passed.
5. Review the diff for unnecessary abstractions, race conditions, offline behavior, UI consistency and alignment with the spec. Update documentation if an approved decision changes. Mark checklist items complete only when evidence exists.
6. Present a concise summary, tests/results, limitations and remaining work. Make real incremental Git commits when authorized; never rewrite history, commit secrets, push, or fabricate historical commits. Use messages such as `feat(game): implement move validation` or `test(storage): verify session restoration`.

## Stack and commands

Use Flutter/Dart, Material 3, `flutter_bloc`, `bloc_concurrency`, `get_it`, `go_router`, Drift/SQLite and `equatable` for immutable value/state equality where useful. Use the SDK integration test package and `bloc_test` as needed. Prefer hand-written fakes to a mocking dependency. Drift's generator and its compatible local database-opening dependencies are justified; no other code generation by default.

From repository root (after the relevant dependencies/files exist):

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
dart format lib test integration_test
flutter analyze
flutter test
flutter test integration_test/game_flow_test.dart -d <device-id>
bash scripts/build_android.sh
bash scripts/build_ios.sh
```

The integration test needs an Android/iOS device or simulator. iOS building needs macOS and Xcode. `flutter analyze` must pass without issues before submission. Read current package setup instructions; select versions compatible with the installed Flutter SDK, commit `pubspec.lock`, and do not silently raise platform minimums. No network runtime, environment flavors, auth, analytics, push, remote logging, backend or remote fonts.

## Project layout

Create directories only when their first real file is needed. The three screens are one cohesive feature, not three independent features.

```text
lib/
  main.dart
  app.dart
  core/
    database/app_database.dart       # Drift database, schema, migrations
    di/service_locator.dart          # composition root
    routes/routes.dart
    routes/router.dart
    theme/app_theme.dart
    theme/app_spacing.dart
    widgets/                         # genuinely app-wide UI, if needed
  features/tic_tac_toe/
    domain/
      models/                        # board, player, difficulty, game session/status
      game_engine.dart
      opponent/                      # strategy contract, implementations, factory
      repositories/game_repository.dart
    data/
      tables/game_sessions.dart
      game_repository_impl.dart      # includes simple row/domain mapping
    presentation/
      bloc/game_bloc.dart
      bloc/game_event.dart
      bloc/game_state.dart
      cubit/history_cubit.dart
      cubit/history_state.dart
      view/home_page.dart
      view/game_page.dart
      view/history_page.dart
      view/widgets/                  # board, cell, selector, player indicator, etc.
test/                                # mirror relevant lib structure
integration_test/game_flow_test.dart
scripts/build_android.sh
scripts/build_ios.sh
docs/                                # PRD, SPEC and agent instructions
README.md
```

## Architecture

```text
View -> GameBloc / HistoryCubit -> GameRepository (domain contract)
                       |
                       +-> GameEngine / OpponentStrategy (pure Dart)
GameRepositoryImpl -> AppDatabase (Drift / SQLite)
GameRepositoryImpl implements GameRepository
```

- Domain models, game engine, strategy contract and implementations are pure Dart; no Flutter, Bloc, Drift, get_it, navigation or platform APIs. A small concrete `GameEngine` is sufficient; no engine interface just for symmetry.
- Views render state and dispatch intents. Never calculate outcomes, perform SQL, select NPC moves or reach into repositories in widgets. Use `BlocBuilder`/`BlocListener` for rendering and side effects; keep navigation in the view/router.
- State management orchestrates engine, strategy selection and repository calls. The repository owns database access and maps Drift rows to immutable domain models. Do not expose generated Drift rows or raw maps to the UI. No extra DAO, generic base repository, storage interface, use-case layer or DTO mapper class unless a real need emerges.
- Use named required constructor parameters and private dependency fields. Keep fields immutable, protect lists from mutation, use value equality, and make nullable `copyWith` fields clearable if needed. No mandatory JSON methods for pure domain models. Use `part`/`part of` for Bloc/Cubit event and state files, matching the original guide.
- Keep feature-specific components inside the feature. Extract into `core` only if genuinely shared across features or app-level infrastructure. No empty placeholder directories, barrel exports everywhere, or speculative helpers.

## Dependency injection (`get_it`)

All registration lives in `lib/core/di/service_locator.dart`. `main` calls and awaits `ServiceLocator.setup()` once before `runApp`; register in dependency order.

| Dependency | Lifetime |
|---|---|
| `AppDatabase` | One app-scoped singleton/lazy singleton; close on locator teardown |
| `GameRepository` -> `GameRepositoryImpl` | Singleton/lazy singleton |
| `GameEngine`, `OpponentFactory` | Singleton/lazy singleton (stateless or holding injected strategy dependencies) |
| `GameBloc`, `HistoryCubit` | Factory; provider owns disposal |

Register repositories by abstract type. Register the actual Drift database as a concrete type; do not invent an abstraction around it. Build strategies in the composition root/factory using the `OpponentStrategy` contract. Resolve locator dependencies only in the composition root and provider creation/app wiring. Never call `locator<T>()` in domain, repository, Bloc/Cubit or widget business logic. Tests construct objects directly with fakes or an in-memory database; reset locator if used.

Provide one `GameBloc` above the router, initialized once and surviving navigation among home, game and history. `HistoryCubit` is route-scoped, subscribes to repository history, and cancels on close. Do not register Bloc/Cubit singletons; provider scope provides the desired lifetime.

## State and asynchronous work

Use a single immutable `GameState` with initialization/operation status, last committed session and optional error. Use a sealed hierarchy or a small immutable state for history. Keep busy/error flags transient, separate from persisted domain status. Only Bloc/Cubit emits states.

Gameplay mutations can overlap, so use `GameBloc` with **one** `on<GameEvent>` registration and explicit `droppable()` transformer for all gameplay intents (initialize, start, restart, move, retry). Dispatch within that handler using a switch; do not register separate overlapping event buckets. Await all work, including NPC response and database writes. Disable mutation controls while busy; domain/Bloc still validate stale or illegal inputs. Do not queue rapid taps, use timers, fire-and-forget writes or cancel a database operation mid-transaction. The single bucket is intentional: per-event-type transformers do not serialize different event types.

Persist before exposing a move as committed. Keep the most recent committed session if an operation fails; show a concise English error and recover according to SPEC. Log errors and stack traces locally with a simple SDK facility; no custom error framework or telemetry. Never swallow errors or expose raw exception strings in the UI.

## Drift and NPC

Follow the schema, invariant and save/recovery contracts in SPEC. One database, one sessions table, one active session maximum, atomic archive-and-replace and completion updates. Confirmed Restart or New game archives the previous unfinished row as `abandoned`, retaining its identity and board; use a single transaction to create the new active session. History includes ended sessions (wins/losses/draws/abandoned), never the active row. Never delete an unfinished game or treat abandonment as a loss. Use `endedAt`/`ended_at` and `watchHistory()` as specified. Back, app close and restoration do not abandon sessions. Save after each accepted move, including NPC moves. Do not rely on lifecycle callbacks to save. Treat generated files as generated; commit the Drift generated Dart source for reproducibility and regenerate after schema edits.

Use the Strategy pattern for Easy (random legal), Medium (tactical), Hard (full Minimax). Strategy proposes a cell; engine validates/applies it. The factory selects by persisted difficulty. No ML, isolates, artificial thinking delay, alpha-beta pruning or caching unless a measured need is approved. Inject randomness for tests. Keep algorithms easy to explain.

## UI conventions

- Minimal but eye-catching; follow PRD visual direction, not the Waggy Persian design. Use the confirmed display name Tick Tack Toe, a dark-only theme independent of system appearance, and English-only LTR UI (including date formatting). Home opens with Continue for an active game, and human X always starts a new game. Show Abandoned explicitly in history. Centralize typography, color scheme and spacing in theme. Do not hard-code repeated styling in feature widgets; ordinary local layout values are fine.
- Prefer SDK widgets (`Scaffold`, `SegmentedButton`, `Dialog`, `LayoutBuilder`, `SafeArea`, `AspectRatio`) over wrapper services. Use a bounded square board and scrollable content on constrained screens; no whole-screen scaling package. Use `Theme.of(context)` directly or a tiny context extension only if it removes repeated code.
- Extract focused reusable widgets for board/cell, difficulty selector, turn/result indicator, history tile and common empty/error presentation where reused. Widgets take data and callbacks; avoid hidden dependencies and excessive extraction of trivial one-off widgets.
- Support accessible labels, readable contrast, scalable text, adequate touch targets and non-color-only turn/outcome indicators. Animate briefly and subtly; do not tie game correctness to animations.
- Use named route/path constants in `core/routes`; navigation must not create duplicate game controllers. Do not reset a game when a page rebuilds.

## Definition of done

A change is done when the applicable SPEC acceptance criteria pass, tests cover meaningful edge cases, code is formatted and understandable, and any limitation is disclosed. Before submission verify all requirement IDs, real E2E flow, persistence across actual app termination, offline behavior, Android and iOS build scripts, README, and meaningful Git history. Do not expand scope until mandatory work and the three difficulty strategies are complete.
