# Vibecoding Pipeline Engineering Guide

Authoritative project rules (keep under 150 lines; follow add-one-remove-one during retros and cite `(source: PR/Issue #N)` on every retro-added rule).

## Repository Map

- `src/fixtures/`: Pure synthetic mock data (public-safe, zero real secrets or PII).
- `src/todo/`: Baseline Vue 3 + TypeScript Todo pilot app.
- `tests/todo/`: Vitest unit tests.
- `tests/e2e/regression/`: Locked baseline Web UI regression suite (READ-ONLY for task PRs).
- `tests/e2e/helpers/`: Shared Playwright monitor and evidence screenshot helpers (READ-ONLY).
- `tests/e2e/specs/`: Per-issue newly added Playwright UI specs (`issue-<id>.spec.ts`).
- `scripts/pipeline/`: Deterministic contract parser, diff guard, acceptance evaluator, and GitHub setup scripts (READ-ONLY).
- `.github/workflows/`: Standard CI (`ci.yml`) and 3-stage isolated Web UI acceptance (`ai-acceptance.yml`).
- `.agents/skills/`: Project-scoped pipeline workflow skills.

## Hard Engineering Rules

1. **Public Repo Privacy**: Never commit real secrets, tokens, internal URLs, or personal data in code, fixtures, screenshots, or logs.
2. **Branch Hygiene**: Never push directly to `main`. Task execution uses `ai-task/issue-<id>` and opens a Draft PR targeting `main`.
3. **Scope Discipline**: Only modify paths listed in the owner's Issue contract. Never modify forbidden paths (`.github/`, `tests/e2e/regression/`, `tests/e2e/helpers/`, `scripts/pipeline/`, dependency lockfiles) or unexempt existing tests.
4. **Code Cleanliness**: Reuse existing helpers/components, delete superseded code/comments/debug logs, avoid speculative abstractions, and pass `knip` dead-code checks.
5. **Four-Stage Dev Gate**: Before opening or updating a PR, run and pass:
   - `pnpm run quality:gates` (typecheck, lint, deadcode, unit tests, pipeline tests, build)
   - `pnpm run e2e:all` (Playwright Web UI tests with clean console/network monitor)
   - Final `git diff` clean-up pass (re-run gates if modified).
6. **Baseline Evidence Capture**: Always place `captureEvidence(page, '<CASE_ID>')` inside a `finally` block in `tests/e2e/specs/issue-*.spec.ts` so baseline runs still save before-change PNG screenshots when new-feature assertions fail on `main` (source: PR #2).

## Pipeline Skill Routing

| Scenario | Skill |
| --- | --- |
| Triage messy ideas / batch small issues into work orders | [ai-pipeline-triage](.agents/skills/ai-pipeline-triage/SKILL.md) |
| Execute a single `ai:ready` / `ai:rework` work order | [ai-pipeline-dev](.agents/skills/ai-pipeline-dev/SKILL.md) |
| Periodic retro, rule evolution, and dead-code cleanup | [ai-pipeline-retro](.agents/skills/ai-pipeline-retro/SKILL.md) |
