# ADR-0006 — Vitest with `node` environment, tests/ folder

**Status:** Accepted. Amended by [ADR-0017](0017-convex-backend.md): Convex function tests run in a second `edge-runtime` project and live in `convex/`. Amended by [ADR-0019](0019-repeatable-ui-tests-e2e.md): end-to-end UI tests run on e2e, in `tests/e2e/`.

## Context

We need fast unit tests for `lib/` helpers and server actions. Jest's startup cost and config sprawl are not worth paying. Most of our logic is server-side, so a JSDOM environment would be dead weight.

## Decision

- **Vitest 4** (`vitest@^4.1.5`) is the test runner.
- `@vitejs/plugin-react@^6.0.1` is included so `.tsx` tests work when needed.
- `vitest.config.ts`:
  - `environment: "node"` (no JSDOM)
  - `resolve.alias` mirrors the `@/*` path alias
  - `include` covers `tests/**/*.test.ts` and `tests/**/*.test.tsx`
- Tests live in **`tests/`** at the repo root, organized to mirror `src/` (e.g. `tests/lib/`, `tests/actions/`) **or** by domain when a feature spans multiple folders (e.g. `tests/geo/`, `tests/nominatim/`). Pick whichever is clearer for the feature.
- Naming: `*.test.ts` / `*.test.tsx`.
- End-to-end UI testing is **not** Vitest's job: repeatable UI tests run on e2e ([ADR-0019](0019-repeatable-ui-tests-e2e.md)), and one-off checks use `agent-browser` (CLAUDE.md).

## Consequences

- A failing build means failing unit tests; CI runs `vitest run` (not `--watch`).
- Server actions are testable as plain async functions — the `"use server"` directive does not interfere with Vitest.
- Adding component tests later (with JSDOM) is a config change, not a runner change.
