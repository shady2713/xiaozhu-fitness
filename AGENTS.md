# 小主轻健身 Engineering Guide (V2.2 Pipeline)

Authoritative project rules (keep under 150 lines; follow add-one-remove-one during retros and cite `(source: PR/Issue #N)` on every retro-added rule).

## Repository Map

- `lib/app/`: App entry shell, Material 3 theme, and native `ChangeNotifier` controllers.
- `lib/fixtures/`: Pure synthetic mock data (public-safe, zero real secrets or PII).
- `lib/features/`: Feature modules (each work order stays scoped to its declared module directory).
- `lib/shared/`: Shared storage interfaces, models, and reusable widgets.
- `test/`: Flutter unit and widget tests (`*_test.dart`).
- `tests/e2e/regression/`: Locked baseline Web UI regression suite (READ-ONLY for task PRs).
- `tests/e2e/helpers/`: Shared Playwright monitor, Flutter semantics locators, and evidence screenshot helpers (READ-ONLY).
- `tests/e2e/specs/`: Per-issue newly added Playwright UI specs (`issue-<id>.spec.ts`).
- `scripts/pipeline/`: Deterministic contract parser, diff guard, web build/preview helpers, acceptance evaluator, and GitHub setup scripts (READ-ONLY).
- `.github/workflows/`: Standard CI (`ci.yml`) and 3-stage isolated Web UI acceptance (`ai-acceptance.yml`).
- `.agents/skills/`: Project-scoped pipeline workflow skills.

## Hard Engineering Rules

1. **Public Repo Privacy**: Never commit real secrets, tokens, internal URLs, or personal data in code, fixtures, screenshots, or logs.
2. **Branch Hygiene**: Never push directly to `main`. Task execution uses `ai-task/issue-<id>` and opens a Draft PR targeting `main`.
3. **Scope Discipline**: Only modify paths listed in the owner's Issue contract. Never modify forbidden paths (`.github/`, `tests/e2e/regression/`, `tests/e2e/helpers/`, `scripts/pipeline/`, `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`, `package.json`, `pnpm-lock.yaml`) or unexempt existing tests (`test/`, `tests/`).
4. **Code Cleanliness**: Use native `ChangeNotifier` for state management, reuse existing helpers/widgets, delete superseded code/comments/debug prints, pass `flutter analyze --fatal-infos --fatal-warnings` (Dart dead-code rules) and `knip` (TS/JS dead-code checks).
5. **Flutter Web Semantics Contract**: Wrap interactive controls and key assertions in `Semantics(identifier: '...', container: true)` so Playwright locates elements reliably via `bySemanticsId(page, '...')` in the `390×844` mobile portrait viewport.
6. **Four-Stage Dev Gate**: Before opening or updating a PR, run and pass:
   - `pnpm run quality:gates` (`dart format`, `flutter analyze`, `flutter test`, `tsc`, `eslint`, `knip`, pipeline tests, `flutter build web --release`)
   - `pnpm run e2e:all` (Playwright Web UI tests at `390×844` with clean console/network monitor)
   - Final `git diff` clean-up pass (re-run gates if modified).
7. **Baseline Evidence Capture**: Always place `captureEvidence(page, '<CASE_ID>')` inside a `finally` block in `tests/e2e/specs/issue-*.spec.ts` so baseline runs still save before-change PNG screenshots when new-feature assertions fail on `main` (source: PR #2).

## Pipeline Skill Routing

| Scenario | Skill |
| --- | --- |
| Triage messy ideas / batch small issues into work orders | [ai-pipeline-triage](.agents/skills/ai-pipeline-triage/SKILL.md) |
| Execute a single `ai:ready` / `ai:rework` work order | [ai-pipeline-dev](.agents/skills/ai-pipeline-dev/SKILL.md) |
| Periodic retro, rule evolution, and dead-code cleanup | [ai-pipeline-retro](.agents/skills/ai-pipeline-retro/SKILL.md) |
