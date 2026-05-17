# Temporal Coherence

## When to Use

- 关注视频帧间的一致性和连贯性
- 评估长程依赖能力（远距离帧之间的关联）
- 检测闪烁、跳变、因果关系错误

## Prerequisites

- 生成样本：多帧视频（建议 ≥16 帧）
- Python 环境：torch, opencv, CLIP (for frame similarity)

## Procedure

### Step 1: Frame-level Analysis

```bash
python scripts/temporal_coherence.py \
  --samples results/samples/$EXP_ID/ \
  --methods optical_flow,clip_similarity,motion_smoothness \
  --window_size 16 \
  --output results/temporal/$EXP_ID.json
```

### Step 2: Evaluation Methods

**Optical Flow Consistency**:
- 计算相邻帧间光流
- 检查光流的时序平滑性（突变 = 不连贯）
- 分数：光流变化的平滑度（0-1）

**CLIP Frame Similarity**:
- 用 CLIP 编码每帧，计算相邻帧余弦相似度
- 正常视频：相邻帧相似度高（>0.9），远距帧逐渐降低
- 异常：相邻帧相似度突降（闪烁/跳变）

**Motion Smoothness**:
- 追踪关键点的运动轨迹
- 计算轨迹的二阶导数（加速度）
- 异常高的加速度 = 不自然的运动突变

**Long-range Dependency** (可选):
- 检查视频首尾帧的语义一致性
- 场景是否保持连贯（没有无故切换）
- 物体属性是否保持（颜色、大小不突变）

### Step 3: Inconsistency Localization

对每个检测到的不连贯点：
- 标记具体帧号
- 分类不连贯类型：flicker / jump_cut / causal_error / drift
- 评估影响范围（单帧闪烁 vs 持续漂移）

### Step 4: Scoring

```
overall_coherence = weighted_mean(
  optical_flow_smoothness,    # 权重 0.3
  clip_frame_consistency,     # 权重 0.3
  motion_smoothness,          # 权重 0.2
  long_range_consistency      # 权重 0.2
)
```

## Output Format

```json
{
  "skill": "temporal-coherence",
  "checkpoint": "ckpt-042",
  "overall_score": 0.81,
  "per_method": {
    "optical_flow_smoothness": 0.85,
    "clip_frame_consistency": 0.79,
    "motion_smoothness": 0.82,
    "long_range_consistency": 0.76
  },
  "inconsistencies": [
    {"sample": "sample_005.mp4", "frame": 12, "type": "flicker", "severity": "mild"},
    {"sample": "sample_023.mp4", "frame": 8, "type": "jump_cut", "severity": "severe"}
  ],
  "summary": "Long-range consistency is the weakest. Flicker mostly resolved vs baseline."
}
```

## Integration with Knowledge Base

- 不连贯点输入 failure-analysis 做模式归纳
- 时序能力趋势记录到 knowledge-base.yaml
- 如果 long_range 持续低分 → 建议增大 temporal attention

## Evolution Hooks

- window_size 可根据模型能力调整（模型变强 → 测试更长序列）
- 权重可根据研究重点调整
- 可新增评测方法（如 video-level CLIP score）
