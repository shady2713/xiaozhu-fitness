import { resolveFixture, type TodoItem } from '../fixtures';

export interface TodoStats {
  total: number;
  pending: number;
  done: number;
}

export function loadTodoItems(fixtureName?: string | null): TodoItem[] {
  return resolveFixture(fixtureName);
}

export function toggleTodoItem(items: readonly TodoItem[], id: string): TodoItem[] {
  return items.map((item) =>
    item.id === id ? { ...item, completed: !item.completed } : item,
  );
}

export function addTodoItem(items: readonly TodoItem[], rawTitle: string): TodoItem[] {
  const title = rawTitle.trim();
  if (!title) {
    return [...items];
  }
  const nextId = `custom-${items.length + 1}`;
  return [...items, { id: nextId, title, completed: false }];
}

export function getTodoStats(items: readonly TodoItem[]): TodoStats {
  const done = items.filter((item) => item.completed).length;
  return {
    total: items.length,
    pending: items.length - done,
    done,
  };
}

export function filterTodoItems(items: readonly TodoItem[], onlyPending: boolean): TodoItem[] {
  return onlyPending ? items.filter((item) => !item.completed) : [...items];
}
