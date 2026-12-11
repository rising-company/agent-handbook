# ADR-0019 — Repeatable UI tests with e2e, run in the local pre-push review

**Status:** Accepted (2026-12-11). Amends [ADR-0006](0006-vitest-tests-layout.md)
(end-to-end UI testing now has a runner) and [ADR-0015](0015-pr-visual-evidence.md)
(the pre-push review runs this suite before shooting frames).

## Context

The handbook requires every UI change to be driven end to end with
`agent-browser`. That check is thrown away afterwards. The next PR doesn't
re-run it, so a regression in a feature nobody touched goes unseen until a
person finds it.

[e2e](https://e2e.com) (Apache-2.0, `e2e-inc/e2e`) is a Playwright-based
runner where one test mixes **agent steps** (`agent.act('log a work entry for
today')`) with **exact checks** (`expect(screen.getByText(…))`). It records
the actions an agent step takes and replays them with no model call. A trial
on `os` (rising-company/os#88, 2026-12-11) showed:

- 5 tests replayed in 7–12 s with no model calls (`--strict-cache`).
- When a button was renamed, `--strict-cache` failed with `REPLAY_STALE`, and
  a plain run re-planned the step with one model call. The exact checks still
  passed.
- Agent steps ran on the developer's **Claude Code login** over ACP
  (`@e2e-dev/acp`'s `claudeCode()`), so no API key was needed.

Sign-in to id needs a local id and local Convex, so CI can't run the suite
without a test-only sign-in path. We are not building one. Verification
happens on the developer's machine, in the pre-push review, and CI stays light.

## Decision

- **Every app a user signs into ships an e2e suite** in `tests/e2e/`
  (`*.e2e.ts`, e2e's default glob), with `e2e.config.ts` at the root of the
  repo. Pin `e2e`, `@e2e-dev/web`, `@e2e-dev/core`, `@e2e-dev/acp` and
  `@agentclientprotocol/claude-agent-acp` to exact versions: e2e is pre-1.0.
- **The pre-push review runs it** (the
  [`pre-push-ui-review`](../skills/pre-push-ui-review/SKILL.md) skill, step 3):
  - add or extend a test for the change, and **watch it fail first** (red-green
    at the UI level);
  - run the **whole suite**, not only the new test. Nothing else runs it, so
    skipping the run is how the tests go stale;
  - commit any `.e2e/cache/*.json` the run rewrote, in the same PR.
- **Exact checks decide pass or fail.** Agent steps only drive the UI. Don't use
  `agent.assert`, `agent.waitFor` or `agent.extract`: they call the model on
  every run.
- **Agent steps run on the Claude Code login:**
  `agents: { default: { executor: claudeCode({ model: 'sonnet' }) } }`. A model
  API key, for CI or anything else, is a paid change and needs Ben's approval
  first (handbook CLAUDE.md).
- **Sign in with a seeded identity when the app has one**, such as Lord
  Servant's demo personas. Otherwise use a throwaway user created by an e2e
  [service](https://e2e.com/docs/services) that removes the user's rows when the
  run ends. `os`'s `tests/e2e/support/os-user.service.ts` is the reference.
- **Telemetry off:** `E2E_TELEMETRY_DISABLED=1` in the shell, and
  `npx e2e telemetry disable` once per machine (handbook no-PII rule).
- **Demo or seed data only.** The cache stores typed values and screen text,
  and it is committed. Read new cache entries before committing them.
- **`agent-browser` stays** for exploratory checks of edge cases and for the
  visual story's before/after frames (ADR-0015). e2e covers the part worth
  repeating; it doesn't replace looking at the change.
- **CI:** no e2e job is required. An app whose CI can sign in may add
  `npx e2e run --strict-cache`, which makes no model calls.

## Consequences

- Each UI PR leaves a test behind, so the suite grows with the product and every
  pre-push run re-checks earlier work in seconds.
- Recording a new agent step is slow (about 10–25 s) and costs about 100k
  tokens against the Claude Code usage limits. Replays are free. A UI change
  re-records the affected steps, and reviewers will see those cache diffs.
- The suite runs only when a developer runs it, so a skipped pre-push review
  means stale tests. The PR checklist asks for the run.
- Each app needs its local stack (id, Convex, the app) running for the suite.
  That is the same stack the `agent-browser` pass already needs.
- Static sites and games with no sign-in may use plain e2e tests with no agent
  steps, or none at all. Say which in the project's CLAUDE.md.
