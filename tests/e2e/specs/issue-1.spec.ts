import { expect, test } from '@playwright/test';
import { attachCleanMonitor, captureEvidence } from '../helpers/acceptance';

test.describe('Issue #1: Only-pending filter and empty state', () => {
  test('A1: filters todo-mixed@1 to show only 2 pending items', async ({ page }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=todo-mixed@1');
      await expect(page.getByTestId('todo-item')).toHaveCount(5);

      const toggle = page.getByTestId('only-pending-toggle');
      await expect(toggle).toBeVisible();
      await toggle.check();

      const rows = page.getByTestId('todo-item');
      await expect(rows).toHaveCount(2);
      await expect(rows.nth(0)).toContainText('补充待办列表交互回归测试');
      await expect(rows.nth(1)).toContainText('清理开发阶段的临时调试代码');

      monitor.assertClean();
    } finally {
      await captureEvidence(page, 'A1');
    }
  });

  test('A2: keeps all 5 todo-mixed@1 items in original order when toggle is off', async ({ page }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=todo-mixed@1');

      const rows = page.getByTestId('todo-item');
      await expect(rows).toHaveCount(5);
      await expect(rows.nth(0)).toContainText('确认试点仓库规则集配置');
      await expect(rows.nth(1)).toContainText('补充待办列表交互回归测试');
      await expect(rows.nth(2)).toContainText('核对云端验收截图与录屏产物');
      await expect(rows.nth(3)).toContainText('清理开发阶段的临时调试代码');
      await expect(rows.nth(4)).toContainText('合并首条试点功能 PR');

      monitor.assertClean();
    } finally {
      await captureEvidence(page, 'A2');
    }
  });

  test('A3: shows empty state message when todo-done@1 has no pending items', async ({ page }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=todo-done@1');
      await expect(page.getByTestId('todo-item')).toHaveCount(3);

      const toggle = page.getByTestId('only-pending-toggle');
      await expect(toggle).toBeVisible();
      await toggle.check();

      await expect(page.getByTestId('todo-item')).toHaveCount(0);
      const emptyState = page.getByTestId('empty-state');
      await expect(emptyState).toBeVisible();
      await expect(emptyState).toHaveText('没有未完成的待办');

      monitor.assertClean();
    } finally {
      await captureEvidence(page, 'A3');
    }
  });
});
