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

test.describe('Issue #20: Plan State Consistency, Create vs Edit Mode, NaN Guard & 2-4 Week Weight Window', () => {
  test('A1: blank create mode generates per-day default titles for Thu/Fri and setting completed day as rest removes rest+completed conflict', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      // Open Plan Manager from Today
      await bySemanticsId(page, 'today-manage-plan-button').click();
      await expect(bySemanticsId(page, 'plan-manager-page')).toBeVisible();
      await expect(bySemanticsId(page, 'plan-manager-summary')).toContainText(
        '每周 5 练 · 已完成 2 练',
      );

      // Tap top "新建计划" -> opens blank create mode without pre-loading existing day session
      await bySemanticsId(page, 'plan-create-new-button').click();
      await expect(bySemanticsId(page, 'plan-editor-page')).toBeVisible();
      await expect(bySemanticsId(page, 'plan-editor-heading')).toContainText('新建计划');
      await expect(bySemanticsId(page, 'plan-editor-selected-0')).toHaveCount(0);
      await expect(bySemanticsId(page, 'plan-editor-set-rest-button')).toHaveCount(0);

      // Pre-selected Thursday (first rest day) + multi-select Friday with empty title
      await expect(bySemanticsId(page, 'plan-editor-title-value')).toContainText(
        '默认：周四自定义训练',
      );
      await bySemanticsId(page, 'plan-editor-day-4').click();
      await expect(bySemanticsId(page, 'plan-editor-title-value')).toContainText(
        '周四自定义训练 / 周五自定义训练',
      );

      // Pick 1 exercise and save with blank title
      await bySemanticsId(page, 'plan-editor-open-picker-button').click();
      await expect(bySemanticsId(page, 'plan-exercise-picker')).toBeVisible();
      await bySemanticsId(page, 'plan-picker-filter-core').click();
      await bySemanticsId(page, 'plan-picker-item-dead-bug').click();
      await bySemanticsId(page, 'plan-picker-confirm-button').click();
      await bySemanticsId(page, 'plan-editor-save-button').click();

      // Verify per-day default titles on Thursday and Friday cards
      await expect(bySemanticsId(page, 'plan-manager-page')).toBeVisible();
      const thuTitle = bySemanticsId(page, 'plan-day-title-3');
      await thuTitle.scrollIntoViewIfNeeded();
      await expect(thuTitle).toContainText('周四自定义训练');
      const friTitle = bySemanticsId(page, 'plan-day-title-4');
      await friTitle.scrollIntoViewIfNeeded();
      await expect(friTitle).toContainText('周五自定义训练');

      // Set completed Monday (day 0) to rest -> no "休息日 + 已完成" contradiction and completed count drops to 1
      const monRestBtn = bySemanticsId(page, 'plan-day-rest-0');
      await monRestBtn.scrollIntoViewIfNeeded();
      await monRestBtn.click();

      const monTitle = bySemanticsId(page, 'plan-day-title-0');
      await expect(monTitle).toContainText('休息日');
      await expect(bySemanticsId(page, 'plan-day-completed-0')).toHaveCount(0);
      await expect(bySemanticsId(page, 'plan-manager-summary')).toContainText(
        '每周 5 练 · 已完成 1 练',
      );
    } finally {
      await captureEvidence(page, 'A1');
    }

    monitor.assertClean();
  });

  test('A2: intercepts NaN in body metrics sheet without crashing and deduplicates same-day weight logs in 2-4 week window', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      // Open Profile -> Body Metrics sheet and test NaN rejection on height and weight
      await bySemanticsId(page, 'nav-tab-profile').click();
      await expect(bySemanticsId(page, 'page-title-profile')).toContainText('我的');
      await bySemanticsId(page, 'metric-height').click();
      await expect(bySemanticsId(page, 'body-metrics-sheet')).toBeVisible();

      await fillFlutterInput(page, 'body-metrics-height-input', 'NaN');
      await bySemanticsId(page, 'body-metrics-save-button').click();
      await expect(bySemanticsId(page, 'body-metrics-sheet')).toBeVisible();
      await expect(bySemanticsId(page, 'body-metrics-error')).toContainText('身高请填 100–230 cm');

      await fillFlutterInput(page, 'body-metrics-height-input', '164');
      await fillFlutterInput(page, 'body-metrics-weight-input', 'NaN');
      await bySemanticsId(page, 'body-metrics-save-button').click();
      await expect(bySemanticsId(page, 'body-metrics-sheet')).toBeVisible();
      await expect(bySemanticsId(page, 'body-metrics-error')).toContainText('体重请填 30–250 kg');

      await bySemanticsId(page, 'sheet-close-button').click();
      await expect(bySemanticsId(page, 'body-metrics-sheet')).toBeHidden();

      // Switch to Progress tab -> verify 2-4 week (28-day) window caption and same-day dedup
      await bySemanticsId(page, 'nav-tab-progress').click();
      await expect(bySemanticsId(page, 'page-title-progress')).toContainText('蜕变');

      const windowCaption = bySemanticsId(page, 'progress-weight-window-caption');
      await windowCaption.scrollIntoViewIfNeeded();
      await expect(windowCaption).toContainText('近 2–4 周窗口（最多 28 天）');
      await expect(windowCaption).toContainText('已记 6 天');

      // Log same-day weight twice (54.0 -> 53.8): updates in place without duplicating day count
      const addWeightBtn = bySemanticsId(page, 'progress-add-weight-button');
      await addWeightBtn.scrollIntoViewIfNeeded();
      await addWeightBtn.click();
      await expect(bySemanticsId(page, 'weight-log-sheet')).toBeVisible();
      await fillFlutterInput(page, 'weight-log-input', '54.0');
      await bySemanticsId(page, 'weight-log-save-button').click();
      await expect(bySemanticsId(page, 'progress-current-weight')).toContainText('54.0 kg');
      await expect(windowCaption).toContainText('已记 6 天');

      await addWeightBtn.click();
      await expect(bySemanticsId(page, 'weight-log-sheet')).toBeVisible();
      await fillFlutterInput(page, 'weight-log-input', '53.8');
      await bySemanticsId(page, 'weight-log-save-button').click();
      await expect(bySemanticsId(page, 'progress-current-weight')).toContainText('53.8 kg');
      await expect(windowCaption).toContainText('已记 6 天');
    } finally {
      await captureEvidence(page, 'A2');
    }

    monitor.assertClean();
  });

  test('A3: baseline regression probe verifies Today shell, week strip switching, and Progress muscle heat map', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      await expect(bySemanticsId(page, 'app-title')).toContainText('小主轻健身');
      await expect(bySemanticsId(page, 'shell-welcome-card')).toBeVisible();
      await expect(bySemanticsId(page, 'today-hero-title')).toContainText('臀腿唤醒');

      // Switch day on week strip to Friday and back to Wednesday
      await bySemanticsId(page, 'today-week-day-4').click();
      await expect(bySemanticsId(page, 'today-hero-title')).toContainText('上肢轻力量');
      await bySemanticsId(page, 'today-week-day-2').click();
      await expect(bySemanticsId(page, 'today-hero-title')).toContainText('臀腿唤醒');

      // Verify Progress dual muscle heat map
      await bySemanticsId(page, 'nav-tab-progress').click();
      await expect(bySemanticsId(page, 'page-title-progress')).toContainText('蜕变');
      await expect(bySemanticsId(page, 'progress-muscle-front')).toBeVisible();
      await expect(bySemanticsId(page, 'progress-muscle-back')).toBeVisible();
      await expect(bySemanticsId(page, 'progress-heat-summary')).toContainText('已激活');
    } finally {
      await captureEvidence(page, 'A3');
    }

    monitor.assertClean();
  });
});
