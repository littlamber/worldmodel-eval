# Agent-as-a-Judge

## When to Use

- 需要对生成结果做定性判断（定量指标无法完全捕捉的质量差异）
- 模型对比：两个 checkpoint 的生成结果哪个更好
- 验证定量指标的可靠性（定量说好但看起来不好时）
- 需要按特定维度（如"物体持久性"）细粒度评估时

## Prerequisites

- 生成样本：视频文件或图像序列，路径由用户指定
- 评分标准（rubric）：从 `knowledge/judging-criteria/` 加载，或使用默认标准
- （可选）对比基线样本

## Procedure

### Step 1: Load Rubric

```bash
# 读取评分标准
cat knowledge/judging-criteria/default-rubric.yaml
# 或用户指定的自定义标准
cat knowledge/judging-criteria/custom/{rubric_name}.yaml
```

如果用户指定了评测维度但没有对应 rubric，则根据维度名称动态生成评分标准（1-5分制），并保存到 `knowledge/judging-criteria/custom/` 供复用。

### Step 2: Sample Selection

- 如果样本数量 > 20，随机抽取 20 个代表性样本
- 如果有质量评分（来自 video-quality 等），优先选择分布两端的样本（最好和最差的）
- 记录选择策略，确保可复现

### Step 3: Per-Sample Scoring

对每个样本，按 rubric 中的每个维度打分：

```
样本: sample_017.mp4
维度: object_permanence
分数: 3/5
理由: 球在被墙遮挡后重新出现时颜色从红变为橙，物体身份基本保持但属性不一致
```

### Step 4: Cross-Sample Comparison

- 按总分排名所有样本
- 识别最佳/最差案例
- 找出维度间的矛盾（某样本物理分高但时序分低）

### Step 5: Synthesis Report

输出结构化总结：
- 各维度平均分和分布
- Top-3 最佳样本及原因
- Top-3 最差样本及原因
- 与定量指标的一致性/矛盾点
- 建议关注的问题

### Step 6: Rubric Evolution Check

评测完成后自动检查：
- 分数分布是否合理？（全是4-5分 → 标准太松，需要细化）
- 是否发现了现有维度无法描述的问题？（→ 建议新增维度）
- 某个维度是否已经不再有区分度？（→ 考虑提高标准或合并）

如有更新建议，写入 `knowledge/evolution-log.yaml` 并修改 rubric 文件。

## Output Format

```json
{
  "skill": "agent-judge",
  "rubric_used": "default-rubric",
  "num_samples_evaluated": 20,
  "dimensions": ["object_permanence", "visual_quality", "motion_naturalness"],
  "scores": {
    "object_permanence": {"mean": 3.4, "std": 0.8, "min": 1, "max": 5},
    "visual_quality": {"mean": 4.1, "std": 0.5, "min": 3, "max": 5},
    "motion_naturalness": {"mean": 2.8, "std": 1.1, "min": 1, "max": 5}
  },
  "rankings": ["sample_003", "sample_017", "..."],
  "key_findings": ["motion_naturalness is the weakest dimension", "..."],
  "rubric_evolution_suggested": true,
  "suggested_changes": ["Add 'fluid_behavior' dimension based on observed water artifacts"]
}
```

## Integration with Knowledge Base

- 评测发现写入 `knowledge-base.yaml` 的 insights
- 新发现的问题类型触发 failure-analysis 子技能
- Rubric 更新记录在 `knowledge/evolution-log.yaml`

## Evolution Hooks

- `knowledge/judging-criteria/default-rubric.yaml` — 默认评分标准，可被本技能自动更新
- `knowledge/judging-criteria/custom/` — 团队自定义标准，手动管理
- 每次评测后的 Rubric Evolution Check 是自进化的核心机制
