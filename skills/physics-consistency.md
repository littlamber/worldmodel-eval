# Physics Consistency

## When to Use

- 关注生成视频中物体运动是否符合物理规律
- 评估重力、碰撞、物体持久性、流体行为等
- 世界模型的核心能力之一：能否学到物理世界的规则

## Prerequisites

- 生成样本：包含物体运动的视频（非静态场景）
- （可选）物理分类器模型 `physics_classifier.pt`
- （可选）物体检测/追踪工具用于轨迹分析

## Procedure

### Step 1: Scene Categorization

将生成样本按场景类型分类：
- 刚体运动（球、方块的抛掷/滚动）
- 碰撞场景（物体间碰撞）
- 重力场景（自由落体、抛物线）
- 流体场景（水流、烟雾）
- 遮挡场景（物体被遮挡后重现）

不同场景适用不同的物理规则检查。

### Step 2: Physics Rule Checks

```bash
python scripts/physics_eval.py \
  --samples results/samples/$EXP_ID/ \
  --tests object_permanence,gravity,collision,trajectory_smoothness \
  --output results/physics/$EXP_ID.json
```

各测试项：
- **object_permanence**: 物体是否在遮挡后保持存在和属性一致
- **gravity**: 自由落体加速度是否合理，是否有"悬浮"现象
- **collision**: 碰撞后运动方向是否合理（动量守恒近似）
- **trajectory_smoothness**: 运动轨迹是否平滑（无瞬移/突变）
- **fluid_dynamics**: 流体行为是否自然（可选，计算量大）

### Step 3: Violation Detection

对每个违反物理规则的案例：
- 标记违反类型和时间戳（第几帧）
- 评估严重程度（轻微抖动 vs 完全违反）
- 截取关键帧作为证据

### Step 4: Scoring

每个测试项输出 0-1 分数：
- 1.0: 完全符合物理规则
- 0.7-0.9: 轻微违反（人眼可能注意不到）
- 0.4-0.6: 明显违反（看起来不自然）
- 0.0-0.3: 严重违反（物理世界不可能发生）

综合分数 = 各项加权平均（权重可在 eval_config 中配置）

### Step 5: Comparison with Baseline

如果有基线结果，对比各项分数变化，特别关注：
- 某项大幅退步 → 可能是训练数据或架构变更的副作用
- 某项突破性提升 → 记录为有效改进

## Output Format

```json
{
  "skill": "physics-consistency",
  "checkpoint": "ckpt-042",
  "overall_score": 0.73,
  "per_test": {
    "object_permanence": {"score": 0.68, "violations": 8, "total_tested": 25},
    "gravity": {"score": 0.82, "violations": 3, "total_tested": 18},
    "collision": {"score": 0.71, "violations": 5, "total_tested": 15},
    "trajectory_smoothness": {"score": 0.79, "violations": 4, "total_tested": 20}
  },
  "worst_violations": [
    {"sample": "sample_017.mp4", "frame": 24, "type": "object_permanence", "description": "球在遮挡后消失"}
  ],
  "summary": "Object permanence remains the weakest area. Gravity handling improved vs baseline."
}
```

## Integration with Knowledge Base

- 物理违反案例直接输入 failure-analysis 子技能
- 各项分数趋势记录到 knowledge-base.yaml
- 严重违反触发新的失败模式记录

## Evolution Hooks

- 测试项列表可扩展（团队发现新的物理违反类型时）
- 权重可根据研究重点调整
- 物理分类器模型可更新（更准确的自动检测）
