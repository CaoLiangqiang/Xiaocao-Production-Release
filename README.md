<p align="center">
  <img src="./assets/readme/hero.svg" width="100%" alt="Production Release：从发布请求推进到真实消费端验证的 Agent Skill">
</p>

<p align="center">
  <a href="https://github.com/CaoLiangqiang/Xiaocao-Production-Release/releases/tag/v0.2.1"><img src="https://img.shields.io/badge/release-v0.2.1-4ade80?style=flat-square" alt="Current release v0.2.1"></a>
  <a href="https://github.com/CaoLiangqiang/Xiaocao-Production-Release/actions/workflows/validate.yml"><img src="https://img.shields.io/github/actions/workflow/status/CaoLiangqiang/Xiaocao-Production-Release/validate.yml?branch=main&amp;style=flat-square&amp;label=validate" alt="Validate skill workflow status"></a>
  <a href="./LICENSE"><img src="https://img.shields.io/badge/license-MIT-f59e0b?style=flat-square" alt="MIT License"></a>
  <a href="https://agentskills.io/specification"><img src="https://img.shields.io/badge/Agent%20Skill-compatible-6f777d?style=flat-square" alt="Agent Skills compatible"></a>
</p>

`production-release` 是一个端到端生产发布 Agent Skill，可用于 Codex、Gemini CLI、Claude Code、Kiro 等支持 [Agent Skills](https://agentskills.io/specification) 的 agent。你只需提出一次发布请求，它会先理解目标仓库已有的版本与发布规则，再持续推进准备、审查、发布和消费端验证，而不是留下一份需要手动执行的检查清单。

> 当前正式版本：[`v0.2.1`](https://github.com/CaoLiangqiang/Xiaocao-Production-Release/releases/tag/v0.2.1)

## 发布链路

```text
发布请求
   │
   ├─ 01 发现仓库规则、版本来源与发布边界
   ├─ 02 确定版本、渠道和停止点
   ├─ 03 更新版本、文档与发布说明
   ├─ 04 执行仓库质量门禁和制品检查
   ├─ 05 branch → commit → draft PR → CI → merge
   ├─ 06 tag → registry / hosting release
   ├─ 07 从真实 registry 或全新环境安装
   ├─ 08 验证版本、来源、签名与运行结果
   └─ 09 清理临时产物并报告可追踪链接
```

它不替代 GitHub、npm、PyPI、Cargo 或容器 registry，而是发现并编排目标项目已经在使用的工具、策略和自动化。

| 阶段 | 它负责什么 | 可验证结果 |
| --- | --- | --- |
| 发现 | 读取仓库规则、版本来源、CI、registry 和工作区状态 | 发布范围、版本、渠道与停止点清晰可见 |
| 准备 | 更新元数据和发布说明，执行可信的测试、构建、审计与打包检查 | 待发布 diff 与受检制品保持一致 |
| 交付 | 推进分支、PR、CI、合并、tag 与制品发布 | 远端 commit、tag、Release 和 registry 状态一致 |
| 验证 | 从真实消费端重新安装或拉取并执行代表性检查 | 用户拿到的制品可安装、版本正确且能够运行 |

## 安装

使用 [Skills CLI](https://skills.sh/) 安装当前正式版本：

```bash
npx skills add https://github.com/CaoLiangqiang/Xiaocao-Production-Release/tree/v0.2.1
```

这条命令适用于 Linux、macOS、WSL 和 Windows PowerShell。按照安装向导选择目标 agent 和生效范围：

- **个人范围**：对当前用户的所有项目生效。
- **项目范围**：安装到当前仓库的 `.agents/skills/production-release`，仅对该项目生效；团队使用时将 `.agents` 和 `skills-lock.json` 一并提交到版本控制。

Codex 和 Gemini CLI 都会读取 `~/.agents/skills` 与项目内的 `.agents/skills`，其他 agent 以 Skills CLI 写入的目录为准。安装后若未出现，请重启 agent 或刷新技能列表，例如 Codex 的 `/skills`、Gemini CLI 的 `/skills reload`。

### 个人源码联动

Skills CLI 安装适合使用不可变正式版本。若这个仓库同时是你在多台工作电脑上的个人配置源，可以从长期保留的 checkout 建立用户级链接，让本地改进直接作用于当前环境：

```bash
bash scripts/configure-user-skill.sh --check
bash scripts/configure-user-skill.sh --install
```

脚本使用 Codex、Gemini CLI 等共同读取的用户级目录 `~/.agents/skills/production-release`。已有目标和旧的 `~/.codex/skills/production-release` 安装会先备份到 `~/.local/state/ai-build-up/backups/`，避免同名 Skill 被重复发现；重复执行保持幂等。源码联动会让未提交修改也立即影响本机 Skill，适合维护和验证，不应代替面向其他用户的 tag 与正式发布。

如果 checkout 被误删，用户级链接会失效。重新克隆到原路径即可恢复；路径发生变化时重新运行 `--install`。日常使用中发现的稳定改进应回到 `SKILL.md` 或相关资源，经过项目验证、Git 审阅和正式发布后，再由其他电脑拉取或升级，形成可追踪的优化闭环。

## 使用

完整发布下一个版本：

```text
使用 production-release 发布这个仓库的下一个生产版本。
```

只准备发布 PR，并停在外部发布之前：

```text
使用 production-release 准备下一个 patch 版本的 release PR，停在 draft PR。
```

恢复一次结果不明确的发布操作：

```text
使用 production-release：npm publish 刚才超时了。检查外部状态，安全地继续，不要重复上传。
```

agent 会根据 Skill 描述自动激活；在 Codex 中也可以用 `$production-release` 显式调用。明确说“发布、发版、publish、ship”时，Skill 会以完成交付为目标持续执行；只要求检查、准备或创建 PR 时，它会停在对应阶段。各阶段的停止条件写在 `SKILL.md` 的 Stopping points 表中。

## 安全边界

Skill 会尽量减少人工操作，但不会以自动化为理由跨过项目规则或高风险边界。

- **仓库规则优先**：先读取目标仓库的说明、版本来源、CI 和发布自动化，再决定操作方式。
- **范围保持一致**：审查、暂存、打包和发布使用同一组变更，不静默包含无关文件。
- **不绕过门禁**：失败的必需检查、分支保护和强制人工审批不会被跳过或解释为成功。
- **避免重复发布**：远端响应超时或不明确时，先查询外部状态，再决定是否重试。
- **消费端验收**：上传成功不等于发布完成，最终结果必须从真实 registry 或全新环境重新验证。
- **保留人工决策**：登录、2FA、破坏性操作、首次公开、许可选择和不明确的重大版本仍需用户确认。

## 多 Agent 适配

`SKILL.md` 只描述能力和判断规则，不绑定某个 agent 的工具名，便于 GPT、Gemini、Claude 等模型按同一套规则执行：

- **工具中立**：优先使用宿主提供的托管平台集成（connector、MCP 或 API 工具），本地 Git 负责提交和推送，`gh`、`glab` 等 CLI 只作兜底。
- **无交互命令**：关闭提示、编辑器和分页器，多行 PR 正文和发布说明通过临时文件传入，避免 agent 的 shell 卡在等待输入。
- **限时等待**：CI、合并队列和 registry 都用短轮询加硬截止时间，不使用无超时的 `--watch`。
- **明确停止条件**：每种请求对应一个停止点和完成标准；同一失败在没有新证据时重复两次即视为阻塞。
- **可恢复**：会话中断或上下文丢失后，从远端分支、PR、tag、Release 和 registry 重建状态再继续，不依赖对话记忆。
- **按需加载**：主文件保持精简，GitHub 命令和各 registry 的检查命令放在 `references/`，只在用到对应平台时读取。
- **中立产物**：分支、提交、PR、tag 和发布说明中不加入 agent 署名。

## 支持的交付面

| 类型 | 典型检查与交付 |
| --- | --- |
| GitHub / GitLab | 分支、draft PR、CI、合并、tag、Release |
| npm / PyPI / Cargo | 打包预检、元数据核对、发布、全新环境安装 |
| 容器 | 构建、测试、不可变版本标签、digest、签名或证明 |
| 其他生态 | 遵循目标仓库已有自动化，并应用同样的不可变版本与消费端验证原则 |

Skill 不要求所有项目安装同一套工具。它只使用仓库证据能够证明适用的命令，并在找不到可信检查时明确标记为未验证。

## 运行要求

- 支持 [Agent Skills](https://agentskills.io/specification) 且能执行 shell 命令、访问网络的 agent 环境。
- 使用一条命令安装时需要 Node.js `22.20.0` 或更高版本，以及随 Node.js 提供的 `npx`；这不是 Skill 执行时的运行时依赖。
- 本地 Git，以及目标远程仓库所需的认证权限。
- 目标仓库声明的语言运行时、包管理器、构建和测试工具。
- 发布到 GitHub 时建议使用宿主的 GitHub 集成（connector 或 MCP）；没有集成或能力不足时使用已登录的 `gh` 2.45 或更高版本。
- 发布 registry 制品时，需要目标项目已有的发布身份或可信发布配置。

## 与 `git-ship` 的区别

本项目参考了 [`oil-oil/git-ship`](https://github.com/oil-oil/git-ship) 在触发边界、执行预览、验证命令发现和失败说明方面的设计，但解决的是更长的生产发布链路。它还吸收了 git-ship v1.1.0 的限时等待检查、以 `MERGED` 状态和合并提交作为合并完成标准、push 拒绝分类处理和多 worktree 下的安全同步。

| | `git-ship` | `production-release` |
| --- | --- | --- |
| 主要目标 | 把工作区改动通过分支、PR 和 squash merge 送进 `main` | 完成跨 Git、托管平台和制品仓库的生产发布 |
| 范围 | GitHub Git 交付 | npm、PyPI、Cargo、容器、GitHub Release 等 |
| 策略 | 固定、明确的 Git 工作流 | 优先遵循目标仓库已有发布策略和自动化 |
| 完成标准 | PR 已合并并回到最新 `main` | 制品已发布，并从真实消费者环境验证成功 |

`production-release` 不固定使用 `main`、`origin`、stash、squash merge 或 `git add -A`。它也吸收了 [`yeet`](https://github.com/openai/skills/tree/main/skills/.curated/yeet) 的本地 Git 与托管平台分工、draft PR、防重复、PR 模板识别、保留已有 PR 状态与正文、无交互 CLI 调用和不加 agent 署名等规范，但不会强制依赖 `gh`，也不会在 PR 创建后停止。

<details>
<summary><strong>项目结构与维护说明</strong></summary>

```text
production-release/
├── .github/workflows/validate.yml # Agent Skill 结构 CI 校验
├── agents/openai.yaml             # Codex 界面信息和默认提示（其他 agent 不需要）
├── assets/readme/hero.svg         # README 视觉标题与发布链路概览
├── references/github.md           # GitHub PR、检查、合并、tag 与 Release 命令
├── references/registries.md       # npm、PyPI、Cargo、容器与 Go 的发布检查命令
├── scripts/configure-user-skill.sh # 个人源码联动检查与安装
├── tests/                          # 链接安装行为测试
├── .gitignore                     # 本地过程文件忽略规则
├── LICENSE                        # MIT 许可证
├── README.md                      # 用户与维护说明
└── SKILL.md                       # Agent 执行规范
```

本项目本身不包含守护进程、运行时服务、生产依赖或需要编译的可执行文件。`SKILL.md` 是唯一执行入口，`references/` 按需加载，`agents/openai.yaml` 提供 Codex 界面名称、简述和默认调用提示；不可变 Git tag 和 GitHub Release 标识正式版本，Skills CLI 负责将选定版本安装到规范目录。

每次 PR 和向 `main` 的推送都会执行 `Validate skill` 工作流，检查 `SKILL.md` 的名称、描述、`compatibility` 长度、500 行上限和本地链接，`agents/openai.yaml` 的关键字段，以及源码联动脚本的语法和备份/迁移行为。修改发布行为时，请同时说明成功路径、失败路径和恢复方式，不要为单一仓库硬编码分支名、合并策略、包管理器或托管平台。

</details>

## License

[MIT](./LICENSE)
