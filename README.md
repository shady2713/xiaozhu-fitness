# 小主轻健身 (`xiaozhu-fitness`)

基于 Flutter（原生 `ChangeNotifier`）与 V2.2 公开仓 AI 研发流水线构建的轻健身应用项目。

- **技术栈**：Flutter `3.50.2` / Dart `3.14.2`（Android / iOS / Web 一套代码）、原生 `ChangeNotifier`、`shared_preferences`
- **Web UI 真浏览器验收**：Playwright Chromium 手机竖屏 `390×844`（含改前/改后 PNG 截图、WebM 录屏、Playwright Trace 与 Console/Network 零报错监控）
- **三段隔离云端签发**：`.github/workflows/ai-acceptance.yml` + 免费验证 App（`acceptance-signer` Environment）

## 本地开发与门禁命令

```bash
flutter pub get
pnpm install
pnpm run quality:gates    # dart format + flutter analyze + flutter test + tsc + eslint + knip + 流水线单测 + flutter build web
pnpm run e2e:regression   # Playwright 390x844 基线回归 Web UI 测试
pnpm run e2e:all          # 运行全部回归与每单新增 UI 验收脚本
```

## 仓库结构

- `lib/app/`：应用主题、启动壳与 `ChangeNotifier` 控制器
- `lib/fixtures/`：纯合成模拟假数据（公开仓严禁真实隐私与密钥）
- `lib/features/`：业务功能模块目录
- `lib/shared/`：公共存储接口与复用组件
- `test/`：Flutter 单元与 Widget 测试
- `tests/e2e/regression/`：锁定的基线回归 UI 套件
- `tests/e2e/helpers/`：Playwright 零报错监控、Flutter Semantics 定位器与证据截图助手
- `tests/e2e/specs/`：每单新增 UI 验收脚本（`issue-<id>.spec.ts`）
- `scripts/pipeline/`：契约解析、Diff 防篡改、Web 构建/预览与验收判定脚本
