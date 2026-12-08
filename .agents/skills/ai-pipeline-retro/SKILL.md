---
name: ai-pipeline-retro
description: Run periodic slow-loop retrospectives (every 5-10 merged PRs or repeated failures) to evolve repository rules with add-one-remove-one discipline and scan for dead code/bloat. Use when the user asks to run a retro, update rules from failures, or perform codebase hygiene cleanup.
---

# AI Pipeline Periodic Retro & Code Hygiene

Turn recurring failures and review feedback into durable engineering leverage without rule bloat or guardrail weakening.

## Procedure

1. **Collect Evidence**: Review the last 5-10 merged PRs plus any recent Issues/PRs labeled `ai:retro`, `ai:rework`, or `ai:blocked`, including human review comments.
2. **Filter Noise**: Extract only root causes that occurred **at least twice** or reflect an explicit architectural/style preference stated by the owner. Ignore one-off infra flakes.
3. **Prioritize Fixes Strictly**:
   - **First choice (Deterministic Tooling)**: Enforce via `analysis_options.yaml` / `flutter analyze`, ESLint, TypeScript config, shared widgets, or Playwright helpers instead of prose rules.
   - **Second choice (Scoped Rules)**: Module-specific conventions go under `.agents/rules/<module>.md`.
   - **Last choice (Global Rules)**: Only repository-wide invariants go into `AGENTS.md`.
4. **Guardrail, Provenance & Ceiling Enforcement**:
   - **NEVER** propose weakening security boundaries, forbidden paths, read-only regression suites, or cloud acceptance criteria.
   - **Cite Source on Every Rule**: Every newly added rule in `AGENTS.md` or `.agents/rules/` MUST end with its evidence reference (e.g., `(source: PR #12)` or `(source: Issue #15)`) so future pruning knows why it exists.
   - **Before/After Sanity Check**: Before opening a rule or Skill revision PR, replay or compare the revised instructions against 1-2 historical failure cases (before vs. after) and record the comparison in the PR description to confirm real improvement without new side effects.
   - Keep `AGENTS.md` under **150 lines**. Apply **add-one-remove-one**: merge overlapping bullets or retire rules now enforced by tooling.
5. **Codebase Hygiene Scan**:
   - Run `pnpm run analyze` and `pnpm run deadcode` and inspect for duplicated utilities, obsolete fixtures, or bloated modules.
   - If meaningful technical debt accumulated, draft a separate behavior-preserving cleanup work order backed by the full regression UI suite.
6. **Proposal Only**: Present a concise Retro & Hygiene Plan citing exact PR/Issue numbers. Only after user approval, open a small `ai-retro` PR for human review and merge.
