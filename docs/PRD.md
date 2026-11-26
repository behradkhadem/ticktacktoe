# Product Requirements Document — Tick Tack Toe

**Status:** Owner-confirmed product decisions / v1.1 — implementation pending  
**Product:** Tick Tack Toe — offline Flutter game  
**Source:** Fitlisten — Mobile Developer — Technical Assignment, sections 1–6  
**Delivery window:** Five calendar days  
**Audience:** Assignment owner, coding agents and technical reviewers

## 1. Purpose

Deliver a small, polished, offline mobile game in which a human plays Tic-Tac-Toe against a computer. The experience should be intuitive and quick to play, allow interruption without losing progress, and show completed and abandoned game history. The project should demonstrate maintainability, correctness, sensible architecture and a reproducible development workflow rather than the number of features or design patterns used.

**Success:** A reviewer can clone the existing project, build and run on Android/iOS, play any difficulty, restart, close and reopen mid-game, view completed and abandoned history, run tests and understand the implementation during a code review.

## 2. Scope and priority

`M` = mandatory from the assignment; `U` = explicitly requested by the owner; `D` = proposed product/design decision supporting those requirements; `O` = optional, only after core scope passes. Stable IDs map to SPEC acceptance criteria.

| ID | Requirement | Priority | Source |
|---|---|---|---|
| R01 | Flutter/Dart app runs on Android and iOS entirely offline | M | §1–2, §4 |
| R02 | Start and restart a game against a computer | M | §1, §3 |
| R03 | Alternate turns and prevent invalid moves | M | §3 |
| R04 | Correctly detect and handle wins and draws | M | §3 |
| R05 | Persist one unfinished session in a local database | M | §3 |
| R06 | Restore unfinished session after reopening | M | §3 |
| R07 | Display completed game history | M | §3 |
| R08 | Navigate between screens | M | §4 |
| R09 | Separate UI, game logic and data access; maintainable, reusable code | M | §4 |
| R10 | Handle errors and relevant edge cases | M | §4 |
| R11 | At least one E2E test of core gameplay | M | §4 |
| R12 | Build both platforms, provide automated scripts and execution instructions | M | §4–5 |
| R13 | GitHub repository with full source, meaningful incremental commits and history | M | §4–5 |
| R14 | Clean, intuitive, visually consistent UI | M | §4 |
| R15 | README: setup, run, scripts, tests, architecture, key decisions; disclose incomplete requirements and reasons | M | §5 |
| R16 | Easy, Medium and Hard difficulty selector | U | Owner |
| R17 | NPC Strategy design pattern, get_it DI, Drift persistence behind a replaceable database interface; spec-driven development with simplicity first | U | Owner |
| R18 | Accessible, responsive, minimal but eye-catching interface | U/D | Owner / proposed |
| R19 | 2–3 minute demo video | O | §5 |
| R20 | Preserve unfinished sessions replaced by Restart or New game as Abandoned in history | U | Owner |
| R21 | Display name Tick Tack Toe; dark-only theme; English-only UI; human X starts; restore to Home with Continue | U | Owner |

No authentication, backend, networking, multiplayer, leaderboard, account sync, in-app purchases, ads, analytics, AI/ML inference, replay, undo, custom board sizes or settings screen. No need for production store distribution. CI is optional and must not delay delivery. No user data collection.

## 3. Target users and journeys

The end user wants to start a short game, choose an appropriate opponent, leave and return without losing progress, and see prior results. The technical reviewer wants a predictable, understandable app with reliable offline data and build/test instructions.

### Home (`/`)

- Show the exact product title **Tick Tack Toe**, compact visual motif and a three-option difficulty selector: Easy, Medium, Hard. Default Medium for a new app instance. Selection is a new-game preference; it does not alter an existing session.
- Primary action: New game when no active session; Continue game when one exists. With an active session, also expose New game as a secondary action and identify the saved difficulty. Continue uses the stored difficulty, even if the selector shows a different new-game choice.
- New game while an unfinished session exists requires confirmation. Cancel preserves the old session; confirmation archives the old session as Abandoned and creates the replacement atomically. If replacement fails, the previous game remains active.
- History action opens completed and abandoned game history. During initialization show loading; if loading fails show retry, not a misleading empty home.

### Game (`/game`)

- Standard 3×3 board; human X starts every game, computer O responds. Marks alternate. Occupied cells, out-of-turn actions and actions after completion cannot change the board.
- Show current turn and selected difficulty; when the game ends show a clear human-perspective result: You won, Computer won, or Draw. Highlight a winning line (if multiple, one valid line suffices).
- Restart while unfinished asks for confirmation, archives the existing session as Abandoned (even if no moves were made), and starts a new session with the same difficulty; after completion, restart/play again begins a new session with the same difficulty and does not remove the completed history entry. Change difficulty via Home/New game only.
- Back returns to Home without abandoning or discarding progress. History remains reachable through Home. If reopening with an unfinished game, automatically restore it to the in-memory state and show Continue on Home; do not require the user to start over. A pending NPC turn is resolved automatically after loading.
- Show a busy/disabled state while saving and during the computer turn. Wait 500 ms before calculating a pending computer move, including on restore or retry. If a save fails, retain the last confirmed board and show actionable retry behavior. A terminal board is read-only.

### History (`/history`)

- Show completed and abandoned games together, newest-first by end time, including outcome/status, difficulty and local end date/time. Label abandoned sessions explicitly as **Abandoned**, not as a loss or draw. Active games are excluded. Each ended game appears exactly once. Closing the app, going back or visiting History does not abandon a game. If optional statistics are shown, count abandoned sessions separately from wins, losses and draws.
- Show a clear empty state when there are no completed or abandoned games. A load failure displays an error/retry instead of an empty list. History is read-only; no replay or deletion in scope.

## 4. Opponent difficulty

| Level | Behavior | Product intention |
|---|---|---|
| Easy | Uniform random choice from legal cells | Beginner-friendly |
| Medium (default) | Win immediately, block immediate loss, prefer center, then random corner, otherwise random remaining cell | Challenging but beatable |
| Hard | Full recursive Minimax, optimal play, prefer quicker wins/slower losses | Unbeatable from a fresh standard game |

Difficulty is fixed for the lifetime of each game and stored in the session. Hard guarantees at least a draw against any legal human play from a new game, not victory in every game. No trained model or external service is necessary.

## 5. Visual and interaction direction

A minimal, contemporary game UI with a deep charcoal/ink background, restrained teal and warm amber accents for X/O, strong typographic hierarchy, generous whitespace and a distinct 3×3 board as the focal point. Use a single dark-only theme regardless of the device theme; no light mode or theme switching. Bespoke illustrations and large animation systems are not required. Exact palette and typography may be refined during implementation while preserving contrast. Use local/system fonts, not runtime font downloads.

Use familiar controls and short English-only, left-to-right copy. Use English date formatting regardless of device language. Display turn and result in text as well as color. Give the board cells clear accessible labels and touch targets, support text scaling, avoid overflow on small devices, and constrain content on large screens. Subtle mark placement or result animation is welcome when it does not delay correctness or complicate tests. Reuse actual widgets: game board/cells, difficulty selector, status indicator and history rows; do not build an entire design system.

## 6. Non-functional and delivery requirements

- Works from cold start with airplane mode enabled after installation. All game state and history are local; no runtime backend or third-party services. First-time development dependency downloads are permitted.
- Game restoration preserves committed board, turn, status, identity and difficulty; process termination must not create duplicate games or lose previously committed moves.
- UI stays responsive on ordinary supported devices. Favor deterministic behavior and fast local algorithms; only optimize measured bottlenecks.
- Android build and iOS build (simulator acceptable) must be verified. A build failure or missing native toolchain is an explicit incomplete requirement, not a passing build.
- At least one real integration/E2E test, plus targeted domain, state and persistence tests. Document commands and results. Keep the code explainable in the technical review; AI-assisted implementation is allowed by the assignment.
- Submit GitHub repository, actual source, meaningful incremental history, scripts for both platforms, README and disclosed limitations. Demo video is optional.

## 7. Confirmed decisions and implementation defaults

The owner confirmed the product name, language, theme, first player, reopening flow and abandonment policy. The remaining implementation defaults below keep scope small.

| Topic | Decision / default |
|---|---|
| App name/language | Tick Tack Toe (display name); English-only UI, LTR; retain existing package IDs |
| Start and symbols | 3×3, human X first, NPC O |
| Restore navigation | Home with Continue; automatic recovery of any pending NPC turn |
| New-game selection | Medium initially; selection is not a separate persisted preference |
| Restart/replacement | Archive unfinished game as Abandoned after confirmation, atomically create replacement; keep completed history; same difficulty for restart |
| History content | Win, loss, draw or Abandoned; difficulty and end time; no deletion/replay |
| Visual theme | Dark only, independent of system theme; accents differentiated by shape and text |
| Platform scope | Android and iOS phones, adaptive layouts on larger screens; no desktop/web target |

All previously raised product questions are resolved. Exact palette and typography remain implementation details; do not add new features. Applying the display name does not authorize changing the Dart package name, Android application ID or iOS bundle identifier. Native SDK versions and toolchain availability must be inspected in the existing project, not guessed. Any future changes to the confirmed behavior require updating PRD and SPEC first.
