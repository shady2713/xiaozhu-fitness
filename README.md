# Vibecoding Pipeline Template (V2.2)

公开仓 · 0 元额外成本 · Antigravity「云端为主 / 本机兜底」 · 全链路 Web UI 实测（截图 + WebM 录屏 + Playwright Trace） · 代码洁净与定期复盘进化模板仓库。

## 一、如何用本模板创建新项目（方式 A）

1. 在本仓库页面点击 **Use this template → Create a new repository**，选择 **Public** 创建新仓库。
2. 运行一次底座初始化脚本（自动建齐 8 个 `ai:*` 标签、`acceptance-signer` Environment 与 `main` 防直推 Ruleset）：
   - Windows PowerShell：`./scripts/pipeline/setup-github.ps1 -Repo "<owner>/<new-repo>"`
   - macOS / Linux：`./scripts/pipeline/setup-github.sh "<owner>/<new-repo>"`
3. 在 GitHub 安装你已建好的免费 **验证 App** 到新仓库，并在 `Settings → Environments → acceptance-signer` 中填入 `VERIFICATION_APP_ID` 与 `VERIFICATION_APP_PRIVATE_KEY`（首次创建步骤见下方）。

## 二、首次创建免费「验证 App」（全账号仅需做 1 次）

1. 打开 `https://github.com/settings/apps/new`：
   - **GitHub App name**：填一个全局唯一名字（如 `shady-ai-verifier`）；
   - **Homepage URL**：填你的仓库地址；
   - **Webhook**：取消勾选 `Active`（不需要 Webhook）；
   - **Repository permissions**（只勾选以下 3 项，**严禁勾选 Contents**）：
     - `Checks` → **Read and write**
     - `Issues` → **Read and write**
     - `Pull requests` → **Read and write**
   - **Where can this GitHub App be installed?**：选 **Only on this account**；
   - 点击 **Create GitHub App**。
2. 在 App 详情页：
   - 记录页面顶部的 **App ID**；
   - 拉到底部点击 **Generate a private key** 下载 `.pem` 私钥文件；
   - 左侧点 **Install App**，选择你的账号并勾选目标仓库（如 `vibecoding-pipeline`）完成安装。
3. 打开目标仓库 `Settings → Environments → acceptance-signer → Environment secrets`：
   - 新增 `VERIFICATION_APP_ID` = 你的 App ID；
   - 新增 `VERIFICATION_APP_PRIVATE_KEY` = `.pem` 文件的完整文本内容。

## 三、日常使用（只需记住 3 句大白话）

1. **排单打包（主会话）**：随手聊需求后说“帮我整理排单” → 自动触发 `.agents/skills/ai-pipeline-triage/`，合小单、补 UI 验收表并建执行单（`ai:ready`）。
2. **派发开发（新开 Antigravity「云端」会话）**：对每个独立执行单各开一个「云端」会话，说“开发 Issue #1” → 自动触发 `.agents/skills/ai-pipeline-dev/`，跑完四级开发门禁与 diff 瘦身后推 `ai-task/issue-1` 开 Draft PR（发完可合上电脑）。
3. **云端验收与合入**：Draft PR 自动触发 `.github/workflows/ai-acceptance.yml` 三段隔离真浏览器验收，全过则验证 App 签 `trusted-acceptance` 绿灯转 Ready；你在 PR 页面看 diff 与 Artifact 截图/录屏后一键 **Merge**。
4. **定期复盘与保洁（每 5–10 单，主会话）**：说“做一次复盘和代码保洁” → 自动触发 `.agents/skills/ai-pipeline-retro/`。

## 四、本地开发与验证命令

```bash
pnpm install
pnpm run quality:gates    # Typecheck + ESLint + Knip 死代码 + Vitest + 流水线单测 + Build
pnpm run e2e:regression   # Playwright 基线回归 Web UI 测试（含截图、WebM 录屏与 Trace）
pnpm run e2e:all          # 运行全部回归与每单新增 UI 验收脚本
```
