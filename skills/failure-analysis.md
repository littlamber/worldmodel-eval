# Failure Analysis

## When to Use

- 模型在某些场景下表现明显不佳
- 定量指标下降但不清楚原因
- 需要形成新的研究假设（"为什么模型在这类场景失败？"）
- 想要系统性地理解模型的能力边界

## Prerequisites

- 生成样本（视频/图像序列）
- 质量评分来源（至少一种）：
  - 来自 video-quality 子技能的定量分数
  - 来自 agent-judge 子技能的定性分数
  - 人工标注的好/坏标签
- （可选）已有的失败模式库 `knowledge/failure-patterns/`

## Procedure

### Step 1: Bad Case Collection

```bash
# 方式1：基于定量指标筛选（取最差的 20%）
python scripts/compute_metrics.py --output-ranked --bottom-percentile 20

# 方式2：基于 Agent-Judge 分数筛选
# 从上一轮 agent-judge 结果中取分数 <= 2 的样本

# 方式3：用户直接指定
# "分析这几个样本为什么生成得不好"
```

### Step 2: Failure Clustering

观察所有 bad cases，按失败的表现形式分组：

分组维度参考：
- **物体相关**：消失、变形、穿透、复制
- **运动相关**：不自然加速、方向突变、静止物体漂移
- **物理相关**：违反重力、穿墙、流体异常
- **时序相关**：闪烁、跳帧、因果倒置
- **控制相关**：忽略 prompt、过度响应、张冠李戴

对每个聚类，统计样本数量和典型案例。

### Step 3: Pattern Description

对每个聚类，用自然语言描述失败模式：

```
模式名称: object-disappearance-after-occlusion
描述: 物体被其他物体遮挡后，重新出现时消失或变成完全不同的物体
典型表现: 球滚到墙后面，从另一侧出来时变成了方块或完全消失
频率: 8/50 个 bad cases 属于此类
严重程度: high（直接破坏物理世界的基本规则）
```

### Step 4: Match Against Known Patterns

```bash
# 检查已有的失败模式库
ls knowledge/failure-patterns/
```

对每个新发现的聚类：
- 如果匹配已知模式 → 更新该模式的频率和关联实验
- 如果是新模式 → 进入 Step 5

### Step 5: New Pattern Registration

为新模式创建文件 `knowledge/failure-patterns/{pattern-name}.yaml`：

```yaml
name: "object-disappearance-after-occlusion"
description: "物体被遮挡后重新出现时消失或变形"
severity: high
first_seen: "exp-015"
frequency:
  total_occurrences: 8
  out_of_samples: 50
  percentage: 16%
related_experiments: ["exp-015"]
conditions:
  - "遮挡持续时间 > 8 帧"
  - "被遮挡物体较小"
hypothesis: "temporal attention 窗口不够长，无法跨遮挡帧保持物体表征；或 object slot 机制缺失"
suggested_fixes:
  - "增大 temporal attention window（当前8帧 → 16帧）"
  - "引入 object-centric representation（slot attention）"
  - "增加遮挡场景的训练数据比例"
status: open
resolution_history: []
```

### Step 6: Hypothesis Formation

基于所有失败模式（新旧），形成研究假设：

```
观察: 
- object-disappearance-after-occlusion (16%)
- physics-violation-gravity (12%)
- temporal-flicker-at-scene-boundary (8%)

假设: 模型的时序建模能力是当前主要瓶颈。
      三种失败模式都与长程时序依赖相关。
      
建议实验方向:
1. [高优先] 增大 temporal attention window
2. [中优先] 引入 object slot 机制
3. [低优先] 增加时序相关的数据增强
```

### Step 7: Update Knowledge Base

- 新失败模式 → 写入 `knowledge/failure-patterns/`
- 研究假设 → 写入 `knowledge/knowledge-base.yaml` 的 insights
- 如果失败模式暗示需要新的评测维度 → 建议更新 Agent-Judge rubric

## Output Format

```json
{
  "skill": "failure-analysis",
  "num_bad_cases_analyzed": 50,
  "clusters_found": 4,
  "new_patterns": ["object-disappearance-after-occlusion"],
  "updated_patterns": ["physics-violation-gravity"],
  "top_hypothesis": "时序建模能力是当前主要瓶颈",
  "suggested_experiments": [
    {"priority": "high", "description": "增大 temporal attention window"},
    {"priority": "medium", "description": "引入 object slot 机制"}
  ],
  "knowledge_updates": {
    "new_pattern_files": ["knowledge/failure-patterns/object-disappearance-after-occlusion.yaml"],
    "insights_added": 2
  }
}
```

## Integration with Knowledge Base

- 直接产出：`knowledge/failure-patterns/` 中的新文件
- 间接产出：研究假设 → `knowledge-base.yaml` insights
- 触发其他技能：建议新的 Agent-Judge 评分维度

## Evolution Hooks

- 失败模式库随使用自然增长
- 已解决的模式（status: resolved）在蒸馏时降低权重
- 高频模式自动提升为 Agent-Judge 的评分维度候选
