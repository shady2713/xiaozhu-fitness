import { expect, test } from '@playwright/test';
import {
  attachCleanMonitor,
  bySemanticsId,
  captureEvidence,
  waitForFlutterApp,
} from '../helpers/acceptance';

test.describe('Baseline Fitness Shell Regression Suite', () => {
  test('REG-1: loads fitness-starter@1 starter shell in 390x844 mobile viewport', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      const viewport = page.viewportSize();
      expect(viewport).toEqual({ width: 390, height: 844 });

      await expect(bySemanticsId(page, 'app-title')).toContainText('小主轻健身');
      await expect(bySemanticsId(page, 'fixture-badge')).toContainText('fitness-starter@1');
      await expect(bySemanticsId(page, 'daily-goal-chip')).toContainText('每日轻目标 15 分钟');
      await expect(bySemanticsId(page, 'readiness-status')).toContainText('当前状态：待热身启动');
    } finally {
      await captureEvidence(page, 'REG-1');
    }

    monitor.assertClean();
  });

  test('REG-2: loads fitness-ready@1 and toggles readiness state via ChangeNotifier', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-ready@1');
      await waitForFlutterApp(page);

      await expect(bySemanticsId(page, 'fixture-badge')).toContainText('fitness-ready@1');
      await expect(bySemanticsId(page, 'readiness-status')).toContainText('当前状态：今日已就绪');

      const toggleButton = bySemanticsId(page, 'readiness-toggle-button');
      await toggleButton.click();

      await expect(bySemanticsId(page, 'readiness-status')).toContainText('当前状态：待热身启动');

      await toggleButton.click();
      await expect(bySemanticsId(page, 'readiness-status')).toContainText('当前状态：今日已就绪');
    } finally {
      await captureEvidence(page, 'REG-2');
    }

    monitor.assertClean();
  });
});
