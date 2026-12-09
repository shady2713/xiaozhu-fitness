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

test.describe('Issue #3: Main Shell, 4-Step Onboarding, Profile & Dual Theme', () => {
  test('A1: switches across all 4 bottom tabs and centered AI coach button', async ({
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

      await bySemanticsId(page, 'nav-tab-profile').click();
      await expect(bySemanticsId(page, 'page-title-profile')).toContainText('我的');

      await bySemanticsId(page, 'nav-tab-coach').click();
      await expect(bySemanticsId(page, 'page-title-coach')).toContainText('AI 私教');

      await bySemanticsId(page, 'nav-tab-today').click();
      await expect(bySemanticsId(page, 'app-title')).toContainText('小主轻健身');
    } finally {
      await captureEvidence(page, 'A1');
    }

    monitor.assertClean();
  });

  test('A2: completes 4-step onboarding and shows updated BMI, knee guard, and gear in Profile', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-onboarding@1');
      await waitForFlutterApp(page);

      await expect(bySemanticsId(page, 'onboarding-step-1')).toBeVisible();
      await fillSemanticsInput(page, 'onboarding-height-input', '170');
      await fillSemanticsInput(page, 'onboarding-weight-input', '65');
      await expect(bySemanticsId(page, 'onboarding-bmi-value')).toContainText('22.5');
      await expect(bySemanticsId(page, 'onboarding-bmi-value')).toContainText('健康范围');

      await bySemanticsId(page, 'onboarding-next-button').click();
      await expect(bySemanticsId(page, 'onboarding-step-2')).toBeVisible();
      await bySemanticsId(page, 'onboarding-goal-fatloss').click();
      await bySemanticsId(page, 'onboarding-intensity-gentle').click();

      await bySemanticsId(page, 'onboarding-next-button').click();
      await expect(bySemanticsId(page, 'onboarding-step-3')).toBeVisible();
      await bySemanticsId(page, 'onboarding-limitation-knee').click();

      await bySemanticsId(page, 'onboarding-next-button').click();
      await expect(bySemanticsId(page, 'onboarding-step-4')).toBeVisible();
      await bySemanticsId(page, 'onboarding-scene-home').click();

      await bySemanticsId(page, 'onboarding-next-button').click();
      await expect(bySemanticsId(page, 'nav-tab-profile')).toBeVisible();

      await bySemanticsId(page, 'nav-tab-profile').click();
      await expect(bySemanticsId(page, 'metric-bmi')).toContainText('22.5');
      await expect(bySemanticsId(page, 'profile-row-limitations')).toContainText('膝关节');
      await expect(bySemanticsId(page, 'profile-row-equipment')).toContainText('3 件');
    } finally {
      await captureEvidence(page, 'A2');
    }

    monitor.assertClean();
  });

  test('A3: switches preset avatar, updates nickname, and toggles dark warm cocoa theme', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      await bySemanticsId(page, 'nav-tab-profile').click();
      await expect(bySemanticsId(page, 'page-title-profile')).toContainText('我的');

      await bySemanticsId(page, 'profile-avatar-button').click();
      await expect(bySemanticsId(page, 'avatar-profile-sheet')).toBeVisible();

      await bySemanticsId(page, 'avatar-preset-kitty').click();
      await fillSemanticsInput(page, 'profile-nickname-input', '晨光小满');
      await bySemanticsId(page, 'profile-save-button').click();

      await expect(bySemanticsId(page, 'profile-nickname')).toContainText('晨光小满');
      await expect(bySemanticsId(page, 'profile-avatar-button')).toContainText('奶油猫');

      const darkSwitch = bySemanticsId(page, 'profile-dark-mode-switch');
      await darkSwitch.scrollIntoViewIfNeeded();
      await darkSwitch.click();

      await expect(bySemanticsId(page, 'profile-dark-mode-status')).toContainText(
        '深色暖可可',
      );
    } finally {
      await captureEvidence(page, 'A3');
    }

    monitor.assertClean();
  });

  test('A4: baseline regression probe preserves home title, daily goal, and readiness toggle', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      await expect(bySemanticsId(page, 'app-title')).toContainText('小主轻健身');
      await expect(bySemanticsId(page, 'fixture-badge')).toContainText('fitness-starter@1');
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
