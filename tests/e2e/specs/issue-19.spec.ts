import { expect, test, type Locator, type Page } from '@playwright/test';
import {
  attachCleanMonitor,
  bySemanticsId,
  captureEvidence,
  waitForFlutterApp,
} from '../helpers/acceptance';

async function typeContinuouslyKeepingFocus(
  page: Page,
  semanticsId: string,
  text: string,
): Promise<void> {
  const container: Locator = bySemanticsId(page, semanticsId);
  await expect(container).toBeVisible({ timeout: 5_000 });

  const input: Locator = container
    .locator('input:not([disabled]), textarea:not([disabled])')
    .first();
  await expect(input).toBeVisible({ timeout: 5_000 });
  await input.click();
  // Wait for Flutter Web's focus handshake before clearing & typing continuously.
  await expect(input).toHaveAttribute('form', /.+/, { timeout: 1_500 }).catch(() => {});
  await expect(input).toBeFocused();

  await page.keyboard.press('ControlOrMeta+A');
  await page.keyboard.press('Backspace');
  await page.keyboard.type(text, { delay: 60 });

  await expect(input).toBeFocused();
  await expect(input).toHaveValue(text);
}

test.describe('Issue #19: Workout Player Core UX Fixes (Focus, PopScope, 1-6 Sets, Rest Sound)', () => {
  test('A1: keeps focus during continuous decimal weight & reps input and initializes 5-set custom plan without truncating to 4', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      // Select Friday (weighted upper-body workout) and customize to 5 sets per exercise
      await bySemanticsId(page, 'today-week-day-4').click();
      await expect(bySemanticsId(page, 'today-hero-title')).toContainText('上肢轻力量');

      const editDayBtn = bySemanticsId(page, 'today-edit-day-button');
      await editDayBtn.scrollIntoViewIfNeeded();
      await editDayBtn.click();

      await expect(bySemanticsId(page, 'plan-editor-page')).toBeVisible();
      await expect(bySemanticsId(page, 'plan-editor-sets-value')).toContainText('3 组');
      await bySemanticsId(page, 'plan-editor-sets-inc').click();
      await bySemanticsId(page, 'plan-editor-sets-inc').click();
      await expect(bySemanticsId(page, 'plan-editor-sets-value')).toContainText('5 组');
      await bySemanticsId(page, 'plan-editor-save-button').click();

      // Start workout from Today (automatically moves Friday's 5-set plan to Today)
      await bySemanticsId(page, 'today-start-workout-button').click();
      await expect(bySemanticsId(page, 'workout-player-page')).toBeVisible();
      await expect(bySemanticsId(page, 'workout-set-row-0')).toBeVisible();

      // Continuously type multi-digit decimal weight (12.5) and reps (15) without re-clicking
      await typeContinuouslyKeepingFocus(page, 'workout-set-weight-0', '12.5');
      await typeContinuouslyKeepingFocus(page, 'workout-set-reps-0', '15');

      // Verify 5 initial set rows render (index 0..4) instead of being truncated to 4
      const fifthRow = bySemanticsId(page, 'workout-set-row-4');
      await fifthRow.scrollIntoViewIfNeeded();
      await expect(fifthRow).toBeVisible();
      await expect(bySemanticsId(page, 'workout-set-row-5')).toHaveCount(0);
    } finally {
      await captureEvidence(page, 'A1');
    }

    monitor.assertClean();
  });

  test('A2: protects workout progress with PopScope exit confirmation and reflects restSoundEnabled switch in rest bar', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      // Start workout with default restSoundEnabled = true
      await bySemanticsId(page, 'today-start-workout-button').click();
      await expect(bySemanticsId(page, 'workout-player-page')).toBeVisible();

      // Check set 1 -> triggers rest bar with sound-enabled indicator
      const set1Check = bySemanticsId(page, 'workout-set-check-0');
      await set1Check.click();
      await expect(bySemanticsId(page, 'workout-rest-bar')).toBeVisible();
      await expect(bySemanticsId(page, 'workout-rest-sound-status')).toContainText('提示音已开');

      // Trigger exit via PopScope -> confirm sheet appears -> tap '继续跟练' keeps progress intact
      await bySemanticsId(page, 'workout-exit-button').click();
      await expect(bySemanticsId(page, 'workout-exit-confirm-sheet')).toBeVisible();
      await bySemanticsId(page, 'workout-exit-continue-button').click();
      await expect(bySemanticsId(page, 'workout-exit-confirm-sheet')).toBeHidden();
      await expect(bySemanticsId(page, 'workout-player-page')).toBeVisible();
      await expect(bySemanticsId(page, 'workout-rest-bar')).toBeVisible();

      // Exit and discard to toggle restSoundEnabled OFF in Profile
      await bySemanticsId(page, 'workout-exit-button').click();
      await expect(bySemanticsId(page, 'workout-exit-confirm-sheet')).toBeVisible();
      await bySemanticsId(page, 'workout-exit-discard-button').click();
      await expect(bySemanticsId(page, 'today-start-workout-button')).toBeVisible();

      await bySemanticsId(page, 'nav-tab-profile').click();
      await expect(bySemanticsId(page, 'page-title-profile')).toContainText('我的');
      const restSoundSwitch = bySemanticsId(page, 'profile-rest-sound-switch');
      await restSoundSwitch.scrollIntoViewIfNeeded();
      await restSoundSwitch.click();
      await expect(restSoundSwitch).toHaveAttribute('aria-checked', 'false');

      // Re-enter workout and verify rest bar reflects muted restSoundEnabled
      await bySemanticsId(page, 'nav-tab-today').click();
      await bySemanticsId(page, 'today-start-workout-button').click();
      await expect(bySemanticsId(page, 'workout-player-page')).toBeVisible();

      await bySemanticsId(page, 'workout-set-check-0').click();
      await expect(bySemanticsId(page, 'workout-rest-bar')).toBeVisible();
      await expect(bySemanticsId(page, 'workout-rest-sound-status')).toContainText('已静音');

      // Confirm PopScope guard still protects progress after toggling sound
      await bySemanticsId(page, 'workout-exit-button').click();
      await expect(bySemanticsId(page, 'workout-exit-confirm-sheet')).toBeVisible();
      await bySemanticsId(page, 'workout-exit-continue-button').click();
      await expect(bySemanticsId(page, 'workout-player-page')).toBeVisible();
      await expect(bySemanticsId(page, 'workout-rest-sound-status')).toContainText('已静音');
    } finally {
      await captureEvidence(page, 'A2');
    }

    monitor.assertClean();
  });

  test('A3: baseline regression probe verifies check set 1, rest +15s/skip, finish, and feeling "刚好" returning to Today', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      await bySemanticsId(page, 'today-start-workout-button').click();
      await expect(bySemanticsId(page, 'workout-player-page')).toBeVisible();

      // Check set 1 -> rest bar appears -> test +15s and skip
      await bySemanticsId(page, 'workout-set-check-0').click();
      const restBar = bySemanticsId(page, 'workout-rest-bar');
      await expect(restBar).toBeVisible();

      const restTime = bySemanticsId(page, 'workout-rest-time');
      const beforeTimeText = (await restTime.textContent()) ?? '';
      await bySemanticsId(page, 'workout-rest-plus').click();
      await expect(restTime).not.toHaveText(beforeTimeText);

      await bySemanticsId(page, 'workout-rest-skip').click();
      await expect(restBar).toBeHidden();

      // Finish workout -> choose feeling "刚好" -> return to Today
      await bySemanticsId(page, 'workout-finish-button').click();
      await expect(bySemanticsId(page, 'workout-summary-page')).toBeVisible();
      await expect(bySemanticsId(page, 'workout-summary-minutes')).toContainText('分钟');
      await expect(bySemanticsId(page, 'workout-summary-muscles')).toContainText('本次点亮');

      const rightFeel = bySemanticsId(page, 'workout-feel-right');
      await rightFeel.scrollIntoViewIfNeeded();
      await rightFeel.click();
      await expect(bySemanticsId(page, 'workout-feel-reply')).toContainText('节奏');

      const doneButton = bySemanticsId(page, 'workout-summary-done-button');
      await doneButton.scrollIntoViewIfNeeded();
      await doneButton.click();

      await expect(bySemanticsId(page, 'today-hero-heading')).toContainText('已完成');
      await expect(bySemanticsId(page, 'today-streak-badge')).toContainText('13 天');
    } finally {
      await captureEvidence(page, 'A3');
    }

    monitor.assertClean();
  });
});
