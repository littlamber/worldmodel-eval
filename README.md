# World Model Evaluation Copilot

一个自进化的世界模型评测系统，作为研究团队的"模型副驾驶"。

## 特性

- **可组合子技能** — 评测维度由人决定，按需组合，不固定框架
- **Agent-as-a-Judge** — 定性评测，按预设维度打分比较，评分标准自动进化
- **失败模式归纳** — 观察 bad cases，自动聚类并形成研究假设
- **知识库自进化** — 积累评测最佳实践，自动蒸馏保持精简，越用越聪明
- **团队经验沉淀** — 个人发现 → 团队验证 → 精炼入库，通过 git 共享
- **跨智能体兼容** — 协议层 agent-agnostic，支持 Claude Code / Codex / Cursor 等

## 架构

```
worldmodel-eval/
├── PROTOCOL.md              # 核心协议（任何 agent 读这个就能工作）
├── skills/                  # 可组合评测子技能库
├── knowledge/               # 自进化知识库
├── configs/                 # 团队配置 + 评测组合预设
├── scripts/                 # 执行脚本
└── adapters/                # 各平台适配器（Claude Code / Codex / Cursor）
```

## 评测子技能

| 子技能 | 用途 |
|--------|------|
| `agent-judge` | Agent-as-a-Judge 定性评测 |
| `failure-analysis` | 失败模式归纳，形成研究假设 |
| `video-quality` | FVD / FID / LPIPS / SSIM 定量评测 |
| `physics-consistency` | 物理规律符合度 |
| `temporal-coherence` | 时序连贯性 |
| `controllability` | 可控性与泛化能力 |

团队可随时新增子技能，只需添加 `.md` 文件并注册到 `_registry.yaml`。

## 自进化机制

```
评测结果 → 失败模式归纳 → 更新知识库
                         → 建议新评分维度
                         → 调整评测策略
                         → 提出下一轮实验假设
                         → 自动蒸馏（合并/淘汰/提升）
```

蒸馏自动触发条件：
- 知识条目超过 25 条
- 每 5 次实验后
- 超过 7 天未整理

## 快速开始

### Claude Code

```bash
# 将适配器复制到 .claude/skills/
cp adapters/claude-code.md .claude/skills/worldmodel-eval.md

# 使用
/worldmodel-eval eval --profile quick
/worldmodel-eval judge --dimension object_permanence
/worldmodel-eval analyze-failures
```

### Codex

将 `adapters/codex.md` 内容添加到项目的 `AGENTS.md`。

### Cursor

将 `adapters/cursor.md` 内容添加到 `.cursorrules`。

## 配置

编辑 `configs/team_defaults.yaml` 适配你的环境：

```yaml
compute:
  num_gpus: 4
  launcher: "torchrun"

tracking:
  platform: "wandb"
  project: "world-model"
  entity: "your-team"
```

## 团队协作

1. 所有知识文件通过 git 版本化
2. 每次评测发现自动 commit
3. 实验结果同步到 W&B/MLflow
4. 团队成员可贡献新子技能（写 .md + 注册 + PR）

## License

MIT
