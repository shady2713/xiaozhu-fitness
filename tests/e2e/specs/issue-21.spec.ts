import { expect, test, type Locator, type Page } from '@playwright/test';
import {
  attachCleanMonitor,
  bySemanticsId,
  captureEvidence,
  waitForFlutterApp,
} from '../helpers/acceptance';

async function fillFlutterInput(
  page: Page,
  semanticsId: string,
  value: string,
): Promise<void> {
  const container: Locator = bySemanticsId(page, semanticsId);
  await expect(container).toBeVisible({ timeout: 5_000 });
  const input: Locator = container
    .locator('input:not([disabled]), textarea:not([disabled])')
    .first();
  if ((await input.count()) > 0) {
    await input.click();
    await expect(input).toHaveAttribute('form', /.+/, { timeout: 1_500 }).catch(() => {});
    await input.fill('');
    await input.fill(value);
  } else {
    await container.click();
    await page.keyboard.press('ControlOrMeta+A');
    await page.keyboard.press('Backspace');
    await page.keyboard.insertText(value);
  }
}

async function expectFlutterInputValue(
  page: Page,
  semanticsId: string,
  expected: string,
): Promise<void> {
  const container: Locator = bySemanticsId(page, semanticsId);
  await expect(container).toBeVisible({ timeout: 5_000 });
  const input: Locator = container
    .locator('input:not([disabled]), textarea:not([disabled])')
    .first();
  if ((await input.count()) > 0) {
    await input.click();
    await expect(input).toHaveValue(expected);
  } else if (expected.length === 0) {
    await expect(container).toHaveText('');
  } else {
    await expect(container).toContainText(expected);
  }
}

test.describe('Issue #21: BYOK Protocol Isolation, HTTPS & Credential Clearing, Privacy Boundary & Coach Review', () => {
  test('A1: switches protocol Base URL cleanly from OpenAI to Gemini, blocks non-local http://, shows data outbound disclosure, and clears saved credentials', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      // Enter Profile -> BYOK config sheet
      await bySemanticsId(page, 'nav-tab-profile').click();
      await expect(bySemanticsId(page, 'page-title-profile')).toContainText('我的');
      const byokRow = bySemanticsId(page, 'profile-row-byok');
      await byokRow.scrollIntoViewIfNeeded();
      await byokRow.click();
      await expect(bySemanticsId(page, 'byok-config-sheet')).toBeVisible();

      // Verify outbound profile data disclosure and Web storage boundary
      const privacyNotice = bySemanticsId(page, 'byok-privacy-notice');
      await expect(privacyNotice).toBeVisible();
      await expect(privacyNotice).toContainText('身高/体重/目标/伤病限制与器材偏好');
      await expect(privacyNotice).toContainText('浏览器本地存储');

      // Fill OpenAI-compatible custom endpoint & model, then switch to Gemini protocol
      await fillFlutterInput(page, 'byok-baseurl-input', 'https://api.deepseek.com/v1');
      await fillFlutterInput(page, 'byok-model-input', 'deepseek-chat');
      await fillFlutterInput(page, 'byok-apikey-input', 'sk-e2e-placeholder-001');

      await bySemanticsId(page, 'byok-provider-gemini').click();
      await expectFlutterInputValue(
        page,
        'byok-baseurl-input',
        'https://generativelanguage.googleapis.com/v1beta',
      );
      await expectFlutterInputValue(page, 'byok-model-input', 'gemini-2.5-flash');

      // Switch back to OpenAI -> restores saved OpenAI endpoint, then back to Gemini
      await bySemanticsId(page, 'byok-provider-openai').click();
      await expectFlutterInputValue(page, 'byok-baseurl-input', 'https://api.deepseek.com/v1');
      await expectFlutterInputValue(page, 'byok-model-input', 'deepseek-chat');
      await bySemanticsId(page, 'byok-provider-gemini').click();
      await expectFlutterInputValue(
        page,
        'byok-baseurl-input',
        'https://generativelanguage.googleapis.com/v1beta',
      );

      // Attempt to save non-local plaintext http:// endpoint -> blocked with clear error
      await fillFlutterInput(page, 'byok-baseurl-input', 'http://insecure.example.com/v1');
      await bySemanticsId(page, 'byok-save-button').click();
      await expect(bySemanticsId(page, 'byok-config-sheet')).toBeVisible();
      await expect(bySemanticsId(page, 'byok-error-text')).toContainText('禁止使用明文 http://');

      // Save valid HTTPS Gemini config, then reopen and clear saved credentials
      await fillFlutterInput(
        page,
        'byok-baseurl-input',
        'https://generativelanguage.googleapis.com/v1beta',
      );
      await bySemanticsId(page, 'byok-save-button').click();
      await expect(bySemanticsId(page, 'byok-config-sheet')).toBeHidden();
      await expect(byokRow).toContainText('BYOK · Gemini 原生');

      await byokRow.click();
      await expect(bySemanticsId(page, 'byok-config-sheet')).toBeVisible();
      await bySemanticsId(page, 'byok-clear-credentials-button').click();

      await expect(bySemanticsId(page, 'byok-feedback-text')).toContainText('已彻底清除');
      await expect(bySemanticsId(page, 'byok-status-text')).toContainText('本地兜底');
      await expectFlutterInputValue(page, 'byok-apikey-input', '');
    } finally {
      await captureEvidence(page, 'A1');
    }

    monitor.assertClean();
  });

  test('A2: verifies AI Coach BYOK privacy boundary hint, credential clearing fallback state, and workout review flow', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      // Navigate to AI Coach and verify local fallback privacy boundary hint
      await bySemanticsId(page, 'nav-tab-coach').click();
      await expect(bySemanticsId(page, 'page-title-coach')).toContainText('AI 私教');
      const boundaryHint = bySemanticsId(page, 'coach-privacy-boundary-hint');
      await expect(boundaryHint).toBeVisible();
      await expect(boundaryHint).toContainText('本地兜底');
      await expect(boundaryHint).toContainText('零外部请求');

      // Open BYOK sheet from Coach mode badge, enable valid HTTPS config, then clear it
      await bySemanticsId(page, 'coach-mode-badge').click();
      await expect(bySemanticsId(page, 'byok-config-sheet')).toBeVisible();
      await expect(bySemanticsId(page, 'byok-privacy-notice')).toContainText(
        '身高/体重/目标/伤病限制与器材偏好',
      );

      await fillFlutterInput(page, 'byok-baseurl-input', 'https://api.openai.com/v1');
      await fillFlutterInput(page, 'byok-model-input', 'gpt-4o-mini');
      await fillFlutterInput(page, 'byok-apikey-input', 'sk-e2e-placeholder-002');
      await bySemanticsId(page, 'byok-save-button').click();

      await expect(bySemanticsId(page, 'coach-mode-badge')).toContainText('BYOK · OpenAI 兼容');
      await expect(boundaryHint).toContainText('提问将携带同步档案与最近训练摘要');

      await bySemanticsId(page, 'coach-mode-badge').click();
      await expect(bySemanticsId(page, 'byok-config-sheet')).toBeVisible();
      await bySemanticsId(page, 'byok-clear-credentials-button').click();
      await expect(bySemanticsId(page, 'byok-feedback-text')).toContainText('已彻底清除');
      await bySemanticsId(page, 'byok-sheet-close').click();
      await expect(bySemanticsId(page, 'byok-config-sheet')).toBeHidden();

      await expect(bySemanticsId(page, 'coach-mode-badge')).toContainText('本地兜底');
      await expect(boundaryHint).toContainText('零外部请求');

      // Trigger workout review quick chip in local fallback mode
      const reviewChip = bySemanticsId(page, 'coach-quick-review');
      await reviewChip.scrollIntoViewIfNeeded();
      await reviewChip.click();

      const reviewReply = bySemanticsId(page, 'coach-msg-ai').last();
      await expect(reviewReply).toBeVisible();
      await expect(reviewReply).toContainText('核心稳定');
      await expect(reviewReply).toContainText('18 分钟');
      await expect(reviewReply).toContainText('连续轻打卡 12 天');
    } finally {
      await captureEvidence(page, 'A2');
    }

    monitor.assertClean();
  });

  test('A3: baseline regression probe verifies local RAG protein Q&A and off-topic domain guardrail in AI Coach', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      await bySemanticsId(page, 'nav-tab-coach').click();
      await expect(bySemanticsId(page, 'page-title-coach')).toContainText('AI 私教');
      await expect(bySemanticsId(page, 'coach-mode-badge')).toContainText('本地兜底');

      const proteinChip = bySemanticsId(page, 'coach-quick-protein');
      await expect(proteinChip).toBeVisible();
      await proteinChip.click();

      const aiReply = bySemanticsId(page, 'coach-msg-ai').last();
      await expect(aiReply).toBeVisible();
      await expect(aiReply).toContainText('54.2 kg');
      await expect(aiReply).toContainText('本地知识库 · 营养 N-01');

      const stockChip = bySemanticsId(page, 'coach-quick-stock');
      await expect(stockChip).toBeVisible();
      await stockChip.click();

      const guardReply = bySemanticsId(page, 'coach-msg-guard').last();
      await expect(guardReply).toBeVisible();
      await expect(guardReply).toContainText('领域护栏 · 本地规则');
    } finally {
      await captureEvidence(page, 'A3');
    }

    monitor.assertClean();
  });
});
