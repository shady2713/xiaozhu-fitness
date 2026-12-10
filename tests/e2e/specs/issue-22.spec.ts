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

  await expect(async () => {
    const innerInput = container.locator('input:not([disabled]), textarea:not([disabled])').first();
    if ((await innerInput.count()) > 0) {
      await innerInput.click();
      await expect(innerInput).toHaveAttribute('form', /.+/, { timeout: 1_500 }).catch(() => {});
      await innerInput.fill('');
      await innerInput.fill(value);
      await expect(innerInput).toHaveValue(value, { timeout: 1_500 });
    } else {
      await container.click();
      await page.keyboard.press('ControlOrMeta+A');
      await page.keyboard.press('Backspace');
      await page.keyboard.insertText(value);
    }
  }).toPass({ timeout: 10_000, intervals: [200, 300, 500] });
}

test.describe('Issue #22: Joint-Safe Alternatives, Approximate GIF Badge & Multi-Keyword Search', () => {
  test('A1: multi-keyword reverse search finds dumbbell glute exercises and db-reverse-lunge shows only knee-safe alternatives', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      await bySemanticsId(page, 'nav-tab-exercises').click();
      await expect(bySemanticsId(page, 'page-title-exercises')).toContainText('动作库');

      // Multi-keyword reverse-order search across equipment + muscle group
      await fillSemanticsInput(page, 'exercises-search-input', '哑铃 臀');
      await expect(bySemanticsId(page, 'exercise-item-db-glute-bridge')).toBeVisible();
      await expect(bySemanticsId(page, 'exercise-item-db-romanian-deadlift')).toBeVisible();

      // Open db-reverse-lunge (conflicts with knee limitation enabled in fitness-starter@1)
      await fillSemanticsInput(page, 'exercises-search-input', '哑铃后撤弓步蹲');
      const lungeRow = bySemanticsId(page, 'exercise-item-db-reverse-lunge');
      await expect(lungeRow).toBeVisible();
      await lungeRow.click();

      await expect(bySemanticsId(page, 'exercise-detail-sheet')).toBeVisible();
      await expect(bySemanticsId(page, 'exercise-detail-title')).toContainText('哑铃后撤弓步蹲');

      const alternativesCard = bySemanticsId(page, 'exercise-detail-alternatives');
      await alternativesCard.scrollIntoViewIfNeeded();
      await expect(alternativesCard).toBeVisible();
      await expect(alternativesCard.locator('[flt-semantics-identifier^="exercise-alt-"]')).toHaveCount(3);
      await expect(alternativesCard).not.toContainText('留意护关节');

      // Previously conflicting knee alternatives must be strictly excluded
      await expect(bySemanticsId(page, 'exercise-alt-reverse-lunge')).toHaveCount(0);
      await expect(bySemanticsId(page, 'exercise-alt-bulgarian-split-squat')).toHaveCount(0);
      await expect(bySemanticsId(page, 'exercise-alt-split-squat')).toHaveCount(0);
    } finally {
      await captureEvidence(page, 'A1');
    }

    monitor.assertClean();
  });

  test('A2: approximate demonstration exercises clearly display approximate reference notice on GIF player', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      await bySemanticsId(page, 'nav-tab-exercises').click();
      await expect(bySemanticsId(page, 'page-title-exercises')).toContainText('动作库');

      // Check Wall Angel (bodyweight)
      await fillSemanticsInput(page, 'exercises-search-input', '靠墙天使展肩');
      const wallAngelRow = bySemanticsId(page, 'exercise-item-wall-angel');
      await expect(wallAngelRow).toBeVisible();
      await wallAngelRow.click();

      await expect(bySemanticsId(page, 'exercise-detail-sheet')).toBeVisible();
      await expect(bySemanticsId(page, 'exercise-detail-title')).toContainText('靠墙天使展肩');
      await expect(bySemanticsId(page, 'exercise-gif-player')).toBeVisible();

      const approxBadge = bySemanticsId(page, 'exercise-gif-approximate-badge');
      await expect(approxBadge).toBeVisible();
      await expect(approxBadge).toContainText('近似动作参考');

      // Close sheet and toggle off owned-only filter to open Dumbbell Pullover (requires bench)
      await bySemanticsId(page, 'exercise-detail-close').click();
      await expect(bySemanticsId(page, 'exercise-detail-sheet')).toBeHidden();

      await bySemanticsId(page, 'exercises-owned-only-switch').click();
      await fillSemanticsInput(page, 'exercises-search-input', '哑铃仰卧上拉');
      const pulloverRow = bySemanticsId(page, 'exercise-item-db-pullover');
      await expect(pulloverRow).toBeVisible();
      await pulloverRow.click();

      await expect(bySemanticsId(page, 'exercise-detail-sheet')).toBeVisible();
      await expect(bySemanticsId(page, 'exercise-detail-title')).toContainText('哑铃仰卧上拉');
      await expect(bySemanticsId(page, 'exercise-gif-player')).toBeVisible();
      await expect(approxBadge).toBeVisible();
      await expect(approxBadge).toContainText('近似动作参考');
    } finally {
      await captureEvidence(page, 'A2');
    }

    monitor.assertClean();
  });

  test('A3: baseline regression probe verifies MIT anatomy map toggles, Back filter, and Glute Bridge GIF player', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      await bySemanticsId(page, 'nav-tab-exercises').click();
      await expect(bySemanticsId(page, 'page-title-exercises')).toContainText('动作库');

      // Toggle gender and front/back views on MIT anatomy map
      await bySemanticsId(page, 'exercises-gender-male').click();
      await bySemanticsId(page, 'exercises-gender-female').click();
      await bySemanticsId(page, 'exercises-side-back').click();
      await bySemanticsId(page, 'exercises-side-front').click();

      // Filter by Back muscle group
      await bySemanticsId(page, 'exercises-filter-back').click();
      const selectionLabel = bySemanticsId(page, 'exercises-map-selection-label');
      await expect(selectionLabel).toContainText('背');
      await expect(selectionLabel).toContainText('个动作');
      await expect(bySemanticsId(page, 'exercise-item-incline-pushup')).toHaveCount(0);

      // Reset to All, search Glute Bridge, and verify GIF player
      await bySemanticsId(page, 'exercises-filter-all').click();
      await fillSemanticsInput(page, 'exercises-search-input', '臀桥');
      const gluteBridgeRow = bySemanticsId(page, 'exercise-item-glute-bridge');
      await expect(gluteBridgeRow).toBeVisible();
      await gluteBridgeRow.click();

      await expect(bySemanticsId(page, 'exercise-detail-sheet')).toBeVisible();
      await expect(bySemanticsId(page, 'exercise-detail-title')).toContainText('臀桥');

      const gifPlayer = bySemanticsId(page, 'exercise-gif-player');
      await expect(gifPlayer).toBeVisible();
      await expect(gifPlayer).toHaveAttribute('aria-label', /臀桥动作演示.*播放中.*glute-bridge/);
      await expect(bySemanticsId(page, 'exercise-gif-status')).toContainText('播放中');
    } finally {
      await captureEvidence(page, 'A3');
    }

    monitor.assertClean();
  });
});
