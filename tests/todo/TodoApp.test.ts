import { mount } from '@vue/test-utils';
import { describe, expect, it } from 'vitest';
import TodoApp from '../../src/todo/TodoApp.vue';

describe('TodoApp', () => {
  it('renders baseline items and allows adding a new todo', async () => {
    const wrapper = mount(TodoApp);
    expect(wrapper.findAll('[data-testid="todo-item"]')).toHaveLength(5);

    await wrapper.get('[data-testid="new-todo-input"]').setValue('编写组件单测');
    await wrapper.get('form').trigger('submit');

    const items = wrapper.findAll('[data-testid="todo-item"]');
    expect(items).toHaveLength(6);
    expect(items[5].text()).toContain('编写组件单测');
  });
});
