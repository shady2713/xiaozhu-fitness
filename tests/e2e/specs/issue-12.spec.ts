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
  syncedValueId?: string,
): Promise<void> {
  const container: Locator = bySemanticsId(page, identifier);
  await expect(container).toBeVisible();

  await expect(async () => {
    const innerInput = container.locator('input:not([disabled]), textarea:not([disabled])').first();
    if ((await innerInput.count()) > 0) {
      await innerInput.click();
      // Flutter Web attaches `form="flt-af-..."` asynchronously on the next engine frame
      // after focus; wait briefly so `setEditingState` does not overwrite our filled text.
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

    if (syncedValueId) {
      await expect(bySemanticsId(page, syncedValueId)).toContainText(value, { timeout: 1_500 });
    }
  }).toPass({ timeout: 10_000, intervals: [200, 300, 500] });
}

test.describe('Issue #12: Manual Workout Plan Builder (Today + Profile Dual Entries, 168 Picker & Templates)', () => {
  test('A1: creates Thursday custom plan from Today with 2 catalog exercises and persists across reload', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      // Entry 1a: lightweight schedule manage button beside weekly strip
      await expect(bySemanticsId(page, 'today-manage-plan-button')).toBeVisible();

      // Entry 1b: select rest day Thursday -> dual buttons (manual add + AI arrange)
      await bySemanticsId(page, 'today-week-day-3').click();
      const restAddButton = bySemanticsId(page, 'today-rest-add-plan-button');
      await expect(restAddButton).toBeVisible();
      await restAddButton.click();

      await expect(bySemanticsId(page, 'plan-editor-page')).toBeVisible();
      await fillSemanticsInput(
        page,
        'plan-editor-title-input',
        '周四核心塑形',
        'plan-editor-title-value',
      );

      // Open 168 exercise picker and select 2 core exercises
      await bySemanticsId(page, 'plan-editor-open-picker-button').click();
      await expect(bySemanticsId(page, 'plan-exercise-picker')).toBeVisible();

      await bySemanticsId(page, 'plan-picker-filter-core').click();
      await bySemanticsId(page, 'plan-picker-item-dead-bug').click();
      await bySemanticsId(page, 'plan-picker-item-forearm-plank').click();
      await bySemanticsId(page, 'plan-picker-confirm-button').click();

      await expect(bySemanticsId(page, 'plan-editor-estimated-minutes')).toContainText('2 个动作');
      await bySemanticsId(page, 'plan-editor-save-button').click();

      // Back on Today Thursday: verify new card & exercise list
      await expect(bySemanticsId(page, 'today-hero-title')).toContainText('周四核心塑形');
      await expect(bySemanticsId(page, 'today-hero-exercises')).toContainText('死虫式');
      await expect(bySemanticsId(page, 'today-hero-exercises')).toContainText('前臂平板支撑');
      await expect(bySemanticsId(page, 'today-schedule-feedback')).toContainText('周四核心塑形');

      // Reload via default route (usePersistedState=true) to confirm real persistence
      await page.goto('/');
      await waitForFlutterApp(page);
      await bySemanticsId(page, 'today-week-day-3').click();
      await expect(bySemanticsId(page, 'today-hero-title')).toContainText('周四核心塑形');
      await expect(bySemanticsId(page, 'today-hero-exercises')).toContainText('死虫式');
      await expect(bySemanticsId(page, 'today-hero-exercises')).toContainText('前臂平板支撑');
    } finally {
      await captureEvidence(page, 'A1');
    }

    monitor.assertClean();
  });

  test('A2: opens My Training Plan from Profile, applies preset template, customizes exercises, and launches workout player from Today', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      // Entry 2: Profile -> My Training Plan row
      await bySemanticsId(page, 'nav-tab-profile').click();
      await expect(bySemanticsId(page, 'page-title-profile')).toContainText('我的');
      const myPlanRow = bySemanticsId(page, 'profile-my-plan-row');
      await expect(myPlanRow).toBeVisible();
      await myPlanRow.click();

      await expect(bySemanticsId(page, 'plan-manager-page')).toBeVisible();

      // Switch to preset templates and apply 4-day sculpt split
      await bySemanticsId(page, 'plan-tab-templates').click();
      const applySculptBtn = bySemanticsId(page, 'plan-template-apply-sculpt-split-4d');
      await applySculptBtn.scrollIntoViewIfNeeded();
      await applySculptBtn.click();

      await expect(bySemanticsId(page, 'plan-manager-summary')).toContainText('每周 4 练');
      await expect(bySemanticsId(page, 'plan-manager-feedback')).toContainText('塑形 4 天上下肢分化');

      // Edit Wednesday session: remove 1 exercise and add 1 exercise from picker
      const editWedBtn = bySemanticsId(page, 'plan-day-edit-2');
      await editWedBtn.scrollIntoViewIfNeeded();
      await editWedBtn.click();

      await expect(bySemanticsId(page, 'plan-editor-page')).toBeVisible();
      await bySemanticsId(page, 'plan-editor-remove-3').click();
      await bySemanticsId(page, 'plan-editor-open-picker-button').click();
      await expect(bySemanticsId(page, 'plan-exercise-picker')).toBeVisible();

      await bySemanticsId(page, 'plan-picker-filter-core').click();
      await bySemanticsId(page, 'plan-picker-item-dead-bug').click();
      await bySemanticsId(page, 'plan-picker-confirm-button').click();
      await bySemanticsId(page, 'plan-editor-save-button').click();

      // Jump back to Today, verify updated Wednesday card, and enter WorkoutPlayerPage
      await bySemanticsId(page, 'plan-go-today-button').click();
      await expect(bySemanticsId(page, 'today-hero-title')).toContainText('臀腿线条塑形');
      await expect(bySemanticsId(page, 'today-hero-exercises')).toContainText('死虫式');

      await bySemanticsId(page, 'today-start-workout-button').click();
      await expect(bySemanticsId(page, 'workout-player-page')).toBeVisible();
    } finally {
      await captureEvidence(page, 'A2');
    }

    monitor.assertClean();
  });

  test('A3: baseline regression probe verifies AI Coach plan query and Today main shell', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      await bySemanticsId(page, 'nav-tab-coach').click();
      await expect(bySemanticsId(page, 'page-title-coach')).toContainText('AI 私教');

      const planChip = bySemanticsId(page, 'coach-quick-plan');
      await expect(planChip).toBeVisible();
      await planChip.click();
      await expect(bySemanticsId(page, 'coach-draft-card').last()).toBeVisible();

      await bySemanticsId(page, 'nav-tab-today').click();
      await expect(bySemanticsId(page, 'app-title')).toContainText('小主轻健身');
      await expect(bySemanticsId(page, 'shell-welcome-card')).toBeVisible();
      await expect(bySemanticsId(page, 'today-start-workout-button')).toBeVisible();
    } finally {
      await captureEvidence(page, 'A3');
    }

    monitor.assertClean();
  });
});
