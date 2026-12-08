import { describe, expect, it } from 'vitest';
import {
  addTodoItem,
  getTodoStats,
  loadTodoItems,
  toggleTodoItem,
} from '../../src/todo/todoStore';

describe('todoStore', () => {
  it('loads todo-mixed@1 with 5 items and 2 pending items', () => {
    const items = loadTodoItems('todo-mixed@1');
    expect(items).toHaveLength(5);
    expect(getTodoStats(items)).toEqual({ total: 5, pending: 2, done: 3 });
  });

  it('loads todo-done@1 with all items completed', () => {
    const items = loadTodoItems('todo-done@1');
    expect(items).toHaveLength(3);
    expect(getTodoStats(items)).toEqual({ total: 3, pending: 0, done: 3 });
  });

  it('adds a trimmed todo item and ignores blank input', () => {
    const base = loadTodoItems('todo-done@1');
    expect(addTodoItem(base, '   ')).toHaveLength(3);

    const updated = addTodoItem(base, '  新增回归检查  ');
    expect(updated).toHaveLength(4);
    expect(updated[3].title).toBe('新增回归检查');
    expect(updated[3].completed).toBe(false);
  });

  it('toggles completion state without mutating original items', () => {
    const base = loadTodoItems('todo-mixed@1');
    const updated = toggleTodoItem(base, 't-2');
    expect(base.find((item) => item.id === 't-2')?.completed).toBe(false);
    expect(updated.find((item) => item.id === 't-2')?.completed).toBe(true);
  });
});
