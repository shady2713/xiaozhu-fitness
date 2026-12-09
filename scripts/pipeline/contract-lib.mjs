import path from 'node:path';

const ALWAYS_FORBIDDEN_PATHS = [
  '.github/',
  'tests/e2e/regression/',
  'tests/e2e/helpers/',
  'scripts/pipeline/',
  'playwright.config.ts',
  'Dockerfile',
  'nginx.conf',
  'package.json',
  'pnpm-lock.yaml',
  'eslint.config.js',
  'knip.json',
  'tsconfig.json',
  'pubspec.yaml',
  'pubspec.lock',
  'analysis_options.yaml',
];

const BLOAT_ADDITIONS_THRESHOLD = 400;
const BLOAT_FILES_THRESHOLD = 12;
const MIN_SCREENSHOT_BYTES = 500;

function normalizeRepoPath(rawPath) {
  return String(rawPath || '')
    .trim()
    .replace(/^`|`$/g, '')
    .replace(/\\/g, '/')
    .replace(/^\.\//, '')
    .replace(/^\/+/, '');
}

function splitListField(rawValue) {
  const cleaned = String(rawValue || '').trim();
  if (!cleaned || /^(无|none|n\/a|-)$/i.test(cleaned)) {
    return [];
  }
  return cleaned
    .split(/[、,，;；\s]+/)
    .map(normalizeRepoPath)
    .filter(Boolean);
}

function matchPathRule(filePath, rule) {
  const normFile = normalizeRepoPath(filePath);
  const normRule = normalizeRepoPath(rule);
  if (!normRule) {
    return false;
  }
  if (normRule.endsWith('/')) {
    return normFile.startsWith(normRule);
  }
  return normFile === normRule || normFile.startsWith(`${normRule}/`);
}

function extractField(body, labels) {
  const lines = String(body || '').replace(/\r\n/g, '\n').split('\n');
  for (const line of lines) {
    const trimmed = line.replace(/^\s*[-*]\s*/, '').trim();
    for (const label of labels) {
      const re = new RegExp(`^${label}\\s*[：:]\\s*(.+)$`, 'i');
      const match = trimmed.match(re);
      if (match) {
        return match[1].trim();
      }
    }
  }
  return '';
}

function parseAcceptanceTable(body) {
  const lines = String(body || '').replace(/\r\n/g, '\n').split('\n');
  const cases = [];

  for (const line of lines) {
    const trimmed = line.trim();
    if (!trimmed.startsWith('|') || !trimmed.endsWith('|')) {
      continue;
    }
    const cells = trimmed
      .slice(1, -1)
      .split('|')
      .map((cell) => cell.trim());

    if (cells.length < 4) {
      continue;
    }
    if (/^[-:\s]+$/.test(cells[0]) || /^(编号|id)$/i.test(cells[0])) {
      continue;
    }
    const id = cells[0].replace(/^`|`$/g, '').trim();
    if (!/^[A-Za-z][A-Za-z0-9_-]{0,15}$/.test(id)) {
      continue;
    }

    // Supports both 4-column (id|action|expected|baseline) and 6-column (id|fixture|action|expected|baseline|screenshot)
    let fixture = '';
    let action = '';
    let expected = '';
    let baselineCell = '';
    if (cells.length >= 5) {
      fixture = cells[1];
      action = cells[2];
      expected = cells[3];
      baselineCell = cells[4];
    } else {
      action = cells[1];
      expected = cells[2];
      baselineCell = cells[3];
    }

    let baselineExpected = 'unknown';
    if (/^(通过|pass|passed)$/i.test(baselineCell)) {
      baselineExpected = 'pass';
    } else if (/^(失败|fail|failed)$/i.test(baselineCell)) {
      baselineExpected = 'fail';
    }

    cases.push({
      id,
      fixture,
      action,
      expected,
      baselineExpected,
    });
  }

  return cases;
}

export function parseWorkOrderContract(issueBody) {
  const version = extractField(issueBody, ['版本', 'version']) || '1';
  const targetBranch = extractField(issueBody, ['目标分支', 'target branch']) || 'main';
  const allowedPaths = splitListField(
    extractField(issueBody, ['允许改动路径', '允许路径', 'allowed paths']),
  );
  const allowedExistingTests = splitListField(
    extractField(issueBody, ['允许修改的既有测试', '允许修改的老测试', 'allowed existing tests']),
  );
  const declaredForbidden = splitListField(
    extractField(issueBody, ['禁区', '禁止改动', 'forbidden paths']),
  );
  const uiField = extractField(issueBody, ['UI 验收', 'UI验收', 'ui acceptance']);
  const uiAcceptanceRequired = !/不适用|not applicable|false/i.test(uiField);
  const acceptanceCases = parseAcceptanceTable(issueBody);

  const forbiddenPaths = Array.from(
    new Set([...ALWAYS_FORBIDDEN_PATHS, ...declaredForbidden]),
  );

  const errors = [];
  if (allowedPaths.length === 0) {
    errors.push('契约缺少“允许改动路径”');
  }
  if (acceptanceCases.length === 0) {
    errors.push('契约缺少可解析的验收标准表格');
  }
  if (acceptanceCases.some((c) => c.baselineExpected === 'unknown')) {
    errors.push('验收表中存在无法识别的“改前应为”取值（仅允许 通过/失败）');
  }
  if (uiAcceptanceRequired && !acceptanceCases.some((c) => c.baselineExpected === 'pass')) {
    errors.push('Web UI 验收契约必须至少包含 1 条“改前应为：通过”的老功能回归探针');
  }

  return {
    version,
    targetBranch,
    allowedPaths,
    allowedExistingTests,
    forbiddenPaths,
    uiAcceptanceRequired,
    acceptanceCases,
    errors,
  };
}

export function validatePrDiff(prFiles, contract, issueNumber = null) {
  const violations = [];
  let totalAdditions = 0;
  let totalDeletions = 0;

  if (!Array.isArray(prFiles) || prFiles.length === 0) {
    violations.push('PR 未包含任何文件变更');
  }

  for (const file of prFiles || []) {
    const filename = normalizeRepoPath(file.filename);
    const status = String(file.status || 'modified').toLowerCase();
    totalAdditions += Number(file.additions || 0);
    totalDeletions += Number(file.deletions || 0);

    if (!filename || filename.includes('..') || path.isAbsolute(filename)) {
      violations.push(`非法文件路径：${file.filename}`);
      continue;
    }

    if (
      String(file.mode || '') === '120000' ||
      String(file.mode || '') === '160000' ||
      /new file mode (120000|160000)/.test(String(file.patch || ''))
    ) {
      violations.push(`禁止提交符号链接或子模块：${filename}`);
      continue;
    }

    const hitForbidden = contract.forbiddenPaths.find((rule) => matchPathRule(filename, rule));
    if (hitForbidden) {
      violations.push(`触碰禁区 (${hitForbidden})：${filename}`);
      continue;
    }

    const hitAllowed = contract.allowedPaths.some((rule) => matchPathRule(filename, rule));
    if (!hitAllowed) {
      violations.push(`超出允许改动路径：${filename}`);
      continue;
    }

    if (filename.startsWith('tests/e2e/specs/') && issueNumber != null) {
      const expectedSpec = `tests/e2e/specs/issue-${issueNumber}.spec.ts`;
      if (filename !== expectedSpec) {
        violations.push(`新增 UI 验收脚本必须命名为 ${expectedSpec}，实际为 ${filename}`);
        continue;
      }
      if (status !== 'added') {
        violations.push(`本单 UI 验收脚本仅允许新增，当前状态为 ${status}：${filename}`);
        continue;
      }
    }

    const isTestFile =
      filename.startsWith('tests/') ||
      filename.startsWith('test/') ||
      /_test\.dart$/.test(filename) ||
      /\.(test|spec)\.(ts|tsx|js|mjs|cjs)$/.test(filename);
    if (isTestFile && status !== 'added') {
      const isExempt = contract.allowedExistingTests.some((rule) =>
        matchPathRule(filename, rule),
      );
      if (!isExempt) {
        violations.push(`未豁免的既有测试禁止修改/删除 (${status})：${filename}`);
      }
    }
  }

  const fileCount = (prFiles || []).length;
  const bloatWarning =
    totalAdditions > BLOAT_ADDITIONS_THRESHOLD || fileCount > BLOAT_FILES_THRESHOLD;

  return {
    passed: violations.length === 0,
    violations,
    diffSummary: {
      fileCount,
      totalAdditions,
      totalDeletions,
      bloatWarning,
    },
  };
}

function isTargetIssueSpec(specFile, issueNumber) {
  if (issueNumber == null) {
    return true;
  }
  const suffix = `specs/issue-${issueNumber}.spec.ts`;
  return specFile === suffix || specFile.endsWith(`/${suffix}`);
}

function extractPlaywrightResults(playwrightJson, issueNumber = null) {
  const regressionTests = [];
  const caseMap = new Map();

  function walkSuite(suite, parentFile = '') {
    const file = normalizeRepoPath(suite.file || parentFile);
    for (const spec of suite.specs || []) {
      const specFile = normalizeRepoPath(spec.file || file);
      const title = String(spec.title || '');
      const tests = spec.tests || [];
      const passed =
        tests.length > 0 &&
        tests.every((t) => {
          const results = t.results || [];
          const last = results[results.length - 1];
          return last && last.status === 'passed';
        });

      if (specFile.includes('regression/')) {
        regressionTests.push({ title, file: specFile, passed });
      }

      if (isTargetIssueSpec(specFile, issueNumber)) {
        const idMatch = title.match(/^\[?([A-Za-z][A-Za-z0-9_-]{0,15})\]?(?:\s*[:：\- ]|$)/);
        if (idMatch) {
          const caseId = idMatch[1];
          caseMap.set(caseId, { title, file: specFile, passed });
        }
      }
    }

    for (const child of suite.suites || []) {
      walkSuite(child, file);
    }
  }

  for (const suite of playwrightJson?.suites || []) {
    walkSuite(suite, '');
  }

  return { regressionTests, caseMap };
}

function hasNamedScreenshot(fileList, caseId, phase) {
  const target = `${caseId}-${phase}.png`.toLowerCase();
  return (fileList || []).some(
    (entry) =>
      path.basename(normalizeRepoPath(entry.path)).toLowerCase() === target &&
      Number(entry.size || 0) >= MIN_SCREENSHOT_BYTES,
  );
}

function hasFileWithSuffix(fileList, suffix) {
  const lower = suffix.toLowerCase();
  return (fileList || []).some(
    (entry) =>
      normalizeRepoPath(entry.path).toLowerCase().endsWith(lower) &&
      Number(entry.size || 0) > 0,
  );
}

export function evaluateAcceptance({
  contract,
  prFiles,
  issueNumber,
  baselinePlaywrightJson,
  candidatePlaywrightJson,
  baselineFiles = [],
  candidateFiles = [],
  candidateHygienePassed = false,
  mergeConflict = false,
}) {
  const reasons = [...contract.errors];
  const diffCheck = validatePrDiff(prFiles, contract, issueNumber);
  if (!diffCheck.passed) {
    reasons.push(...diffCheck.violations);
  }
  if (mergeConflict) {
    reasons.push('候选分支与最新 main 存在合并冲突，需返工解决冲突');
  }
  if (!candidateHygienePassed) {
    reasons.push('候选代码未通过静态检查、死代码扫描、单元测试或构建门禁');
  }

  const baseParsed = extractPlaywrightResults(baselinePlaywrightJson, issueNumber);
  const candParsed = extractPlaywrightResults(candidatePlaywrightJson, issueNumber);

  let baselineValid = true;
  let candidatePassed = true;
  let evidenceComplete = true;

  if (contract.uiAcceptanceRequired) {
    if (baseParsed.regressionTests.length === 0) {
      baselineValid = false;
      reasons.push('Job 1 基线未运行任何既有回归 UI 用例');
    } else if (baseParsed.regressionTests.some((t) => !t.passed)) {
      baselineValid = false;
      reasons.push('Job 1 基线既有回归 UI 套件存在失败（环境或基线异常）');
    }

    if (candParsed.regressionTests.length === 0) {
      candidatePassed = false;
      reasons.push('Job 2 候选未运行任何既有回归 UI 用例');
    } else if (candParsed.regressionTests.some((t) => !t.passed)) {
      candidatePassed = false;
      reasons.push('Job 2 候选破坏了既有全量回归 UI 套件');
    }

    if (!hasFileWithSuffix(baselineFiles, '.webm')) {
      evidenceComplete = false;
      reasons.push('缺少改前基线 WebM 录屏产物');
    }
    if (!hasFileWithSuffix(candidateFiles, '.webm')) {
      evidenceComplete = false;
      reasons.push('缺少改后候选 WebM 录屏产物');
    }
    if (!hasFileWithSuffix(candidateFiles, 'trace.zip')) {
      evidenceComplete = false;
      reasons.push('缺少改后候选 Playwright Trace 产物');
    }
  }

  const rows = contract.acceptanceCases.map((item) => {
    const baseResult = baseParsed.caseMap.get(item.id);
    const candResult = candParsed.caseMap.get(item.id);

    let baseOk = false;
    let baseText = '缺失';
    if (!contract.uiAcceptanceRequired) {
      baseOk = true;
      baseText = '非 UI 免检';
    } else if (baseResult) {
      baseOk =
        item.baselineExpected === 'pass' ? baseResult.passed : !baseResult.passed;
      baseText = baseResult.passed ? '通过' : '失败';
      if (!baseOk) {
        baselineValid = false;
        reasons.push(
          `基线不符：${item.id} 预期改前「${item.baselineExpected === 'pass' ? '通过' : '失败'}」，实际「${baseText}」`,
        );
      }
    } else {
      baselineValid = false;
      reasons.push(`基线缺少验收用例执行结果：${item.id}`);
    }

    let candOk = false;
    let candText = '缺失';
    if (!contract.uiAcceptanceRequired) {
      candOk = true;
      candText = '非 UI 免检';
    } else if (candResult) {
      candOk = candResult.passed;
      candText = candResult.passed ? '通过' : '失败';
      if (!candOk) {
        candidatePassed = false;
        reasons.push(`候选验收失败：${item.id}`);
      }
    } else {
      candidatePassed = false;
      reasons.push(`候选缺少验收用例执行结果：${item.id}`);
    }

    let screenshotOk = true;
    let screenshotText = '非 UI 免检';
    if (contract.uiAcceptanceRequired) {
      const hasBasePng = hasNamedScreenshot(baselineFiles, item.id, 'baseline');
      const hasCandPng = hasNamedScreenshot(candidateFiles, item.id, 'candidate');
      screenshotOk = hasBasePng && hasCandPng;
      if (screenshotOk) {
        screenshotText = 'baseline + candidate 齐全';
      } else {
        evidenceComplete = false;
        const missing = [];
        if (!hasBasePng) missing.push(`${item.id}-baseline.png`);
        if (!hasCandPng) missing.push(`${item.id}-candidate.png`);
        screenshotText = `缺少 ${missing.join(', ')}`;
        reasons.push(`截图缺项：${missing.join(', ')}`);
      }
    }

    return {
      id: item.id,
      fixture: item.fixture || '-',
      baselineText: `${baseText}（预期：${item.baselineExpected === 'pass' ? '通过' : '失败'}）`,
      candidateText: candText,
      screenshotText,
      passed: baseOk && candOk && screenshotOk,
    };
  });

  const checks = {
    contractValid: contract.errors.length === 0,
    scopeClean: diffCheck.passed,
    hygieneClean: candidateHygienePassed && !mergeConflict,
    baselineValid,
    candidatePassed,
    evidenceComplete,
  };

  const passed = Object.values(checks).every(Boolean);

  return {
    passed,
    checks,
    rows,
    reasons,
    diffSummary: diffCheck.diffSummary,
    regressionSummary: {
      baselineTotal: baseParsed.regressionTests.length,
      baselinePassed: baseParsed.regressionTests.filter((t) => t.passed).length,
      candidateTotal: candParsed.regressionTests.length,
      candidatePassed: candParsed.regressionTests.filter((t) => t.passed).length,
    },
  };
}
