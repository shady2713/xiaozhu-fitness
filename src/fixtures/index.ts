export interface TodoItem {
  id: string;
  title: string;
  completed: boolean;
}

const FIXTURES: Record<string, readonly TodoItem[]> = {
  'todo-mixed@1': [
    { id: 't-1', title: '确认试点仓库规则集配置', completed: true },
    { id: 't-2', title: '补充待办列表交互回归测试', completed: false },
    { id: 't-3', title: '核对云端验收截图与录屏产物', completed: true },
    { id: 't-4', title: '清理开发阶段的临时调试代码', completed: false },
    { id: 't-5', title: '合并首条试点功能 PR', completed: true },
  ],
  'todo-done@1': [
    { id: 'd-1', title: '初始化公开模板仓库结构', completed: true },
    { id: 'd-2', title: '配置静态检查与死代码扫描', completed: true },
    { id: 'd-3', title: '运行基础页面回归验证', completed: true },
  ],
};

const DEFAULT_FIXTURE = 'todo-mixed@1';

export function resolveFixture(name?: string | null): TodoItem[] {
  const key = name && Object.prototype.hasOwnProperty.call(FIXTURES, name)
    ? name
    : DEFAULT_FIXTURE;
  return FIXTURES[key].map((item) => ({ ...item }));
}
