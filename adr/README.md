# Architecture Decision Records

Each ADR captures one decision that is shared across Rising Company projects (`os`, `huddle`, `safe`, `venue-map`). Deviating from an ADR is allowed but should be deliberate — open a new ADR that supersedes the old one.

## Index

- [ADR-0001 — Next.js App Router + React 19 + TypeScript strict](0001-nextjs-react-typescript-stack.md)
- [ADR-0002 — Supabase as backend (auth, data, storage)](0002-supabase-backend.md) — *superseded by ADR-0017*
- [ADR-0003 — Server Actions for mutations (no REST/API routes)](0003-server-actions-for-mutations.md)
- [ADR-0004 — Middleware-based auth gate](0004-middleware-auth-gate.md) — *superseded by ADR-0012*
- [ADR-0005 — Rising Company Design System (Tailwind 4)](0005-rising-design-system.md) — *superseded by ADR-0018*
- [ADR-0006 — Vitest with `node` environment, tests/ folder](0006-vitest-tests-layout.md) — *amended by ADR-0017 and ADR-0019*
- [ADR-0007 — Migration immutability and local-first DB workflow](0007-migration-immutability.md) — *superseded by ADR-0017*
- [ADR-0008 — Branding via `src/lib/config.ts`](0008-branding-config.md)
- [ADR-0009 — Security assurance baseline](0009-security-assurance-baseline.md)
- [ADR-0010 — Data retention and disposal policy](0010-data-retention-disposal.md)
- [ADR-0011 — Accessibility assurance](0011-accessibility-assurance.md)
- [ADR-0012 — Better Auth as central identity](0012-better-auth-central-identity.md) — supersedes ADR-0004
- [ADR-0013 — Every product ships a link preview card](0013-link-preview-card.md)
- [ADR-0014 — Applicable products ship an MCP server](0014-mcp-server.md)
- [ADR-0015 — UI pull requests show their change, hosted on Capture](0015-pr-visual-evidence.md) — *amended by ADR-0019*
- [ADR-0016 — Shared React components in `@rising/ui`, built on Base UI](0016-react-components-base-ui.md)
- [ADR-0017 — Convex as backend (data, functions, storage)](0017-convex-backend.md) — supersedes ADR-0002 and ADR-0007; identity stays with ADR-0012
- [ADR-0018 — Design system: tokens in CSS, two themes, three faces](0018-design-tokens-in-css.md) — supersedes ADR-0005; token values come only from [llms.txt](https://design-system.rising.company/llms.txt)
- [ADR-0019 — Repeatable UI tests with e2e, run in the local pre-push review](0019-repeatable-ui-tests-e2e.md) — amends ADR-0006 and ADR-0015; CI stays light

## Format

Each ADR follows: **Status · Context · Decision · Consequences**. Keep them short — one screen if possible.
