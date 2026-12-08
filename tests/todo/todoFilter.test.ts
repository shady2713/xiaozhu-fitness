import { mount } from '@vue/test-utils';
import { afterEach, describe, expect, it } from 'vitest';
import TodoApp from '../../src/todo/TodoApp.vue';
import { filterTodoItems, loadTodoItems } from '../../src/todo/todoStore';

function setUrlFixture(fixture?: string): void {
  const url = fixture ? `/?fixture=${encodeURIComponent(fixture)}` : '/';
  window.history.replaceState({}, '', url);
}

afterEach(() => {
  setUrlFixture();
});

describe('filterTodoItems', () => {
  it('returns all items in original order when onlyPending is false', () => {
    const items = loadTodoItems('todo-mixed@1');
    const result = filterTodoItems(items, false);
    expect(result).toEqual(items);
    expect(result).not.toBe(items);
  });

  it('returns only pending items in original order when onlyPending is true', () => {
    const items = loadTodoItems('todo-mixed@1');
    const result = filterTodoItems(items, true);
    expect(result.map((item) => item.id)).toEqual(['t-2', 't-4']);
  });

  it('returns an empty list when all items are completed and onlyPending is true', () => {
    const items = loadTodoItems('todo-done@1');
    expect(filterTodoItems(items, true)).toEqual([]);
  });
});

describe('TodoApp pending filter and empty state', () => {
  it('filters todo-mixed@1 to 2 pending items and restores all 5 when turned off', async () => {
    setUrlFixture('todo-mixed@1');
    const wrapper = mount(TodoApp);

    expect(wrapper.findAll('[data-testid="todo-item"]')).toHaveLength(5);

    const toggle = wrapper.get('[data-testid="only-pending-toggle"]');
    await toggle.setValue(true);

    const filtered = wrapper.findAll('[data-testid="todo-item"]');
    expect(filtered).toHaveLength(2);
    expect(filtered[0].text()).toContain('补充待办列表交互回归测试');
    expect(filtered[1].text()).toContain('清理开发阶段的临时调试代码');

    await toggle.setValue(false);
    expect(wrapper.findAll('[data-testid="todo-item"]')).toHaveLength(5);
  });

  it('shows the pending empty state on todo-done@1 and updates when adding or completing items', async () => {
    setUrlFixture('todo-done@1');
    const wrapper = mount(TodoApp);

    await wrapper.get('[data-testid="only-pending-toggle"]').setValue(true);

    expect(wrapper.findAll('[data-testid="todo-item"]')).toHaveLength(0);
    expect(wrapper.get('[data-testid="empty-state"]').text()).toBe('没有未完成的待办');

    await wrapper.get('[data-testid="new-todo-input"]').setValue('新增待办验证筛选恢复');
    await wrapper.get('form').trigger('submit');

    const visibleAfterAdd = wrapper.findAll('[data-testid="todo-item"]');
    expect(visibleAfterAdd).toHaveLength(1);
    expect(visibleAfterAdd[0].text()).toContain('新增待办验证筛选恢复');
    expect(wrapper.find('[data-testid="empty-state"]').exists()).toBe(false);

    await visibleAfterAdd[0].get('input[type="checkbox"]').trigger('change');
    expect(wrapper.findAll('[data-testid="todo-item"]')).toHaveLength(0);
    expect(wrapper.get('[data-testid="empty-state"]').text()).toBe('没有未完成的待办');
  });
});
