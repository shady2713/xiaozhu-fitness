import assert from 'node:assert/strict';
import test from 'node:test';
import {
  evaluateAcceptance,
  parseWorkOrderContract,
  validatePrDiff,
} from './contract-lib.mjs';

const VALID_ISSUE_BODY = `
## 目标
首页启动壳新增轻热身状态提示。

## 契约
- 版本：1
- 目标分支：main
- 允许改动路径：lib/features/warmup/、test/features/warmup/、tests/e2e/specs/issue-12.spec.ts
- 允许修改的既有测试：无
- 禁区：pubspec.yaml、pubspec.lock、package.json、.github/、tests/e2e/regression/
- UI 验收：必选

## Web UI 验收标准
| 编号 | 夹具 | 界面操作 | 预期结果 | 改前应为 | 必留截图 |
|---|---|---|---|---|---|
| A1 | fitness-starter@1 | 点击新功能按钮 | 显示轻热身完成状态 | 失败 | A1-baseline.png / A1-candidate.png |
| A2 | fitness-starter@1 | 检查首页标题（老功能探针） | 显示小主轻健身标题 | 通过 | A2-baseline.png / A2-candidate.png |
`;

function makePlaywrightJson(specs) {
  return {
    suites: specs.map((s) => ({
      file: s.file,
      specs: [
        {
          file: s.file,
          title: s.title,
          tests: [{ results: [{ status: s.passed ? 'passed' : 'failed' }] }],
        },
      ],
    })),
  };
}

test('parses valid work order contract and enforces baseline probe requirement', () => {
  const parsed = parseWorkOrderContract(VALID_ISSUE_BODY);
  assert.equal(parsed.errors.length, 0);
  assert.equal(parsed.acceptanceCases.length, 2);
  assert.equal(parsed.acceptanceCases[0].baselineExpected, 'fail');
  assert.equal(parsed.acceptanceCases[1].baselineExpected, 'pass');

  const noProbeBody = VALID_ISSUE_BODY.replace('| 通过 |', '| 失败 |');
  const noProbe = parseWorkOrderContract(noProbeBody);
  assert.ok(noProbe.errors.some((e) => e.includes('老功能回归探针')));
});

test('validatePrDiff blocks forbidden paths, out-of-scope edits, and unexempt existing tests', () => {
  const contract = parseWorkOrderContract(VALID_ISSUE_BODY);

  const okResult = validatePrDiff(
    [
      { filename: 'lib/features/warmup/warmup_card.dart', status: 'added', additions: 25, deletions: 0 },
      { filename: 'test/features/warmup/warmup_card_test.dart', status: 'added', additions: 30, deletions: 0 },
      { filename: 'tests/e2e/specs/issue-12.spec.ts', status: 'added', additions: 40, deletions: 0 },
    ],
    contract,
    12,
  );
  assert.equal(okResult.passed, true);

  const badResult = validatePrDiff(
    [
      { filename: '.github/workflows/ai-acceptance.yml', status: 'modified', additions: 5, deletions: 1 },
      { filename: 'pubspec.lock', status: 'modified', additions: 4, deletions: 2 },
      { filename: 'test/features/warmup/existing_test.dart', status: 'modified', additions: 2, deletions: 2 },
      { filename: 'lib/main.dart', status: 'modified', additions: 1, deletions: 0 },
    ],
    contract,
    12,
  );
  assert.equal(badResult.passed, false);
  assert.equal(badResult.violations.length, 4);
});

test('evaluateAcceptance passes when all 5 V2.2 hard criteria succeed and fails on missing screenshot or broken probe', () => {
  const contract = parseWorkOrderContract(VALID_ISSUE_BODY);
  const prFiles = [
    { filename: 'lib/features/warmup/warmup_card.dart', status: 'added', additions: 20, deletions: 0 },
    { filename: 'tests/e2e/specs/issue-12.spec.ts', status: 'added', additions: 35, deletions: 0 },
  ];

  const baselinePlaywrightJson = makePlaywrightJson([
    { file: 'regression/baseline-shell.spec.ts', title: 'REG-1: loads starter shell', passed: true },
    { file: 'specs/issue-12.spec.ts', title: 'A1: new warmup card renders', passed: false },
    { file: 'specs/issue-12.spec.ts', title: 'A2: header title remains intact', passed: true },
  ]);

  const candidatePlaywrightJson = makePlaywrightJson([
    { file: 'regression/baseline-shell.spec.ts', title: 'REG-1: loads starter shell', passed: true },
    { file: 'specs/issue-12.spec.ts', title: 'A1: new warmup card renders', passed: true },
    { file: 'specs/issue-12.spec.ts', title: 'A2: header title remains intact', passed: true },
  ]);

  const baselineFiles = [
    { path: 'A1-baseline.png', size: 2048 },
    { path: 'A2-baseline.png', size: 2048 },
    { path: 'artifacts/video.webm', size: 8192 },
  ];

  const candidateFiles = [
    { path: 'A1-candidate.png', size: 2048 },
    { path: 'A2-candidate.png', size: 2048 },
    { path: 'artifacts/video.webm', size: 8192 },
    { path: 'artifacts/trace.zip', size: 4096 },
  ];

  const passVerdict = evaluateAcceptance({
    contract,
    prFiles,
    issueNumber: 12,
    baselinePlaywrightJson,
    candidatePlaywrightJson,
    baselineFiles,
    candidateFiles,
    candidateHygienePassed: true,
    mergeConflict: false,
  });
  assert.equal(passVerdict.passed, true);

  const missingPngVerdict = evaluateAcceptance({
    contract,
    prFiles,
    issueNumber: 12,
    baselinePlaywrightJson,
    candidatePlaywrightJson,
    baselineFiles,
    candidateFiles: candidateFiles.filter((f) => f.path !== 'A2-candidate.png'),
    candidateHygienePassed: true,
    mergeConflict: false,
  });
  assert.equal(missingPngVerdict.passed, false);
  assert.equal(missingPngVerdict.checks.evidenceComplete, false);

  const brokenProbeJson = makePlaywrightJson([
    { file: 'regression/baseline-shell.spec.ts', title: 'REG-1: loads starter shell', passed: true },
    { file: 'specs/issue-12.spec.ts', title: 'A1: new warmup card renders', passed: false },
    { file: 'specs/issue-12.spec.ts', title: 'A2: header title remains intact', passed: false },
  ]);
  const brokenProbeVerdict = evaluateAcceptance({
    contract,
    prFiles,
    issueNumber: 12,
    baselinePlaywrightJson: brokenProbeJson,
    candidatePlaywrightJson,
    baselineFiles,
    candidateFiles,
    candidateHygienePassed: true,
    mergeConflict: false,
  });
  assert.equal(brokenProbeVerdict.passed, false);
  assert.equal(brokenProbeVerdict.checks.baselineValid, false);
});

test('evaluateAcceptance scopes case IDs to the current issue spec even when older single-digit specs sort later', () => {
  const contract = parseWorkOrderContract(VALID_ISSUE_BODY);
  const prFiles = [
    { filename: 'lib/features/warmup/warmup_card.dart', status: 'added', additions: 20, deletions: 0 },
    { filename: 'tests/e2e/specs/issue-12.spec.ts', status: 'added', additions: 35, deletions: 0 },
  ];

  // Lexicographically 'specs/issue-12.spec.ts' precedes 'specs/issue-6.spec.ts'.
  // Older issue-6 passing A1 on baseline must NOT overwrite issue-12 failing A1 on baseline.
  const baselinePlaywrightJson = makePlaywrightJson([
    { file: 'regression/baseline-shell.spec.ts', title: 'REG-1: loads starter shell', passed: true },
    { file: 'specs/issue-12.spec.ts', title: 'A1: new warmup card renders', passed: false },
    { file: 'specs/issue-12.spec.ts', title: 'A2: header title remains intact', passed: true },
    { file: 'specs/issue-6.spec.ts', title: 'A1: older issue case passes on main', passed: true },
    { file: 'specs/issue-6.spec.ts', title: 'A2: older issue case passes on main', passed: true },
  ]);

  const candidatePlaywrightJson = makePlaywrightJson([
    { file: 'regression/baseline-shell.spec.ts', title: 'REG-1: loads starter shell', passed: true },
    { file: 'specs/issue-12.spec.ts', title: 'A1: new warmup card renders', passed: true },
    { file: 'specs/issue-12.spec.ts', title: 'A2: header title remains intact', passed: true },
    { file: 'specs/issue-6.spec.ts', title: 'A1: older issue case passes on main', passed: true },
    { file: 'specs/issue-6.spec.ts', title: 'A2: older issue case passes on main', passed: true },
  ]);

  const verdict = evaluateAcceptance({
    contract,
    prFiles,
    issueNumber: 12,
    baselinePlaywrightJson,
    candidatePlaywrightJson,
    baselineFiles: [
      { path: 'A1-baseline.png', size: 2048 },
      { path: 'A2-baseline.png', size: 2048 },
      { path: 'artifacts/video.webm', size: 8192 },
    ],
    candidateFiles: [
      { path: 'A1-candidate.png', size: 2048 },
      { path: 'A2-candidate.png', size: 2048 },
      { path: 'artifacts/video.webm', size: 8192 },
      { path: 'artifacts/trace.zip', size: 4096 },
    ],
    candidateHygienePassed: true,
    mergeConflict: false,
  });

  assert.equal(verdict.passed, true);
  assert.equal(verdict.checks.baselineValid, true);
});
