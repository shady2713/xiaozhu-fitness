import fs from 'node:fs/promises';
import path from 'node:path';
import {
  enrichPrFilesWithTreeModes,
  evaluateAcceptance,
  parseWorkOrderContract,
} from './contract-lib.mjs';

async function readJsonSafe(filePath, fallback = null) {
  try {
    const content = await fs.readFile(filePath, 'utf8');
    return JSON.parse(content);
  } catch {
    return fallback;
  }
}

async function listFilesRecursive(rootDir, baseDir = rootDir) {
  const entries = [];
  let dirItems = [];
  try {
    dirItems = await fs.readdir(rootDir, { withFileTypes: true });
  } catch {
    return entries;
  }
  for (const item of dirItems) {
    const full = path.join(rootDir, item.name);
    if (item.isDirectory()) {
      entries.push(...(await listFilesRecursive(full, baseDir)));
    } else if (item.isFile()) {
      const stat = await fs.stat(full);
      entries.push({
        path: path.relative(baseDir, full).replace(/\\/g, '/'),
        size: stat.size,
      });
    }
  }
  return entries;
}

function buildMarkdownSummary({ verdict, issueNumber, contractVersion, headSha, baseSha, runUrl }) {
  const bloatLabel = verdict.diffSummary.bloatWarning
    ? '膨胀预警（请重点复核是否有重复造轮子或冗余改动）'
    : '正常';

  const lines = [
    '<!-- ai-acceptance-summary -->',
    '## 云端独立 Web UI 验收证据（由验证 App 自动写入）',
    '',
    `- 关联契约：Issue #${issueNumber}（v${contractVersion}）｜ \`${headSha.slice(0, 7)}\` → \`${baseSha.slice(0, 7)}\` ｜ [查看本次验收 Run 与截图/录屏 Artifact](${runUrl})`,
    `- 范围与老测试硬校验：${verdict.checks.scopeClean ? '通过' : '失败'}`,
    `- PR Head SHA 一致性核对：${verdict.checks.headShaConsistent ? '通过' : '失败'}`,
    `- 代码洁净与 Diff 规模：${verdict.checks.hygieneClean ? '通过' : '失败'} ｜ 改动 ${verdict.diffSummary.fileCount} 个文件（+${verdict.diffSummary.totalAdditions} / -${verdict.diffSummary.totalDeletions}，${bloatLabel}）`,
    `- 既有全量 UI 回归套件：基线 ${verdict.regressionSummary.baselinePassed}/${verdict.regressionSummary.baselineTotal} ｜ 候选 ${verdict.regressionSummary.candidatePassed}/${verdict.regressionSummary.candidateTotal}`,
    '',
    '| 编号 | 夹具 | 改前基线（Job 1） | 改后候选（Job 2） | 截图核对 | 结论 |',
    '|---|---|---|---|---|---|',
  ];

  for (const row of verdict.rows) {
    lines.push(
      `| ${row.id} | ${row.fixture} | ${row.baselineText} | ${row.candidateText} | ${row.screenshotText} | ${row.passed ? '通过' : '失败'} |`,
    );
  }

  lines.push('');
  if (verdict.passed) {
    lines.push('**总结论：通过**（所有 5 项硬标准达标，已签发 `trusted-acceptance` 并自动转为 Ready for Review，请审阅 diff 及 Artifact 中的截图/录屏后点击 Merge）。');
  } else {
    lines.push('**总结论：未通过**');
    lines.push('');
    lines.push('### 拦截原因');
    for (const reason of verdict.reasons) {
      lines.push(`- ${reason}`);
    }
  }

  return `${lines.join('\n')}\n`;
}

async function main() {
  const issueJsonPath = process.env.INPUT_ISSUE_JSON;
  const prFilesJsonPath = process.env.INPUT_PR_FILES_JSON;
  const prJsonPath = process.env.INPUT_PR_JSON || '';
  const headTreeJsonPath = process.env.INPUT_HEAD_TREE_JSON || '';
  const baseTreeJsonPath = process.env.INPUT_BASE_TREE_JSON || '';
  const baselineDir = process.env.INPUT_BASELINE_DIR;
  const candidateDir = process.env.INPUT_CANDIDATE_DIR;
  const outputDir = process.env.OUTPUT_DIR;

  if (!issueJsonPath || !prFilesJsonPath || !baselineDir || !candidateDir || !outputDir) {
    throw new Error('Missing required INPUT_* or OUTPUT_DIR environment variables');
  }

  const issue = await readJsonSafe(issueJsonPath, {});
  const rawPrFiles = await readJsonSafe(prFilesJsonPath, []);
  const livePr = prJsonPath ? await readJsonSafe(prJsonPath, {}) : {};
  const headTree = headTreeJsonPath ? await readJsonSafe(headTreeJsonPath, null) : null;
  const baseTree = baseTreeJsonPath ? await readJsonSafe(baseTreeJsonPath, null) : null;
  const prFiles = enrichPrFilesWithTreeModes(rawPrFiles, headTree, baseTree);

  const baselinePlaywrightJson = await readJsonSafe(
    path.join(baselineDir, 'playwright-results.json'),
    {},
  );
  const candidatePlaywrightJson = await readJsonSafe(
    path.join(candidateDir, 'playwright-results.json'),
    {},
  );
  const candidateMeta = await readJsonSafe(
    path.join(candidateDir, 'candidate-meta.json'),
    { hygienePassed: false, mergeConflict: false, testedHeadSha: '' },
  );

  const baselineFiles = await listFilesRecursive(baselineDir);
  const candidateFiles = await listFilesRecursive(candidateDir);

  const contract = parseWorkOrderContract(issue.body || '');
  const issueNumber = Number(process.env.ISSUE_NUMBER || issue.number || 0);
  const expectedHeadSha = process.env.PR_HEAD_SHA || '';
  const testedHeadSha = process.env.TESTED_HEAD_SHA || candidateMeta.testedHeadSha || '';
  const livePrHeadSha = process.env.LIVE_PR_HEAD_SHA || livePr?.head?.sha || '';

  const verdict = evaluateAcceptance({
    contract,
    prFiles,
    issueNumber,
    baselinePlaywrightJson,
    candidatePlaywrightJson,
    baselineFiles,
    candidateFiles,
    candidateHygienePassed: Boolean(candidateMeta.hygienePassed),
    mergeConflict: Boolean(candidateMeta.mergeConflict),
    expectedHeadSha,
    testedHeadSha,
    livePrHeadSha,
    treeTruncated: Boolean(headTree?.truncated || baseTree?.truncated),
  });

  const summary = buildMarkdownSummary({
    verdict,
    issueNumber,
    contractVersion: contract.version,
    headSha: expectedHeadSha || 'unknown',
    baseSha: process.env.PR_BASE_SHA || 'unknown',
    runUrl: process.env.WORKFLOW_RUN_URL || '',
  });

  await fs.mkdir(outputDir, { recursive: true });
  await fs.writeFile(
    path.join(outputDir, 'verdict.json'),
    JSON.stringify(verdict, null, 2),
    'utf8',
  );
  await fs.writeFile(path.join(outputDir, 'summary.md'), summary, 'utf8');
}

main().catch((error) => {
  process.stderr.write(`${error.stack || error.message}\n`);
  process.exit(1);
});
