---
name: ai-pipeline-triage
description: Triage rough ideas or ai:inbox issues into clean, batched execution work orders (1 work order = 1 branch = 1 PR) with Web UI acceptance criteria and regression probes. Use when the user asks to organize requirements, triage inbox issues, or create AI work orders.
---

# AI Pipeline Triage & Batching

Convert unstructured, out-of-order ideas or `ai:inbox` GitHub Issues into crisp, executable work orders ready for independent cloud or local coding sessions.

## Procedure

1. **Inspect Codebase First**: Read relevant modules under `lib/` and `test/` to locate reusable widgets, native `ChangeNotifier` controllers, existing fixtures (`lib/fixtures/`), and potential file overlaps.
2. **Batch vs. Split Decisions**:
   - **Batch into 1 work order (1 PR)** when small low-risk items touch the same page/module and share UI test fixtures (list `Closes #<inbox-id>` for each merged inbox issue).
   - **Split into separate work orders** when risk levels differ, modules are unrelated, or strict ordering dependencies exist.
3. **Clarify Only Material Ambiguities**: Ask at most 1-2 focused questions if expected behavior or UI wording is genuinely ambiguous.
4. **Draft Acceptance Table**:
   - Require Web UI acceptance by default for any user-visible change (explicitly mark `UI 验收：不适用` only for pure non-UI logic).
   - Include at least **one baseline-must-pass regression probe** (`改前应为：通过`) alongside new feature assertions (`改前应为：失败`).
   - Use strictly public-safe synthetic fixtures from `lib/fixtures/`.
   - Include `tests/e2e/specs/issue-<id>.spec.ts` in `允许改动路径` so the coding session can add the per-issue Playwright spec.
5. **Confirm Before Creating**: Present a concise triage table (work orders, batched items, parallel group, dependencies, execution mode: Cloud vs Local). Only after user confirmation, create/update GitHub Issues using `.github/ISSUE_TEMPLATE/ai-work-order.md` and apply `ai:ready`.
