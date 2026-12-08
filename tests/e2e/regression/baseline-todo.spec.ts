import { expect, test } from '@playwright/test';
import { attachCleanMonitor, captureEvidence } from '../helpers/acceptance';

test.describe('Baseline Todo Regression Suite', () => {
  test('REG-1: loads todo-mixed@1 with 5 items in original order', async ({ page }) => {
    const monitor = attachCleanMonitor(page);

    await page.goto('/?fixture=todo-mixed@1');

    const rows = page.getByTestId('todo-item');
    await expect(rows).toHaveCount(5);
    await expect(rows.nth(0)).toContainText('确认试点仓库规则集配置');
    await expect(rows.nth(1)).toContainText('补充待办列表交互回归测试');
    await expect(page.getByTestId('todo-stats')).toContainText('总计 5');
    await expect(page.getByTestId('todo-stats')).toContainText('未完成 2');

    await captureEvidence(page, 'REG-1');
    monitor.assertClean();
  });

  test('REG-2: adds a new todo item and toggles completion state cleanly', async ({ page }) => {
    const monitor = attachCleanMonitor(page);

    await page.goto('/?fixture=todo-done@1');
    await expect(page.getByTestId('todo-item')).toHaveCount(3);

    await page.getByTestId('new-todo-input').fill('验证新增待办交互');
    await page.getByTestId('add-todo-button').click();

    const rows = page.getByTestId('todo-item');
    await expect(rows).toHaveCount(4);
    await expect(rows.nth(3)).toContainText('验证新增待办交互');
    await expect(page.getByTestId('todo-stats')).toContainText('未完成 1');

    await rows.nth(3).locator('input[type="checkbox"]').click();
    await expect(page.getByTestId('todo-stats')).toContainText('未完成 0');

    await captureEvidence(page, 'REG-2');
    monitor.assertClean();
  });
});
