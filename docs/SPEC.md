# Technical Specification — Tick Tack Toe

**Status:** Owner-confirmed baseline / v1.1 — implementation and verification pending  
**Product requirements:** [PRD.md](PRD.md)  
**Engineering conventions:** [AGENTS.md](../AGENTS.md)

**Source:** Fitlisten technical assignment, sections 1–6; owner decisions in PRD

This is a living specification, not proof of completed work. Implement in small slices and keep tests linked to acceptance criteria. Do not add code merely to match an example name; preserve the behavior and boundaries, and record any approved deviation. All paths refer to the existing Flutter repository root.

## 1. Architecture and dependencies

Use MVVM for the `tic_tac_toe` feature. `view/` renders state and sends intents to the ViewModels in `bloc/`. `model/` holds immutable game values, pure Dart gameplay logic and the feature repository. `GameRepositoryImpl` depends on `PersistanceService` in `lib/core/database/` and maps typed storage records to game values. `DriftPersistanceService` lives in `lib/core/database/impl/` and owns queries, transactions and mappings from Drift rows to typed records. The get_it composition root registers the repository and service as separate instances under their abstract types. To replace Drift, implement `PersistanceService` and select the new backend in the composition root. See [the architecture guide](architecture.md) for the directory layout, dependency rules and lifetimes.

| Decision | Reason / rejected alternative |
|---|---|
| Flutter + Material 3 | Required Flutter; SDK controls and theme instead of a design-system framework |
| GameBloc + `bloc_concurrency` | One droppable event bucket serializes asynchronous gameplay actions by dropping overlaps, consistent with original guide; no manual Cubit lock |
| HistoryCubit | Simple reactive read-only state; only one subscription at a time |
| Drift + SQLite | Typed local queries, transactions, constraints and reactive history; no generic DAO wrapper |
| `get_it` + constructor injection | Owner's choice; explicit testable dependencies; no lookup inside classes |
| `go_router` | Clear named routes, existing guide convention; no complex shell/deep link handling |
| Strategy + small factory | Owner's choice; real variability in NPC behavior, easy test injection |
| Pure Dart engine, immutable board | Rules can be tested without Flutter or database; no use-case layer |
| Repository-only ViewModel dependency | The feature repository coordinates moves with the engine, opponent factory, clock and storage. The ViewModels manage UI state and recovery. |
| Local search rather than ML | Known rules and small search space; simpler, deterministic and offline |

Use stable compatible package versions based on the actual installed Flutter/Dart SDK. Intended runtime packages: `flutter_bloc`, `bloc_concurrency`, `get_it`, `go_router`, `drift`, and the compatible local database-opening packages required by the chosen Drift setup; `equatable` for value/state equality. Dev dependencies: `drift_dev`, `build_runner`, `flutter_test`, `integration_test` (SDK), and `bloc_test` if useful. Prefer SDK/local fakes; no extra dependency solely for random selection, logging or IDs. Inspect package platform setup and pin resolved versions via lockfile. Do not change existing package IDs or native SDK settings without owner approval.

## 2. Domain model and game rules (R02–R04, R16–R17, R20–R21)

Use enums `Player { human, computer }`, `Difficulty { easy, medium, hard }`, and `GameStatus { inProgress, humanWon, computerWon, draw, abandoned }`. Display X/O separately from enum storage. A `Board` value object contains exactly nine immutable nullable player cells, indexed row-major:

```text
0 | 1 | 2
3 | 4 | 5
6 | 7 | 8
```

Board exposes `availableMoves`, `winner`, `winningLine`, `isFull` and `place(index, player)` (returns a new board; rejects out-of-range or occupied cells). It evaluates these eight constant lines: 012, 345, 678, 036, 147, 258, 048, 246. A full board can still be a win; check victory before draw. Do not enforce actual turn ordering in Board.place: hypothetical simulations need to evaluate either player's mark. Engine enforces real gameplay rules. If multiple winning lines exist, choose the first in the fixed order for display.

`GameSession` is immutable: `id` (int assigned by SQLite), `board`, `currentTurn` (Player), `status`, `difficulty`, `createdAt`, `updatedAt`, nullable `endedAt`. Use UTC in domain/storage; display local time. A win/loss/draw session's `currentTurn` remains the last mover; an abandoned session retains its pending turn from the active snapshot. Ignore turn for all ended sessions. Winning line is derived from board, not persisted. A new session has empty board, human turn, inProgress, selected difficulty, creation/update timestamps equal and null end timestamp.

### Engine contract

```dart
// Illustrative API; implement actual constructors and return types consistently.
GameSession applyMove(GameSession session, int index, Player player, {
  required DateTime now,
});
```

`GameEngine.applyMove` rejects terminal games, wrong actor, out-of-range indexes and occupied cells (e.g., `StateError` / `ArgumentError`). The controller prevalidates UI intents so expected invalid input is a no-op, not a user-facing exception. A valid move places the mark on a fresh board, checks winner then draw, updates timestamps and returns the next session. If won/lost/drawn, set status and end timestamp; otherwise toggle turn. The original session/board stays unchanged. Abandonment is not a gameplay outcome and is never produced by applyMove; it is an explicit repository transition during replacement. No side effects, randomness or I/O inside the engine. Provide `now` explicitly for deterministic tests. The repository creates the initial session using `Board.empty()` and the initial-state rules above; no duplicate board implementation.

### Domain invariants

- The board has exactly nine cells and only legal marks. With human first, X count equals O count or exceeds it by one. In-progress games contain no winning line and at least one empty cell; equal counts imply human turn, otherwise NPC turn.
- Win/loss/draw status matches the actual board result; human win requires one extra X, computer win requires equal counts, draw requires full board and no winner. No simultaneous winners. For these outcomes turn is the last mover. An abandoned session keeps the exact prior active board, difficulty, creation time and pending turn: no winning line, at least one empty cell, normal active turn/count rules (including an empty board). It has no winner and is not a draw. End timestamp is present iff status is not inProgress. Created/updated/ended timestamps are coherent for normal clock operation; do not make a changed device clock invalidate a valid game.
- No writes or moves to any ended session, including abandoned sessions; starting a different session never modifies an ended row. No mutable board collection leaks to callers. Validate decoded session structure/status before using it; on malformed data report a recoverable read error rather than silently deleting or fabricating progress. No need for a second exhaustive historical reachability validator.

## 3. Opponent Strategy (R16, R17)

```dart
abstract interface class OpponentStrategy {
  int selectMove(GameSession session);
}
```

Precondition: session is in progress, computer turn and at least one legal move exists. All strategies reject invalid preconditions consistently; they only return a legal index and never mutate or persist state. Use a shared small precondition helper only if it reduces real duplication. `OpponentFactory` returns the configured strategy for `session.difficulty` (simple exhaustive switch). It may accept three injected strategy implementations so tests can supply deterministic fakes. Do not use `get_it` within the factory or strategy. Register factory/strategies in the composition root; no need to expose three strategies in the locator by name.

| Implementation | Algorithm |
|---|---|
| `RandomStrategy` | Get available cells, choose uniform random index via injected `Random`. |
| `TacticalStrategy` | Simulate each legal cell with O; first immediate winning move wins. Otherwise simulate X to find an immediate threat and block first threat. Otherwise center (4), then uniformly random available corner (0,2,6,8), otherwise random available cell. Stable ordering for immediate wins/blocks; multiple simultaneous threats may be unavoidable. |
| `MinimaxStrategy` | For each legal O candidate, simulate it and recursively evaluate X replies and O responses to terminal states. O maximizes, X minimizes. Choose highest score, stable lowest index on ties. |

Minimax pseudocode (scores from computer perspective):

```text
selectMove(board):
  for cell in legal cells in ascending order:
    score[cell] = minimax(board.place(cell, O), X, depth=0)
  return first cell with maximum score

minimax(board, turn, depth):
  if winner == O: return 10 - depth
  if winner == X: return depth - 10
  if board full: return 0
  scores = for each legal cell:
    minimax(board.place(cell, turn), other(turn), depth + 1)
  return max(scores) if turn == O else min(scores)
```

Depth rewards faster wins and slower losses without preferring a loss over a draw. Full recursion is adequate for 3×3. No training, external model, caching, pruning or isolate in baseline; profile in release/profile mode on device if necessary. Always pass the selected cell through the real engine before saving. Test Hard exhaustively from an empty board against all possible legal human sequences, stopping at terminal states; it must never lose. Use seeded Random or a fake to test Easy/Medium without flaky probability assertions.

## 4. Local persistence (R05–R07, R10, R20)

Drift database schema version 1, one `game_sessions` table. Use SQLite auto-increment identity so no UUID dependency is required.

| Field | Storage | Constraint / meaning |
|---|---|---|
| `id` | INTEGER | Primary key, auto-increment |
| `board` | TEXT | Not null, exactly 9 characters from `X`, `O`, `.` (empty) |
| `current_turn` | TEXT | Not null; stable `human` / `computer` |
| `status` | TEXT | Not null; stable `inProgress` / `humanWon` / `computerWon` / `draw` / `abandoned` |
| `difficulty` | TEXT | Not null; stable `easy` / `medium` / `hard` |
| `created_at` | INTEGER | Not null, UTC epoch milliseconds |
| `updated_at` | INTEGER | Not null, UTC epoch milliseconds |
| `ended_at` | INTEGER | Null iff active session; otherwise time of win, loss, draw or abandonment; UTC epoch milliseconds |

Define explicit stable text encoding (not enum ordinal). Use appropriate SQL checks for enum values, board length/characters and end timestamp nullability, plus domain validation on reads. Use an explicit partial unique index in the initial migration after table creation:

```sql
CREATE UNIQUE INDEX one_active_session
ON game_sessions(status)
WHERE status = 'inProgress';
```

The indexed value is identical for all active rows, enforcing at most one. Ensure the same table/index setup in in-memory tests and real files. No second history table or move log. History query filters the four ended statuses (humanWon, computerWon, draw, abandoned), excludes inProgress, and sorts by `ended_at DESC, id DESC`. Map board strings and timestamps inside data layer, not domain/UI. Store the database in an app-owned persistent directory (not temp/cache); use Drift's supported native opening method compatible with SDK. Do not perform destructive migrations or silently reset data. Close database at teardown. Commit generated Dart source; record regeneration command.

### Repository contract

The feature repository encodes and validates game values. The backend checks the repository's record validator inside the archive-and-replace transaction so a malformed prior or replacement record rolls back the operation.

```dart
abstract interface class GameRepository {
  Future<GameSession?> getActiveSession();
  Future<GameSession> createOrReplaceActive(Difficulty difficulty);
  Future<GameSession> playHumanMove(GameSession session, int index);
  Future<GameSession> playOpponentMove(GameSession session);
  Future<void> saveSession(GameSession session);
  Stream<List<GameSession>> watchHistory();
}
```

- `getActiveSession`: returns null only when none exists; decode and validate the stored row, propagate real failures.
- `createOrReplaceActive`: in one transaction, update the active row if present to `abandoned`, set `updated_at` and `ended_at` to the same current UTC timestamp, preserve ID/board/turn/difficulty/created_at, then insert a fresh initial row with requested difficulty and return its assigned session. Archive before insertion to satisfy the partial unique index. Failed update/insertion rolls back the entire operation, leaving the old game active with no abandoned history entry. Previously ended rows are untouched. UI obtains confirmation before sending this intent when a game is unfinished. This applies equally to Home New game and Game Restart, even for an empty active board. No separate abandon API or history insert.
- `playHumanMove` and `playOpponentMove`: use the engine and injected clock, save one move, and return its committed snapshot. The opponent operation also waits for the configured delay and selects the strategy by session difficulty. Propagate failures to the controller.
- `saveSession`: update existing row by ID only while its stored status is `inProgress`, require exactly one affected row, propagate failure otherwise. Never insert/upsert a stale ID or update an already ended row. Reject abandoned snapshots in saveSession; only createOrReplaceActive may archive a session. Each successful move (including terminal move) writes its full snapshot. Completion is the same update; no second history insert. In production, the single app-scoped game controller initiates session writes through the repository.
- `watchHistory`: emit latest ordered immutable list of completed and abandoned sessions; errors propagate to HistoryCubit, which can resubscribe on retry. History subscribes once per mounted page; release subscription when disposed.

A full session write is atomic. Do not rely on app lifecycle events for persistence. After a database write succeeds the committed state is the source of truth; if the process dies before UI emits, startup loads what actually committed. If a write throws, surface the error and preserve last known committed state. In an ambiguous commit outcome, reload persisted state before allowing another write; do not blindly replay a move. No synchronous file I/O on the UI thread during interaction.

## 5. Gameplay orchestration and concurrency (R02–R06, R10, R17, R20–R21)

Use `GameBloc` with one sealed `GameEvent` family (`GameInitialized`, `NewGameRequested(difficulty)`, `RestartRequested`, `HumanMoveRequested(index)`, `GameRetryRequested`). Register **one** `on<GameEvent>` with `droppable()` and dispatch by event type inside it. Do not register each subtype separately: each would have its own transformer bucket and could overlap writes. Await all operations and emit busy synchronously at handler start where appropriate. `droppable()` discards overlapping intents instead of replaying stale taps later. New/restart controls and board taps are disabled while busy; do not support interruption/cancellation of writes. Treat retry and initialize as guarded intents, not separate concurrency buckets.

`GameState` holds `session?` (last committed snapshot), operation status (initial/loading/ready/busy/failure or equivalent), optional safe error message, and enough information to distinguish initialization failure vs a recoverable gameplay failure. The state is not persisted. Home selection is local UI state; session difficulty is domain data. Keep one GameBloc alive above router via `BlocProvider` and initialize once. Never create a controller on each route/build. Use app-level wiring for DI, factories for controllers; close via provider. `HistoryCubit` is route-scoped and observes the same repository, not GameBloc.

### Required flows

**Initialize / restore:** Always launch to Home (never auto-navigate to Game). Emit loading; load active row. If none, emit ready with null session. If human turn, emit ready with loaded session. If NPC turn, keep loaded snapshot, resolve one NPC turn and save before returning ready. If recovery completes the game, retain terminal snapshot in memory and record history; Home shows a concise result message and History link. Show Continue only for a restored in-progress game; no phantom Continue for any ended game. If initialization read fails, show retry and prohibit starting a replacement until a successful read establishes whether there is an active game.

**Start / restart:** Require ready state (or terminal in-memory snapshot). Views request confirmation for abandoning active games before dispatch, explaining that the old game will appear in History as Abandoned. Cancel does not dispatch or mutate anything. New game uses selected difficulty; restart uses current session difficulty. Await `createOrReplaceActive`; only then emit new committed session and navigate to game if needed. A successful replacement archives the previous active session exactly once and creates a new active session. A rolled-back replacement retains the prior active session and creates no abandoned history entry; do not navigate or show a fresh empty board as committed on failure. All previously ended games remain in history.

**Human turn:** Validate session exists, in progress, human turn and legal index. Reject invalid intent without writing or changing state. Emit busy and await `playHumanMove`, which applies the engine with the human actor and saves the candidate. If terminal, emit the committed snapshot as ready. Otherwise, expose it as busy and resolve the NPC turn in the same awaited handler. Keep inputs disabled across both saves.

**NPC turn:** Expose the committed board while busy and await `playOpponentMove`. The repository waits for the delay in `lib/core/constants/game_settings.dart` (500 ms), selects the strategy from persisted difficulty, passes the proposed index to the engine with the computer actor, and saves the snapshot. The controller emits ready after the save. Never invoke NPC after a human terminal result. On startup/retry run only when saved session is in progress and currentTurn is computer.

**Failure / retry:** On human save failure, retain last committed board, show friendly error; after reloading authoritative active state, allow human to select again if still human turn. On NPC save/strategy failure after committed human move, preserve that human move, show error and offer Retry; reload and resume pending NPC move once. If start/restart failed, reload the authoritative active session before accepting another intent. If the transaction rolled back, retain the prior active session; if it committed despite an ambiguous error, use the newly persisted session and leave the archived row untouched. Do not automatically replay replacement; ask for confirmation again before any new replacement. For failures during writes, keep mutations disabled until reconciliation succeeds; a failed reconciliation stays in error with Retry. If reconciliation finds no active row, use known completed snapshot if verified, otherwise return to Home with History available (do not invent active state). No hidden retries, loss of committed progress or duplicate history. On history error, preserve last list if present and show retry; no misleading empty state.

**Navigation/lifecycle:** Home -> Game/History; Back -> Home. Leaving Game does not abandon, delete or reset session. App close/background/termination is not abandonment. A busy action may finish safely with app-level Bloc still alive; only initiate navigation on a successful start requested from the still-mounted initiating view, not on background restoration or rebuild. Guard router entry to Game when no current session: redirect/show Home without auto-creating a game. OS termination requires no final save callback. Reopen from DB. On app/controller disposal do not emit after close; await/cancel subscriptions and ensure database is not torn down while a handler is using it.

## 6. UI implementation (R08–R10, R14, R16, R18, R20–R21)

PRD is authoritative for screen behavior and style. Centralize theme and spacing; use a single dark-only Material 3 theme independent of system settings (`ThemeMode.dark`), system fonts, a responsive square grid and coherent accent colors. Do not add a custom responsive framework. Use English-only LTR UI and English date formatting; show the exact title Tick Tack Toe in Home and app display name on both platforms without renaming package IDs. Home offers all three difficulty options with selected semantics, Continue if active, New game and History. Game shows nine cells, human/computer indicators, difficulty, current turn or result, and restart action. History lists result or Abandoned/difficulty/local end time, with a distinct neutral Abandoned label (not a loss/draw), plus empty and error/retry states. No network image assets.

Reusable focused widgets: `GameBoard` (renders immutable board and winning line, accepts enabled and onCellTap), `GameCell` (mark, semantics, selected/winning/disabled rendering), `DifficultySelector` (selected enum, callback), `GameStatusIndicator` (turn/result and player marks), `HistoryTile` (ended session, including Abandoned). Use common error/empty presentation only if actually reused. Stable widget keys (`cell_0` … `cell_8`, `new_game`, `continue_game`, `restart_game`, `history`, `difficulty_easy` etc.) for tests, not visible labels. Keep dialogs, routing and snackbars in presentation; no domain access to BuildContext. Support SafeArea, appropriate touch targets (~48 logical px where feasible), accessible turn/result text, meaningful screen-reader labels and larger text without clipping. Use LayoutBuilder/constraints and AspectRatio rather than global scaling. Test small and typical phones plus a larger layout; no need for separate tablet UX. Animations may be minimal and must never gate persistence or move processing.

## 7. Acceptance criteria and verification matrix

Every R-ID in PRD is traceable below. All checkboxes begin unchecked; check only after actual verification. `Unit` = pure Dart; `Bloc` = controller/fakes; `DB` = Drift test with real SQLite; `Widget` = widget tests; `E2E` = integration_test on device; `Manual` = actual run/review.

| AC | PRD | Given / When / Then | Evidence |
|---|---|---|---|
| AC01 | R01 | Installed on Android/iOS, airplane mode on, cold start -> new game, play, restart and history work with no external services | Manual on both |
| AC02 | R02,R16 | No active game, select each difficulty and start -> new ID, nine empty cells, X first, selected difficulty visible and saved | Bloc, DB, Widget |
| AC03 | R02,R05,R20 | Active game, cancel New game/Restart confirmation -> old ID/board unchanged and no archive; confirm -> old session archived once as Abandoned, new ID/empty board, selected difficulty for New or same difficulty for Restart | Widget, DB, Bloc |
| AC04 | R02,R07 | Completed game, play again/restart -> new ID, previous completed row preserved | Bloc, DB |
| AC05 | R03 | Human legal tap -> X saved, then for a nonterminal move keep inputs disabled and wait 500 ms before calculating O, save O, and return to the human turn. Rapid taps/overlapping new or restart while busy -> no extra/stale mutation | Unit, Bloc with controlled Futures, Widget, E2E |
| AC06 | R03,R10,R20 | Occupied/out-of-range/wrong-turn or any ended-session move (including abandoned) -> rejected, unchanged original board, no invalid persistence | Unit, Bloc |
| AC07 | R04 | Each of eight lines for both players; full draw; full board with win -> correct result, victory before draw, no extra NPC after terminal human move | Unit, Bloc, Widget |
| AC08 | R05 | Persist each accepted move; try inserting two active rows -> DB rejects; replacement transaction failure -> prior active row retained and no abandoned history row | DB, Bloc |
| AC09 | R06,R16,R21 | Close after saved human/NPC turns, reopen -> Home with Continue, same active ID, board, difficulty; pending O turn is resolved once; no spurious extra X or abandoned row | DB, Bloc, device manual termination |
| AC10 | R07,R20 | Complete win/loss/draw and abandon via Restart or New game -> one history row per ended session, newest end time first, no active row; Abandoned distinct from outcomes | DB, Widget, E2E |
| AC11 | R08 | Home -> Game/History -> Back; progress unchanged; invalid direct Game route without session -> safe Home | Widget, E2E |
| AC12 | R09,R17 | Review source for MVVM boundaries, pure game model, feature repository and replaceable core database, constructor injection/get_it at the composition root, reusable UI and correct strategy factory | Code review |
| AC13 | R10 | Initialization read, human save, NPC save and replacement failures -> actionable error, no false committed move, reconciliation/retry succeeds without losing prior saved state | Bloc, DB, Widget |
| AC14 | R10,R07 | History empty vs failure are distinct; retry re-subscribes, no leaks on close; invalid stored board reports failure | DB, Cubit, Widget |
| AC15 | R11 | Real integration_test starts new game, plays deterministic legal NPC responses, reaches result, navigates to history, asserts exactly one matching result | E2E |
| AC16 | R12 | Both automated scripts run from clean checkout with documented prerequisites and produce expected Android APK and iOS simulator build | Actual script logs / artifacts |
| AC17 | R13 | GitHub repo has complete source, lockfile, generated Drift source, docs, scripts and real incremental meaningful history | Git/repo review |
| AC18 | R14,R18,R21 | On small/normal/large screens, text scale raised, board usable, no overflow, clear contrast/status/labels, consistent visual language | Widget, Manual |
| AC19 | R15 | README includes setup, run, scripts, test commands, architecture and decisions; explicitly lists incomplete requirements and reasons or states none if verified | Review |
| AC20 | R16,R17 | Easy always legal; Medium wins/blocks/prioritizes as defined; Hard exhaustively never loses from empty board; factory chooses all three; stored difficulty restores | Unit, Bloc, DB |
| AC21 | R19 | Optional 2–3 minute demo shows gameplay, difficulty, restart, restoration and history if produced | Manual, optional |
| AC22 | R20 | Abandon an empty or partially played session via both replacement paths -> original ID, board, turn, difficulty and creation time preserved, end time populated, exactly one new active game; cannot resume archived ID; terminal history unchanged | DB, Bloc, Widget |
| AC23 | R21 | Device in light mode or non-English locale -> Tick Tack Toe display name, English LTR UI/date formatting and dark theme; cold launch starts Home; new game begins with human X | Widget, Manual on both |

### Test design details

- Domain: table-driven win lines and draw examples; immutable board; illegal move types and terminal guard including abandoned; strategies reject bad preconditions; seeded/fake random; exhaustive Hard traversal that branches all possible human moves, applies actual production Hard response, fails on any human victory. Include an immediate winning move and unavoidable loss test for score policy.
- Controller: fake repository records writes and uses completers to hold human/NPC saves and test dropped cross-event actions. Verify no extra write after terminal move, committed snapshots survive errors, recovery passes the saved session to the opponent operation, and retry doesn't replay the human move. Verify the configured delay and stored-difficulty strategy selection through the real repository. History test covers initial emission, new completion, abandonment, failure and retry/cancel. Test cancellation, both replacement paths and ambiguous replacement recovery without duplicate archives.
- Database: Drift in-memory SQLite for schema/invariants and transactional tests; inject an actual write failure (e.g. test trigger aborting insert) to verify replacement rollback (old row remains active; no new row or archive). Test archived board/turn/identity preservation, empty-session abandonment, stale save rejection, sorted mixed history, and no archive during ordinary restoration. Use temporary file database close/reopen to verify persistence across database instances; not a substitute for actual process-kill test. Validate decoding and unique index setup. No mock DB for DB constraints.
- Widget: selector states, occupied cell disabled, result/winning line, confirmation and cancellation, Abandoned label and mixed history, English dark UI under a light/non-English device configuration, errors and empty history, small/large constraints and semantics. Use stable keys, deterministic providers; no fixed sleeps.
- E2E: use production app/router/controllers/Drift repository with an isolated temporary file or test database path and deterministic strategy injected via composition root. Example: select Easy, human plays 0, 1, 2; fake O plays 3, 4. Wait for committed turn after each tap; assert You won, no additional O, navigate to History and assert exactly one Victory/You won row with Easy. Add a second E2E scenario: start a game, play a turn, confirm Restart, assert new empty board and exactly one Abandoned history entry; active replacement is absent from history. Reopen database or reinitialize app for persistence check as additional test if feasible. Run on emulator/simulator; document that deterministic NPC is a test seam and normal strategy algorithms are separately unit-tested. Manual real process-kill tests on both platforms cover after committed move and, if reproducible, pending NPC turn; deterministic controller/DB tests verify pending-turn recovery regardless.

## 8. Build, tooling and README (R11–R15)

Keep executable shell scripts simple, fail fast (`set -euo pipefail`), change to project root relative to script, resolve dependencies, regenerate Drift, then build. Do not require production signing for simulator. Suggested commands inside scripts:

```bash
# scripts/build_android.sh
flutter pub get
dart run build_runner build
flutter build apk --release

# scripts/build_ios.sh (macOS with Xcode)
flutter pub get
dart run build_runner build
flutter build ios --simulator --debug
```

Add bash shebang and project-root `cd` in real files; document `bash scripts/build_android.sh` and `bash scripts/build_ios.sh` (Windows users need compatible bash/Android toolchain; iOS still requires macOS). Android release signing configuration must be checked in the actual project; use documented local debug signing if template permits, or a documented debug APK if release signing unavailable and clearly disclose the build type. Do not include keystores/secrets. Confirm output locations in README (normally `build/app/outputs/flutter-apk/app-release.apk` and `build/ios/iphonesimulator/Runner.app`; verify with actual scripts). Do not quietly change native config to hide failures.

Quality gate from repo root:

```bash
flutter pub get
dart run build_runner build
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
flutter devices
flutter test integration_test/game_flow_test.dart -d <device-id>
```

Record actual Flutter/Dart and platform toolchain versions in README. Include prerequisites (Android SDK/JDK, Xcode and any required native dependencies), setup/run instructions, builds, testing, architecture diagram or concise dependency description, decisions/trade-offs (Bloc single bucket, Drift partial index, save-per-move, DI, Strategy/Minimax), known limitations and incomplete requirements with reasons. Include screenshots if useful; optional demo. CI (format/analyze/unit tests, optionally native builds) is nice-to-have, not a blocker. Keep build artifacts out of Git. Commit source, lockfile, generated Drift Dart, scripts, tests and docs.

## 9. Implementation sequence — small vertical slices

All items pending until implemented and verified. Five-day schedule is a planning guide, not an instruction to defer builds or testing.

| Slice | Work | Exit criteria / linked AC | Target |
|---|---|---|---|
| S0 | Inspect existing project, confirm SDK and native toolchains, commit docs and minimal dependencies, verify baseline builds early | Baseline analyze/build results recorded; no project recreation | Day 1 |
| S1 | Immutable board/session, engine, three strategies and factory; domain tests | AC06, AC07 domain, AC20 domain | Day 1 |
| S2 | Drift schema, repository, transaction/restore/history tests, get_it wiring | AC08, AC09 DB, AC10 DB, AC14 DB, AC22 DB | Day 2 |
| S3 | GameBloc + HistoryCubit, recovery and concurrency tests; basic Home/Game/History navigation vertical flow | AC02–AC07 controller, AC09, AC11, AC13–AC14, AC20, AC22 controller | Day 2–3 |
| S4 | Theme, reusable game widgets, selector, responsive/error/empty states and polish | AC02–AC03 UI, AC07 UI, AC10 UI, AC14 UI, AC18, AC22 UI, AC23 | Day 3 |
| S5 | Real E2E test, offline/kill/reopen checks, build scripts, Android/iOS builds | AC01, AC09 manual, AC15–AC16 | Day 4 |
| S6 | Review against all ACs, remove unnecessary code, README, final GitHub submission, optional demo | AC12, AC17, AC19; remaining gaps disclosed | Day 5 |

Each slice should be a real incremental commit or a small series of coherent commits. Examples: `docs: define product requirements and technical spec`, `feat(game): implement board rules and opponent strategies`, `feat(storage): persist and restore game sessions`, `test(game): verify asynchronous turn recovery`, `feat(ui): add difficulty selector and game history`, `test(e2e): cover complete game and history`, `chore(build): automate Android and iOS builds`, `docs: document setup and technical decisions`. Do not generate fake commits after development.

## 10. Submission checklist and review readiness

- [ ] All mandatory PRD requirements and owner-requested difficulty/Strategy/DI/Drift behavior verified; AC results recorded (pass/fail/not run and evidence).
- [ ] Real Android and iOS build scripts executed; verify outputs and run on supported devices/simulators. Any missing toolchain/build is explicitly incomplete.
- [ ] At least one E2E test executed; domain, controller and database tests pass; `flutter analyze` clean, formatting clean.
- [ ] Manual offline and force-stop/reopen behavior verified; no duplicate history, no lost committed moves.
- [ ] UI visually reviewed, including restart confirmation, empty history, retry and accessibility.
- [ ] GitHub source/commit history and README complete; no secrets, build artifacts or unused infrastructure.
- [ ] Owner can explain engine immutability, Minimax recursion, why single event bucket matters, save-before-emit, partial unique index, transaction rollback and test seams; can modify a strategy or debug a failed restore.
- [ ] Incomplete requirements documented with reasons; optional demo only if time permits.

### Change control

When a new behavior is requested, update PRD and affected ACs in SPEC first (or in the same approved change), then tests and code. If a defect violates the existing spec, fix code/tests without redefining requirements. Keep architecture decisions and acceptance criteria aligned; no additional planning framework or mandatory per-task spec file. Confirmed product decisions are listed in PRD; do not let an agent independently choose conflicting defaults. Actual app package name, dependency versions and native build capabilities are unverified until inspecting the existing project.
