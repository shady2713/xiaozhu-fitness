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

test.describe('Issue #11: MIT Continuous Silhouette & 3-Layer Sculpted MuscleMap', () => {
  test('A1: Exercises tab displays upgraded MIT silhouette stage for male back with soft highlight and filtered count', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      await bySemanticsId(page, 'nav-tab-exercises').click();
      await expect(bySemanticsId(page, 'page-title-exercises')).toContainText('动作库');

      const stage = bySemanticsId(page, 'exercises-anatomy-stage');
      await expect(stage).toBeVisible();
      const stageBox = await stage.boundingBox();
      expect(stageBox).not.toBeNull();
      expect(stageBox!.height).toBeGreaterThanOrEqual(310);

      await bySemanticsId(page, 'exercises-gender-male').click();
      await bySemanticsId(page, 'exercises-side-back').click();
      await bySemanticsId(page, 'exercises-filter-back').click();

      const muscleMap = bySemanticsId(page, 'exercises-muscle-map');
      await expect(muscleMap).toBeVisible();
      await expect(muscleMap).toContainText('MIT连续轮廓');
      await expect(muscleMap).toContainText('男性背面肌群图');
      await expect(muscleMap).toContainText('已选：背');

      const selectionLabel = bySemanticsId(page, 'exercises-map-selection-label');
      await expect(selectionLabel).toContainText('背');
      await expect(selectionLabel).toContainText('个动作');
      await expect(bySemanticsId(page, 'exercise-item-incline-pushup')).toHaveCount(0);
    } finally {
      await captureEvidence(page, 'A1');
    }

    monitor.assertClean();
  });

  test('A2: switches smoothly across all 4 gender/side views and updates glutes/chest muscle selection cleanly', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      await bySemanticsId(page, 'nav-tab-exercises').click();
      const muscleMap = bySemanticsId(page, 'exercises-muscle-map');
      await expect(muscleMap).toBeVisible();

      // Check male front -> male back -> female back -> female front
      await bySemanticsId(page, 'exercises-gender-male').click();
      await bySemanticsId(page, 'exercises-side-front').click();
      await expect(muscleMap).toContainText(/男性正面肌群图.*MIT连续轮廓/);

      await bySemanticsId(page, 'exercises-side-back').click();
      await expect(muscleMap).toContainText(/男性背面肌群图.*MIT连续轮廓/);

      await bySemanticsId(page, 'exercises-gender-female').click();
      await expect(muscleMap).toContainText(/女性背面肌群图.*MIT连续轮廓/);

      await bySemanticsId(page, 'exercises-side-front').click();
      await expect(muscleMap).toContainText(/女性正面肌群图.*MIT连续轮廓/);

      const mapBox = await muscleMap.boundingBox();
      expect(mapBox).not.toBeNull();
      expect(mapBox!.x).toBeGreaterThanOrEqual(0);
      expect(mapBox!.x + mapBox!.width).toBeLessThanOrEqual(390);

      // Filter glutes -> auto-syncs to back view with clear feedback
      await bySemanticsId(page, 'exercises-filter-glutes').click();
      await expect(bySemanticsId(page, 'exercises-map-selection-label')).toContainText('臀');
      await expect(muscleMap).toContainText(/女性背面肌群图.*已选：臀.*MIT连续轮廓/);
      await expect(bySemanticsId(page, 'exercise-item-glute-bridge')).toBeVisible();

      // Switch to female front and filter chest
      await bySemanticsId(page, 'exercises-filter-chest').click();
      await expect(bySemanticsId(page, 'exercises-map-selection-label')).toContainText('胸');
      await expect(muscleMap).toContainText(/女性正面肌群图.*已选：胸.*MIT连续轮廓/);
      await expect(bySemanticsId(page, 'exercise-item-incline-pushup')).toBeVisible();
    } finally {
      await captureEvidence(page, 'A2');
    }

    monitor.assertClean();
  });

  test('A3: verifies dual MIT silhouette heatmaps on Progress and Exercises across light and dark themes', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      // Light theme Progress heatmaps
      await bySemanticsId(page, 'nav-tab-progress').click();
      await expect(bySemanticsId(page, 'page-title-progress')).toContainText('蜕变');
      const frontMap = bySemanticsId(page, 'progress-muscle-front');
      const backMap = bySemanticsId(page, 'progress-muscle-back');
      await expect(frontMap).toBeVisible();
      await expect(backMap).toBeVisible();
      await expect(frontMap).toHaveAttribute('aria-label', /MIT连续轮廓/);
      await expect(backMap).toHaveAttribute('aria-label', /MIT连续轮廓/);

      // Enable dark mode from Profile tab
      await bySemanticsId(page, 'nav-tab-profile').click();
      await expect(bySemanticsId(page, 'page-title-profile')).toContainText('我的');
      const darkSwitch = bySemanticsId(page, 'profile-dark-mode-switch');
      await darkSwitch.scrollIntoViewIfNeeded();
      await darkSwitch.click();
      await expect(bySemanticsId(page, 'profile-dark-mode-status')).toContainText('深色暖可可');

      // Check Exercises stage in dark theme
      await bySemanticsId(page, 'nav-tab-exercises').click();
      await expect(bySemanticsId(page, 'exercises-anatomy-stage')).toBeVisible();
      await expect(bySemanticsId(page, 'exercises-muscle-map')).toContainText('MIT连续轮廓');

      // Return to Progress tab in dark theme for final visual evidence
      await bySemanticsId(page, 'nav-tab-progress').click();
      await expect(frontMap).toBeVisible();
      await expect(backMap).toBeVisible();
      await expect(frontMap).toHaveAttribute('aria-label', /MIT连续轮廓/);
      await expect(backMap).toHaveAttribute('aria-label', /MIT连续轮廓/);
    } finally {
      await captureEvidence(page, 'A3');
    }

    monitor.assertClean();
  });

  test('A4: baseline regression probe verifies exercise search, detail sheet, and Today main shell', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      await bySemanticsId(page, 'nav-tab-exercises').click();
      await expect(bySemanticsId(page, 'page-title-exercises')).toContainText('动作库');

      await fillSemanticsInput(page, 'exercises-search-input', '臀桥');
      const gluteBridge = bySemanticsId(page, 'exercise-item-glute-bridge');
      await expect(gluteBridge).toBeVisible();
      await gluteBridge.click();

      await expect(bySemanticsId(page, 'exercise-detail-sheet')).toBeVisible();
      await expect(bySemanticsId(page, 'exercise-detail-title')).toContainText('臀桥');
      await expect(bySemanticsId(page, 'exercise-detail-steps')).toBeVisible();

      await bySemanticsId(page, 'exercise-detail-close').click();
      await expect(bySemanticsId(page, 'exercise-detail-sheet')).toBeHidden();

      await bySemanticsId(page, 'nav-tab-today').click();
      await expect(bySemanticsId(page, 'app-title')).toContainText('小主轻健身');
      await expect(bySemanticsId(page, 'today-start-workout-button')).toBeVisible();
    } finally {
      await captureEvidence(page, 'A4');
    }

    monitor.assertClean();
  });
});
