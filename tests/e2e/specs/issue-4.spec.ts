import { expect, test, type Locator, type Page } from '@playwright/test';
import {
  attachCleanMonitor,
  bySemanticsId,
  captureEvidence,
  waitForFlutterApp,
} from '../helpers/acceptance';

async function fillSemanticsInput(
  page: Page,
  identifier: string,
  value: string,
): Promise<void> {
  const container: Locator = bySemanticsId(page, identifier);
  await expect(container).toBeVisible();
  const innerInput = container.locator('input, textarea').first();
  if ((await innerInput.count()) > 0) {
    await innerInput.click();
    await innerInput.fill(value);
  } else {
    await container.click();
    await page.keyboard.press('ControlOrMeta+A');
    await page.keyboard.type(value);
  }
}

test.describe('Issue #4: MIT MuscleMap & Curated Chinese Exercise Library', () => {
  test('A1: switches gender/side on MuscleMap and filters exercises by chest and glutes', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      await bySemanticsId(page, 'nav-tab-exercises').click();
      await expect(bySemanticsId(page, 'page-title-exercises')).toContainText('动作库');
      await expect(bySemanticsId(page, 'exercises-muscle-map')).toBeVisible();

      await bySemanticsId(page, 'exercises-gender-male').click();
      await bySemanticsId(page, 'exercises-side-back').click();

      await bySemanticsId(page, 'exercises-filter-glutes').click();
      await expect(bySemanticsId(page, 'exercises-map-selection-label')).toContainText('臀');
      await expect(bySemanticsId(page, 'exercise-item-glute-bridge')).toBeVisible();
      await expect(bySemanticsId(page, 'exercise-item-incline-pushup')).toHaveCount(0);

      await bySemanticsId(page, 'exercises-gender-female').click();
      await bySemanticsId(page, 'exercises-filter-chest').click();
      await expect(bySemanticsId(page, 'exercises-map-selection-label')).toContainText('胸');
      await expect(bySemanticsId(page, 'exercise-item-incline-pushup')).toBeVisible();
      await expect(bySemanticsId(page, 'exercise-item-glute-bridge')).toHaveCount(0);
    } finally {
      await captureEvidence(page, 'A1');
    }

    monitor.assertClean();
  });

  test('A2: toggles owned-equipment switch and filters exercises by search keyword', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      await bySemanticsId(page, 'nav-tab-exercises').click();
      await expect(bySemanticsId(page, 'exercises-owned-only-switch')).toBeVisible();

      await fillSemanticsInput(page, 'exercises-search-input', '杠铃卧推');
      await expect(bySemanticsId(page, 'exercises-empty-state')).toBeVisible();
      await expect(bySemanticsId(page, 'exercise-item-bench-press')).toHaveCount(0);

      await bySemanticsId(page, 'exercises-owned-only-switch').click();
      await expect(bySemanticsId(page, 'exercise-item-bench-press')).toBeVisible();

      await bySemanticsId(page, 'exercises-search-clear').click();
      await fillSemanticsInput(page, 'exercises-search-input', '哑铃地板卧推');
      await expect(bySemanticsId(page, 'exercise-item-db-floor-press')).toBeVisible();
      await expect(bySemanticsId(page, 'exercise-item-bench-press')).toHaveCount(0);
    } finally {
      await captureEvidence(page, 'A2');
    }

    monitor.assertClean();
  });

  test('A3: opens exercise detail sheet with steps and alternatives and navigates to AI Coach context', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      await bySemanticsId(page, 'nav-tab-exercises').click();
      await bySemanticsId(page, 'exercises-filter-glutes').click();
      await bySemanticsId(page, 'exercise-item-glute-bridge').click();

      await expect(bySemanticsId(page, 'exercise-detail-sheet')).toBeVisible();
      await expect(bySemanticsId(page, 'exercise-detail-title')).toContainText('臀桥');
      await expect(bySemanticsId(page, 'exercise-detail-steps')).toBeVisible();

      const alternatives = bySemanticsId(page, 'exercise-detail-alternatives');
      await alternatives.scrollIntoViewIfNeeded();
      await expect(alternatives).toBeVisible();

      await bySemanticsId(page, 'exercise-ask-coach-button').click();
      await expect(bySemanticsId(page, 'page-title-coach')).toContainText('AI 私教');
      await expect(bySemanticsId(page, 'coach-context-banner')).toContainText('正在问：臀桥');
    } finally {
      await captureEvidence(page, 'A3');
    }

    monitor.assertClean();
  });

  test('A4: baseline regression probe verifies 4-tab navigation, Profile summary, and Today readiness toggle', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      await bySemanticsId(page, 'nav-tab-progress').click();
      await expect(bySemanticsId(page, 'page-title-progress')).toContainText('蜕变');

      await bySemanticsId(page, 'nav-tab-exercises').click();
      await expect(bySemanticsId(page, 'page-title-exercises')).toContainText('动作库');

      await bySemanticsId(page, 'nav-tab-coach').click();
      await expect(bySemanticsId(page, 'page-title-coach')).toContainText('AI 私教');

      await bySemanticsId(page, 'nav-tab-profile').click();
      await expect(bySemanticsId(page, 'page-title-profile')).toContainText('我的');
      await expect(bySemanticsId(page, 'profile-nickname')).toContainText('小主体验官');
      await expect(bySemanticsId(page, 'profile-row-limitations')).toContainText('膝关节');
      await expect(bySemanticsId(page, 'profile-row-equipment')).toContainText('3 件');

      await bySemanticsId(page, 'nav-tab-today').click();
      await expect(bySemanticsId(page, 'app-title')).toContainText('小主轻健身');
      await expect(bySemanticsId(page, 'daily-goal-chip')).toContainText('每日轻目标 15 分钟');
      await expect(bySemanticsId(page, 'readiness-status')).toContainText('当前状态：待热身启动');

      const toggleButton = bySemanticsId(page, 'readiness-toggle-button');
      await toggleButton.click();
      await expect(bySemanticsId(page, 'readiness-status')).toContainText('当前状态：今日已就绪');

      await toggleButton.click();
      await expect(bySemanticsId(page, 'readiness-status')).toContainText('当前状态：待热身启动');
    } finally {
      await captureEvidence(page, 'A4');
    }

    monitor.assertClean();
  });
});
