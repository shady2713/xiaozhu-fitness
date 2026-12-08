---
name: AI 正式执行单（Work Order）
about: 经主会话排单确认的标准开发契约（1 执行单 = 1 分支 = 1 PR）
title: "[Task] "
labels: ai:ready
---

## 目标
一句话说明本执行单要交付的功能或改动。
（如合并了多个毛坯需求，写明：Closes #10, Closes #11）

## 契约
- 版本：1
- 目标分支：main
- 前置 PR：无
- 执行环境建议：云端
- 允许改动路径：lib/features/<模块>/、test/features/<模块>/、tests/e2e/specs/issue-<编号>.spec.ts
- 允许修改的既有测试：无
- 禁区：pubspec.yaml、pubspec.lock、analysis_options.yaml、package.json、pnpm-lock.yaml、.github/、tests/e2e/regression/、tests/e2e/helpers/、scripts/pipeline/
- 模拟夹具（纯假数据，可公开）：fitness-starter@1；fitness-ready@1
- UI 验收：必选（真浏览器 Playwright 390×844 手机竖屏，须产出改前/改后 PNG 截图 + 完整 WebM 录屏 + Trace）

## Web UI 验收标准（须至少含 1 条“改前应为通过”的老功能探针）
| 编号 | 夹具 | 界面操作 | 预期结果与断言 | 改前应为 | 必留截图 |
|---|---|---|---|---|---|
| A1 | fitness-starter@1 | 描述操作步骤 | 描述预期结果与 Console 零报错 | 失败 | A1-baseline.png / A1-candidate.png |
| A2 | fitness-starter@1 | 老功能回归检查（探针） | 原有行为保持不变，Console 零报错 | 通过 | A2-baseline.png / A2-candidate.png |
