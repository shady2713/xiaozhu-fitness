<script setup lang="ts">
import { computed, ref } from 'vue';
import {
  addTodoItem,
  filterTodoItems,
  getTodoStats,
  loadTodoItems,
  toggleTodoItem,
} from './todoStore';

function readFixtureFromUrl(): string | null {
  if (typeof window === 'undefined') {
    return null;
  }
  return new URLSearchParams(window.location.search).get('fixture');
}

const activeFixture = readFixtureFromUrl();
const items = ref(loadTodoItems(activeFixture));
const draftTitle = ref('');
const onlyPending = ref(false);

const stats = computed(() => getTodoStats(items.value));
const visibleItems = computed(() => filterTodoItems(items.value, onlyPending.value));
const emptyMessage = computed(() =>
  onlyPending.value ? '没有未完成的待办' : '暂无待办事项',
);

function handleAdd(): void {
  const trimmed = draftTitle.value.trim();
  if (!trimmed) {
    return;
  }
  items.value = addTodoItem(items.value, trimmed);
  draftTitle.value = '';
}

function handleToggle(id: string): void {
  items.value = toggleTodoItem(items.value, id);
}
</script>

<template>
  <main class="shell">
    <section class="panel" aria-labelledby="todo-heading">
      <header class="panel-header">
        <div>
          <p class="eyebrow">Vibecoding Pipeline Pilot</p>
          <h1 id="todo-heading" class="title">待办清单</h1>
        </div>
        <div class="stats" data-testid="todo-stats" aria-live="polite">
          <span>总计 {{ stats.total }}</span>
          <span>未完成 {{ stats.pending }}</span>
          <span>已完成 {{ stats.done }}</span>
        </div>
      </header>

      <form class="composer" @submit.prevent="handleAdd">
        <label class="sr-only" for="new-todo-input">新增待办事项</label>
        <input
          id="new-todo-input"
          v-model="draftTitle"
          class="composer-input"
          type="text"
          placeholder="输入待办事项并回车添加..."
          data-testid="new-todo-input"
        >
        <button class="composer-submit" type="submit" data-testid="add-todo-button">
          添加
        </button>
      </form>

      <div class="toolbar">
        <label class="filter-toggle">
          <input
            v-model="onlyPending"
            class="filter-checkbox"
            type="checkbox"
            role="switch"
            data-testid="only-pending-toggle"
          >
          <span>只看未完成</span>
        </label>
      </div>

      <ul v-if="visibleItems.length > 0" class="todo-list" data-testid="todo-list">
        <li
          v-for="item in visibleItems"
          :key="item.id"
          class="todo-row"
          :class="{ 'is-done': item.completed }"
          data-testid="todo-item"
        >
          <label class="todo-label">
            <input
              type="checkbox"
              class="todo-checkbox"
              :checked="item.completed"
              :aria-label="`切换完成状态：${item.title}`"
              @change="handleToggle(item.id)"
            >
            <span class="todo-text">{{ item.title }}</span>
          </label>
          <span class="badge" :class="item.completed ? 'badge-done' : 'badge-pending'">
            {{ item.completed ? '已完成' : '未完成' }}
          </span>
        </li>
      </ul>

      <p v-else class="empty-state" role="status" data-testid="empty-state">{{ emptyMessage }}</p>
    </section>
  </main>
</template>

<style scoped>
.toolbar {
  display: flex;
  justify-content: flex-end;
  align-items: center;
  margin-bottom: 14px;
}

.filter-toggle {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  padding: 6px 12px;
  border: 1px solid var(--border);
  border-radius: 999px;
  background: #fbfcfe;
  color: var(--text);
  font-size: 13px;
  font-weight: 500;
  cursor: pointer;
  user-select: none;
}

.filter-toggle:has(.filter-checkbox:checked) {
  border-color: var(--accent);
  background: var(--pending-bg);
  color: var(--pending-text);
}

.filter-checkbox {
  width: 15px;
  height: 15px;
  margin: 0;
  accent-color: var(--accent);
  cursor: pointer;
}
</style>
