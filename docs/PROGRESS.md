# PROGRESS.md — Tick Tack Toe

Living implementation tracker and coding-agent handoff. Baseline: PRD/SPEC v1.1.

This file records **what has actually been done, what has been verified, and what to do next**. It is not a new specification. `PRD.md` defines requirements, `SPEC.md` defines behavior and acceptance criteria, and `AGENTS.md` defines engineering conventions. If they conflict with this tracker, follow the approved requirements and correct the tracker; ask the owner about material ambiguities.

## 1. Current checkpoint

| Field | Value |
|---|---|
| Project phase | MVVM model, opponent strategies and core persistence verified |
| Active milestone | S2 — Verified |
| Last updated | 2026-11-26 |
| Last agent | Codex |
| Branch / S2 checkpoint | `main` / `feat(storage): add session persistence and adopt MVVM` |
| Next action | Start S3 with GameBloc tests for pending NPC recovery and overlapping events, then wire HistoryCubit and navigation. |
| Known blockers | iOS build requires macOS and Xcode (B01). Android SDK licenses warning did not block the APK build. |
| Submission readiness | Not ready — implementation and verification pending |

The owner has confirmed v1.1 product decisions. The iOS baseline build remains pending.

## 2. Agent operating protocol

**At the start of every implementation session:**

1. Read `AGENTS.md`, `docs/PRD.md`, `docs/SPEC.md`, `docs/architecture.md` and this file. For Claude Code, also follow `CLAUDE.md`.
2. Inspect `git status --short --branch`, recent commits, and the relevant code/tests. Treat this file as a checkpoint, not proof that the working tree is unchanged. Preserve owner changes and unrelated work; never discard changes to match an old checkpoint.
3. Resume the current milestone or the next unfinished one. Identify the applicable AC IDs and the smallest useful change. Present a short plan for a new milestone or cross-layer change; do not repeat settled decisions or request approval for trivial implementation details.

**During implementation:**

- Work on one coherent vertical slice at a time. Update the milestone to `In progress` when work begins. Keep relevant tests close to the change.
- Prefer simple, explainable solutions. Do not add infrastructure, dependencies, or abstractions merely to satisfy the tracker. Do not expand scope without owner approval.
- If blocked, record the exact issue, affected ACs, attempted resolution, and the next action. Continue independent work only when it does not obscure the blocker.
- Update PRD/SPEC first or in the same approved change if requirements change. Do not weaken acceptance criteria to make a failing implementation pass.

**Before ending a session (including a partial or failed session):**

1. Review the diff; run relevant checks. Run the full automated suite before marking a milestone verified; run device/native checks when applicable.
2. Update the current checkpoint, milestone status, affected AC rows, and verification ledger with actual results. Record exact commands, device/platform where relevant, and concise evidence. If a previous pass is invalidated by a change, revert that row to `Pending` or `Partial` until reverified.
3. Add one short session entry identifying changed areas, remaining work, and a concrete next action. Record the last observed Git commit and whether the changes are uncommitted. Do not fabricate a commit, test result or timestamp. Use real incremental commits only when authorized, as specified in AGENTS.md.
4. Summarize progress and limitations to the owner. Do not silently start the next milestone if approval is required by the current task.

Keep this file in version control with the project. Update it in the same change as the work it describes where practical. Do not introduce scripts, databases, dashboards, or a separate tracking service for this process.

## 3. Milestone tracker

Statuses: `Pending` = not started; `In progress` = work underway; `Partial` = implemented in part or required verification outstanding; `Blocked` = cannot proceed without a specific dependency/decision; `Verified` = exit criteria met with evidence. Optional demo work may be `Skipped` with a reason; mandatory work may not.

The exit criteria below are a short index to SPEC §9, not substitutes for its full requirements. Some ACs span multiple milestones; a milestone may verify its own portion while the overall AC remains Partial.

| Slice | Scope | Linked ACs / exit criteria | Target | Status | Evidence / remaining work |
|---|---|---|---|---|---|
| S0 | Inspect project; SDK/native toolchains, docs, minimal dependencies and early baseline builds | Baseline analyze/build results recorded; existing project preserved | Day 1 | Partial | Branded app shell, clean analysis, widget smoke test and release APK verified. iOS baseline build pending (B01). |
| S1 | Immutable domain, engine, Easy/Medium/Hard strategies and factory; unit tests | AC06, AC07 domain, AC20 domain | Day 1 | Verified | 33 domain tests passed. Formatting, analysis and full suite passed (V04–V06). |
| S2 | Drift schema, feature repository, transactional abandonment, restoration, history and get_it | AC08, AC09 DB, AC10 DB, AC14 DB, AC20 DB, AC22 DB | Day 2 | Verified | 14 SQLite tests passed, including schema-v1 restore and transaction rollback. DI substitution passed. See V03–V06. |
| S3 | GameBloc, HistoryCubit, recovery/concurrency, basic navigation | AC02–AC07 controller, AC09, AC11, AC13–AC14, AC20, AC22 controller | Day 2–3 | Pending | — |
| S4 | Dark theme, reusable widgets, difficulty selector, responsive/error/empty states | AC02–AC03 UI, AC07 UI, AC10 UI, AC14 UI, AC18, AC22 UI, AC23 | Day 3 | Pending | — |
| S5 | E2E, offline/kill/reopen checks, build scripts and both platform builds | AC01, AC09 manual, AC15–AC16 | Day 4 | Pending | — |
| S6 | Final AC review, simplify code, README, GitHub submission, optional demo | AC12, AC17, AC19; disclose remaining gaps | Day 5 | Pending | — |

Target days are a guide from SPEC, not a reason to defer testing or builds. No calendar dates are assumed.

## 4. Acceptance criteria ledger

Source: SPEC §7 (v1.1). See the full criteria and verification matrix there before marking an item as passed. Do not maintain a second copy of the detailed acceptance criteria here.

Statuses: `Not run`, `Partial` (some checks passed; others outstanding), `Pass` (all required checks for this AC passed), `Fail`, `Blocked`, or `Skipped` (AC21 only). Evidence should reference a test path/name, check ID from §5, manual observation or code-review finding. A code implementation alone does not count as Pass.

| AC | PRD IDs | Verification focus | Status | Evidence / gap |
|---|---|---|---|---|
| AC01 | R01 | Offline cold start and gameplay on both platforms | Not run | — |
| AC02 | R02, R16 | New session, all difficulties, X first | Partial | SQLite verifies empty human-first sessions and stored difficulty for all three levels. Bloc and widget checks remain. |
| AC03 | R02, R05, R20 | Cancel/confirm replacement, archive once, correct difficulty | Partial | SQLite verifies a replacement archives the prior row once and saves the requested difficulty. Confirmation and restart checks remain. |
| AC04 | R02, R07 | New game after completion preserves prior result | Partial | SQLite history retains wins, losses and draws after a new game starts. Bloc checks remain. |
| AC05 | R03 | Persisted turns, rapid taps and overlapping actions | Partial | Unit and SQLite tests verify legal turns and per-move persistence. Overlap and E2E checks remain. |
| AC06 | R03, R10, R20 | Reject illegal or terminal-session moves | Partial | `game_engine_test.dart` verifies invalid actors, cells and all ended statuses. Bloc no-write checks remain. |
| AC07 | R04 | All wins, draws, win precedence and no extra NPC move | Partial | `game_engine_test.dart` verifies all eight lines for each player, draw and win precedence. Bloc and widget checks remain. |
| AC08 | R05 | Per-move persistence, unique active row and rollback | Partial | SQLite verifies move snapshots, rejects a second active row, and rolls back an archive when insertion fails. Bloc checks remain. |
| AC09 | R06, R16, R21 | Reopen Home/Continue, restore ID/board/difficulty and pending O | Partial | File reopen restores the same session after either player's committed move. A schema-v1 fixture restores an active Hard game awaiting O. Pending O execution, Home and process termination checks remain. |
| AC10 | R07, R20 | Mixed ended history, sorting, no duplicates or active rows | Partial | SQLite verifies history emissions, four ended statuses, end-time and ID ordering, and active-row exclusion. Widget and E2E checks remain. |
| AC11 | R08 | Navigation, back preserves progress, invalid route fallback | Not run | — |
| AC12 | R09, R17 | MVVM boundaries, get_it, reusable UI and Strategy | Partial | Source review confirms the pure game model and separate core database and feature repository. DI substitution and Strategy tests pass. ViewModels and reusable UI are pending. |
| AC13 | R10 | Read/write/replace failures and safe recovery/retry | Partial | SQLite verifies invalid reads and replacement rollback. Bloc and widget reconciliation checks remain. |
| AC14 | R10, R07 | History empty/error/retry, subscription cleanup, invalid board | Partial | SQLite distinguishes empty history from malformed stored snapshots. Cubit and widget checks remain. |
| AC15 | R11 | Real E2E gameplay to result/history exactly once | Not run | — |
| AC16 | R12 | Actual Android/iOS scripts and artifacts from clean checkout | Not run | — |
| AC17 | R13 | Complete GitHub source, lockfile, generated files and real commits | Not run | — |
| AC18 | R14, R18, R21 | Responsive UI, text scaling, contrast, semantics | Not run | — |
| AC19 | R15 | README instructions, decisions and incomplete requirement disclosure | Not run | — |
| AC20 | R16, R17 | Legal Easy, tactical Medium, exhaustive Hard, factory/restore | Partial | Unit tests cover the three policies, factory selection and exhaustive Hard play. SQLite verifies stored difficulty restoration. Bloc checks remain. |
| AC21 | R19 | Optional 2–3 minute demo | Not run | Optional |
| AC22 | R20 | Atomic abandonment with original data preserved, one new active | Partial | SQLite verifies empty and played snapshots are archived unchanged, ended rows reject writes, and only the replacement is active. Bloc and widget checks remain. |
| AC23 | R21 | Name, English LTR/dates, dark theme, Home launch and X first | Partial | `test/widget_test.dart` verifies the Home title, English LTR and dark Material 3 with a light device and Arabic locale. Android APK label and iOS plist name checked. Dates, first turn and device checks remain. |

## 5. Verification ledger

Update the latest result per check; add a row only when a distinct check is needed. Keep output excerpts short and point to reproducible commands or existing artifacts. A previous pass is not proof of a later revision. `Not run` and `Blocked` are not passes.

| Check | Command / verification | Latest result | Revision, environment and evidence |
|---|---|---|---|
| V01 | `flutter --version` / `flutter doctor -v` / native toolchain inspection | Partial | Windows, Flutter 3.44.8, Dart 3.12.2, Android SDK and build-tools 36.0.0, and Android Studio JDK 21. Android license warning. `flutter emulators` lists `Pixel_8_API_34`. iOS tooling unavailable on this host. |
| V02 | `flutter pub get` | Pass | S2: `flutter pub add drift path_provider get_it dev:drift_dev dev:build_runner` resolved the dependencies and updated the lockfile. |
| V03 | `dart run build_runner build` | Pass | MVVM refactor: verified `lib/core/database/impl/drift_persistance_service.g.dart`. |
| V04 | `dart format --output=none --set-exit-if-changed lib test integration_test` | Partial | MVVM refactor: checked 28 files under `lib test`. `integration_test` is scheduled for S5. |
| V05 | `flutter analyze` | Pass | MVVM refactor: `flutter analyze --no-pub` reported no issues. |
| V06 | `flutter test` (model, Bloc/Cubit, DB, widget suite) | Pass | MVVM refactor: `flutter test --no-pub --reporter expanded` passed all 49 current tests (33 model, 14 SQLite, one DI, one Home widget). Controller tests are scheduled for S3. |
| V07 | `flutter test integration_test/game_flow_test.dart -d <device-id>` | Not run | — |
| V08 | `bash scripts/build_android.sh` (verify build type/output) | Not run | — |
| V09 | `bash scripts/build_ios.sh` (macOS/Xcode, simulator output) | Not run | — |
| V10 | Android: installed app, offline, force-stop/reopen, history and restart | Not run | — |
| V11 | iOS: installed app, offline, terminate/reopen, history and restart | Not run | — |
| V12 | UI manual review: small/normal/large layout, text scale, accessibility, dark/English | Not run | — |
| V13 | Final source/README/GitHub review against SPEC §10 | Not run | — |
| V14 | S0 Android baseline: `flutter build apk --release` | Pass | `build/app/outputs/flutter-apk/app-release.apk` (40.6 MB). `aapt dump badging` confirmed Tick Tack Toe, `com.example.ticktacktoe`, min API 24, and target API 36. `apksigner verify --print-certs` confirmed Android Debug signing. |
| V15 | S2 Android SQLite packaging: `flutter build apk --release` | Pass | MVVM refactor: `build/app/outputs/flutter-apk/app-release.apk` (47.3 MB). `aapt dump badging` confirmed Tick Tack Toe, `com.example.ticktacktoe`, min API 24 and target API 36. The APK contains `libsqlite3.so` for arm64-v8a, armeabi-v7a and x86_64. Device database use remains pending. |

For E2E, note each actual platform/device tested (at least one executed core E2E is mandatory; do not imply both ran if only one did). For restoration, distinguish reinitializing the app/database in a test from actual OS-level termination. For builds, note the command exit result and verified artifact path; iOS simulator output is acceptable. If a required toolchain is unavailable, record why and leave the applicable AC incomplete. Never fabricate console output or mark a build verified from reading a script.

## 6. Blockers and open decisions

Only unresolved items belong here. Confirmed product choices are already in PRD/SPEC; do not reopen them without a concrete conflict.

| ID | Issue / question | Impact (slice / AC) | Next action / owner | Status |
|---|---|---|---|---|
| B01 | Windows host lacks macOS and Xcode for iOS builds and simulator checks | S0, S5 / AC01, AC09, AC16, AC23 | Run `flutter build ios --simulator --debug` on macOS for S0, then verify the iOS build script and device flows in S5. | Open |

Use `B01`, `B02`, etc. as needed. Record resolution and the PRD/SPEC reference if the owner changes a requirement. A missing macOS toolchain, failed test or unverified platform is a real gap, not a reason to silently relax the spec.

## 7. Session log and handoff

Append one concise entry per meaningful session, newest first. Do not log every tool call, repeat the spec or include private reasoning, secrets or large output. Keep the current checkpoint in §1 authoritative for resumption.

### 2026-11-26 — Codex / MVVM refactor

- Moved the game model, strategy tests and Home shell into the approved feature layout. The feature repository maps typed records from the replaceable core service. Drift owns transactions and queries.
- Regenerated Drift output, passed analysis, ran all 49 tests and verified the Android release APK. Added schema-v1 restoration and rollback coverage for replacement validation. iOS and device gameplay remain pending.
- The S2 and MVVM changes are recorded together on `main`, based on `f6da4b5`. S3 starts with GameBloc and HistoryCubit in the feature's `bloc/` directory.

### 2026-11-26 — Codex / S2

- Goal and ACs: Verify the database portions of AC08, AC09, AC10, AC14, AC20 and AC22.
- Changes: Added Drift schema, transactional game repository, file restoration and reactive history, plus get_it wiring. Production SQLite opens in the application support directory on a background isolate.
- Verification: The focused test initially failed to compile before the database and repository existed. V02–V06 and V15 then passed for the S2 scope. File reopen was verified with two database instances per scenario on Windows. iOS and device gameplay remain pending.
- Git: S2 is uncommitted on `main` at `f6da4b5`.
- Next: Start S3 with GameBloc and HistoryCubit, then wire Home, Game and History navigation.

### 2026-11-26 — Codex / S1

- Goal and ACs: Verify the domain portions of AC06, AC07 and AC20 and cover turn alternation for AC05.
- Changes: Added immutable board and session models with Equatable, a move engine and injected Easy, Medium and Hard strategies. Domain timestamps from the engine are normalized to UTC.
- Verification: The initial focused run failed because the domain classes were absent. After implementation, `flutter test test/features/tic_tac_toe/domain --reporter expanded` passed all 33 domain tests. Formatting for `lib test`, analysis and all 34 current tests passed. Native builds were outside this domain slice.
- Git: The S1 commit on `main` is based on `2cecdfb`.
- Next: Implement and test Drift persistence and transactional session replacement in S2. iOS verification still requires macOS and Xcode (B01).

### 2026-11-26 — Codex / S0

- Goal and ACs: Establish the Flutter baseline and verify the app shell portion of AC23.
- Changes: Replaced the counter with a dark, English LTR Home shell, set both native display names, and replaced the template test. Removed template comments from `pubspec.yaml` and kept its values.
- Verification: V02, V05, V06 and V14 passed. S0 Dart files passed formatting with the V04 command scoped to `lib test`. The new test initially failed before the app shell existed and passed after implementation. iOS build remains pending (B01).
- Git: S0 was prepared on `main` from `7554eee`.
- Next: Begin S1 with focused tests for board immutability and move validation.

### Initial checkpoint — documentation baseline

- Milestone: S0 (pending).
- Scope: owner-confirmed v1.1 docs available; tracker initialized.
- Implementation / checks: none independently verified by this document.
- Next: inspect the existing project and propose the S0 plan.

<!-- Copy this template for a new session entry; remove unused placeholders in the real entry.
### YYYY-MM-DD — Agent / milestone
- Goal / ACs: ...
- Changes (paths or components): ...
- Verification (check IDs, actual results): ...
- Decisions / blockers: ...
- Git: branch, observed commit, committed or uncommitted changes.
- Next: one concrete action; note approval needed if applicable.
-->

## 8. Final delivery gate

Check each item only with evidence in the ledgers above; see SPEC §10 for the full submission checklist.

- [ ] All mandatory and owner-requested acceptance criteria passed, or gaps explicitly disclosed with reasons.
- [ ] Formatting, static analysis and automated tests pass; at least one core E2E actually executed.
- [ ] Android and iOS build scripts executed and artifacts verified; both apps checked offline and after real termination/reopen, or missing checks disclosed.
- [ ] History includes completed and abandoned sessions; transactional restart and one-active-session behavior verified.
- [ ] UI reviewed for usability, responsive layout, semantics, English LTR and dark-only theme.
- [ ] README, source, generated Drift files, lockfile, scripts and GitHub history complete; no secrets or unwanted build artifacts.
- [ ] Owner can explain game rules, strategies/Minimax, Bloc concurrency, save-before-emit, partial unique index, rollback and test seams in the live review.
- [ ] Optional demo recorded or explicitly skipped.
- [ ] Final checkpoint and incomplete requirement disclosure updated before submission.

A checkbox indicating a gap was disclosed does not turn a mandatory failed or blocked AC into a pass. The assignment owner decides whether to submit with remaining gaps.
