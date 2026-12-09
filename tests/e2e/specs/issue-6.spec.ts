import { expect, test } from '@playwright/test';
import {
  attachCleanMonitor,
  bySemanticsId,
  captureEvidence,
  waitForFlutterApp,
} from '../helpers/acceptance';

test.describe('Issue #6: Immersive Workout Player, 5-Min Relax & Progress Dashboard', () => {
  test('A1: start workout from Today, check set 1 to trigger rest countdown (+15s / skip), and swap alternative exercise', async ({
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
      await expect(exerciseName).toBeVisible();
      const beforeName = (await exerciseName.textContent()) ?? '';
      expect(beforeName.trim().length).toBeGreaterThan(0);

      // Check set 1 -> bottom dark rest countdown bar appears
      await bySemanticsId(page, 'workout-set-check-0').click();
      const restBar = bySemanticsId(page, 'workout-rest-bar');
      await expect(restBar).toBeVisible();

      const restTime = bySemanticsId(page, 'workout-rest-time');
      const beforeTimeText = (await restTime.textContent()) ?? '';

      // Tap +15s -> rest time increases
      await bySemanticsId(page, 'workout-rest-plus').click();
      await expect(restTime).not.toHaveText(beforeTimeText);

      // Tap skip -> rest bar disappears
      await bySemanticsId(page, 'workout-rest-skip').click();
      await expect(restBar).toBeHidden();

      // Swap alternative exercise -> exercise name changes and notice confirms
      await bySemanticsId(page, 'workout-swap-button').click();
      await expect(bySemanticsId(page, 'workout-notice')).toContainText('已换为');
      const afterName = (await exerciseName.textContent()) ?? '';
      expect(afterName).not.toEqual(beforeName);
    } finally {
      await captureEvidence(page, 'A1');
    }

    monitor.assertClean();
  });

  test('A2: finish workout to enter summary card, submit feeling "刚好", and return to Today with updated completion status', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      await bySemanticsId(page, 'today-start-workout-button').click();
      await expect(bySemanticsId(page, 'workout-player-page')).toBeVisible();

      // Complete at least 1 set then tap Finish
      await bySemanticsId(page, 'workout-set-check-0').click();
      await bySemanticsId(page, 'workout-finish-button').click();

      await expect(bySemanticsId(page, 'workout-summary-page')).toBeVisible();
      await expect(bySemanticsId(page, 'workout-summary-minutes')).toContainText('分钟');
      await expect(bySemanticsId(page, 'workout-summary-muscles')).toContainText('本次点亮');

      // Select feeling "刚好" and confirm return to Today
      const rightFeel = bySemanticsId(page, 'workout-feel-right');
      await rightFeel.scrollIntoViewIfNeeded();
      await rightFeel.click();
      await expect(bySemanticsId(page, 'workout-feel-reply')).toContainText('节奏');

      const doneButton = bySemanticsId(page, 'workout-summary-done-button');
      await doneButton.scrollIntoViewIfNeeded();
      await doneButton.click();

      // Today shows completed status & updated streak
      await expect(bySemanticsId(page, 'today-hero-heading')).toContainText('已完成');
      await expect(bySemanticsId(page, 'today-streak-badge')).toContainText('13 天');
    } finally {
      await captureEvidence(page, 'A2');
    }

    monitor.assertClean();
  });

  test('A3: switch to Progress tab, verify dual muscle heat map & badge wall, and log a new weight entry (54.0 kg) with persistence', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      await bySemanticsId(page, 'nav-tab-progress').click();
      await expect(bySemanticsId(page, 'page-title-progress')).toContainText('蜕变');
      await expect(bySemanticsId(page, 'progress-muscle-front')).toBeVisible();
      await expect(bySemanticsId(page, 'progress-muscle-back')).toBeVisible();
      await expect(bySemanticsId(page, 'progress-heat-summary')).toContainText('已激活');

      const badgeWall = bySemanticsId(page, 'progress-badge-wall');
      await badgeWall.scrollIntoViewIfNeeded();
      await expect(badgeWall).toBeVisible();

      // Log weight 54.0 kg
      const addWeightBtn = bySemanticsId(page, 'progress-add-weight-button');
      await addWeightBtn.scrollIntoViewIfNeeded();
      await addWeightBtn.click();

      await expect(bySemanticsId(page, 'weight-log-sheet')).toBeVisible();
      const input = bySemanticsId(page, 'weight-log-input').locator('input:not([disabled])');
      await input.fill('54.0');
      await bySemanticsId(page, 'weight-log-save-button').click();

      await expect(bySemanticsId(page, 'progress-current-weight')).toContainText('54.0 kg');

      // Navigate to default route (usePersistedState=true) to verify real localStorage persistence across reload
      await page.goto('/');
      await waitForFlutterApp(page);
      await bySemanticsId(page, 'nav-tab-progress').click();
      await expect(bySemanticsId(page, 'progress-current-weight')).toContainText('54.0 kg');
    } finally {
      await captureEvidence(page, 'A3');
    }

    monitor.assertClean();
  });

  test('A4: baseline regression probe verifies AI Coach nutrition Q&A and Today main shell', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      await expect(bySemanticsId(page, 'app-title')).toContainText('小主轻健身');
      await expect(bySemanticsId(page, 'today-hero-title')).toBeVisible();

      await bySemanticsId(page, 'nav-tab-coach').click();
      await expect(bySemanticsId(page, 'page-title-coach')).toContainText('AI 私教');

      const proteinChip = bySemanticsId(page, 'coach-quick-protein');
      await expect(proteinChip).toBeVisible();
      await proteinChip.click();

      const aiReply = bySemanticsId(page, 'coach-msg-ai').last();
      await expect(aiReply).toBeVisible();
      await expect(aiReply).toContainText('54.2 kg');
      await expect(aiReply).toContainText('本地知识库 · 营养 N-01');

      await bySemanticsId(page, 'nav-tab-today').click();
      await expect(bySemanticsId(page, 'shell-welcome-card')).toBeVisible();
      await expect(bySemanticsId(page, 'today-start-workout-button')).toBeVisible();
    } finally {
      await captureEvidence(page, 'A4');
    }

    monitor.assertClean();
  });
});
