# Controllability & Generalization

## When to Use

- 评估模型对输入条件（text prompt, action, layout 等）的响应精度
- 测试 OOD（out-of-distribution）泛化能力
- 评估 zero-shot / few-shot 场景下的表现
- 检查模型是否"过拟合"到训练分布

## Prerequisites

- 生成样本 + 对应的控制条件（prompt / action sequence / layout）
- 测试 prompt 集（in-distribution + OOD）
- CLIP 模型（用于 text-video alignment）
- （可选）OOD 测试集

## Procedure

### Step 1: Prompt Adherence Test

```bash
python scripts/controllability_eval.py \
  --samples results/samples/$EXP_ID/ \
  --prompts configs/test_prompts.json \
  --mode prompt_adherence \
  --output results/controllability/$EXP_ID.json
```

评估生成结果是否准确反映了输入条件：
- Text-video CLIP similarity（prompt 与生成视频的语义对齐度）
- 关键元素检查（prompt 提到"红色球"，视频中是否有红色球）
- 动作准确性（如果有 action 条件，动作是否被正确执行）

### Step 2: OOD Generalization Test

使用训练分布外的条件测试：
- 未见过的物体组合（"紫色大象在月球上跳舞"）
- 未见过的场景（训练集没有的环境）
- 极端条件（非常长的 prompt、矛盾的指令）

对比 in-distribution vs OOD 的分数差距：
- 差距小 → 泛化能力强
- 差距大 → 模型过拟合训练分布

### Step 3: Compositional Understanding

测试模型对组合概念的理解：
- 属性绑定："红色球和蓝色方块"（不是蓝色球和红色方块）
- 空间关系："A 在 B 上面"
- 数量："三只猫"（不是两只或四只）
- 时序指令："先 A 然后 B"

### Step 4: Scoring

```
controllability_score = weighted_mean(
  prompt_adherence,        # CLIP similarity, 0-1
  element_accuracy,        # 关键元素命中率, 0-1
  ood_generalization,      # OOD vs ID 的分数比, 0-1
  compositional_accuracy   # 组合理解准确率, 0-1
)
```

## Output Format

```json
{
  "skill": "controllability",
  "checkpoint": "ckpt-042",
  "overall_score": 0.72,
  "per_aspect": {
    "prompt_adherence": {"score": 0.81, "clip_sim_mean": 0.287},
    "element_accuracy": {"score": 0.75, "hit_rate": "45/60"},
    "ood_generalization": {"score": 0.58, "id_score": 0.81, "ood_score": 0.47},
    "compositional": {"score": 0.63, "attribute_binding": 0.7, "spatial": 0.6, "counting": 0.55}
  },
  "weakest_area": "counting and spatial relations",
  "summary": "Good prompt adherence but weak compositional understanding, especially counting."
}
```

## Integration with Knowledge Base

- 泛化能力趋势记录到 knowledge-base.yaml
- 弱项（如 counting）触发针对性的训练数据建议
- OOD 失败案例输入 failure-analysis

## Evolution Hooks

- 测试 prompt 集可扩展（根据应用场景新增）
- OOD 测试集随模型能力提升而更新（之前的 OOD 变成 ID）
- 组合理解测试可细化（新增更复杂的组合类型）
