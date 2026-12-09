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

test.describe('Issue #13: Offline Exercise GIF Demonstrations (Detail Sheet + Workout Player)', () => {
  test('A1: Exercise detail sheet shows offline GIF player for Glute Bridge, toggles pause/play, and syncs GIF on alternative switch', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      await bySemanticsId(page, 'nav-tab-exercises').click();
      await expect(bySemanticsId(page, 'page-title-exercises')).toContainText('动作库');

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

      // Pause GIF playback
      const toggleButton = bySemanticsId(page, 'exercise-gif-toggle-button');
      await expect(toggleButton).toBeVisible();
      await toggleButton.click();
      await expect(bySemanticsId(page, 'exercise-gif-status')).toContainText('已暂停');
      await expect(gifPlayer).toHaveAttribute('aria-label', /已暂停/);

      // Resume GIF playback
      await toggleButton.click();
      await expect(bySemanticsId(page, 'exercise-gif-status')).toContainText('播放中');
      await expect(gifPlayer).toHaveAttribute('aria-label', /播放中/);

      // Switch to alternative exercise -> title and GIF update in sync
      const altFrogPump = bySemanticsId(page, 'exercise-alt-frog-pump');
      await altFrogPump.scrollIntoViewIfNeeded();
      await expect(altFrogPump).toBeVisible();
      await altFrogPump.click();

      await expect(bySemanticsId(page, 'exercise-detail-title')).toContainText('蛙式臀桥');
      await expect(gifPlayer).toBeVisible();
      await expect(gifPlayer).toHaveAttribute('aria-label', /蛙式臀桥动作演示.*播放中.*frog-pump/);
    } finally {
      await captureEvidence(page, 'A1');
    }

    monitor.assertClean();
  });

  test('A2: Workout player embeds compact GIF demonstration, syncs GIF on alternative swap, and keeps set logging smooth', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      const startButton = bySemanticsId(page, 'today-start-workout-button');
      await expect(startButton).toBeVisible();
      await startButton.click();

      await expect(bySemanticsId(page, 'workout-player-page')).toBeVisible();
      const exerciseName = bySemanticsId(page, 'workout-exercise-name');
      await expect(exerciseName).toContainText('臀桥');

      const gifPlayer = bySemanticsId(page, 'exercise-gif-player');
      await expect(gifPlayer).toBeVisible();
      await expect(gifPlayer).toHaveAttribute('aria-label', /臀桥动作演示.*播放中.*glute-bridge/);

      // Expand and collapse compact GIF card
      const expandButton = bySemanticsId(page, 'exercise-gif-expand-button');
      await expect(expandButton).toBeVisible();
      await expandButton.click();
      await expect(expandButton).toContainText('收起');
      await expandButton.click();
      await expect(expandButton).toContainText('展开');

      // Swap alternative exercise -> GIF updates cleanly
      await bySemanticsId(page, 'workout-swap-button').click();
      await expect(bySemanticsId(page, 'workout-notice')).toContainText('已换为');
      const swappedName = ((await exerciseName.textContent()) ?? '').trim();
      expect(swappedName).not.toEqual('臀桥');
      await expect(gifPlayer).not.toHaveAttribute('aria-label', /· glute-bridge$/);
      await expect(gifPlayer).toHaveAttribute('aria-label', new RegExp(`${swappedName}动作演示.*播放中`));

      // Check set 1 and skip rest countdown
      await bySemanticsId(page, 'workout-set-check-0').click();
      const restBar = bySemanticsId(page, 'workout-rest-bar');
      await expect(restBar).toBeVisible();
      await bySemanticsId(page, 'workout-rest-skip').click();
      await expect(restBar).toBeHidden();
    } finally {
      await captureEvidence(page, 'A2');
    }

    monitor.assertClean();
  });

  test('A3: baseline regression probe verifies Back muscle filter, Progress heatmaps, and Today main shell', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      await bySemanticsId(page, 'nav-tab-exercises').click();
      await expect(bySemanticsId(page, 'page-title-exercises')).toContainText('动作库');

      await bySemanticsId(page, 'exercises-filter-back').click();
      const selectionLabel = bySemanticsId(page, 'exercises-map-selection-label');
      await expect(selectionLabel).toContainText('背');
      await expect(selectionLabel).toContainText('个动作');
      await expect(bySemanticsId(page, 'exercise-item-incline-pushup')).toHaveCount(0);

      await bySemanticsId(page, 'nav-tab-progress').click();
      await expect(bySemanticsId(page, 'page-title-progress')).toContainText('蜕变');
      await expect(bySemanticsId(page, 'progress-muscle-front')).toBeVisible();
      await expect(bySemanticsId(page, 'progress-muscle-back')).toBeVisible();
      await expect(bySemanticsId(page, 'progress-heat-summary')).toContainText('已激活');

      await bySemanticsId(page, 'nav-tab-today').click();
      await expect(bySemanticsId(page, 'app-title')).toContainText('小主轻健身');
      await expect(bySemanticsId(page, 'today-start-workout-button')).toBeVisible();
    } finally {
      await captureEvidence(page, 'A3');
    }

    monitor.assertClean();
  });
});
