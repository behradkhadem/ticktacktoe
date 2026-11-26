# CLAUDE.md — Tick Tack Toe

@AGENTS.md

## Claude Code workflow

The imported `docs/AGENTS.md` is the single shared engineering instruction file. Do not duplicate architecture or conventions here. Tick Tack Toe is the confirmed display name. Follow the owner-confirmed v1.1 product decisions in PRD/SPEC, including preserving abandoned games in history. The owner is completing a five-day Flutter technical assignment and must be able to explain the solution in a live technical review.

- Before writing code, read `docs/PRD.md` and `docs/SPEC.md` from the repository root, inspect the current project, and identify the relevant requirement IDs.
- For a new milestone or cross-layer change, propose a short plan before implementation. For a small bug fix, use the existing spec and tests directly; avoid process for its own sake.
- If an acceptance criterion is ambiguous or conflicts with the existing implementation, ask the owner before committing to a behavior change. Keep agreed decisions in the PRD/SPEC rather than in chat alone.
- Implement one vertical slice at a time. Explain non-obvious choices, especially persistence, gameplay concurrency and Minimax. Choose readable solutions the owner can maintain.
- Do not implement future features, scaffold unused services, install unnecessary packages or replace the existing Flutter project. Do not run destructive Git operations, push or commit without authorization.
- Before finishing, review the diff, run the relevant checks from AGENTS.md and report actual results, blockers and remaining acceptance criteria. Never claim a test/build succeeded when it was not run.

## Loading instructions from the repository root

This file is intentionally stored in `docs/`. For automatic loading when starting Claude Code at the repository root, add a small root `CLAUDE.md` containing `@docs/CLAUDE.md` on its own line (without backticks). The relative `@AGENTS.md` import above then loads the shared instructions. Merge with any existing root instructions rather than overwriting them.
