# Video Quality Metrics

## When to Use

- 快速定量评估生成视频的整体质量
- 对比不同 checkpoint / 不同配置的生成效果
- 作为粗筛手段，决定是否值得做更深入的定性评测

## Prerequisites

- 生成样本：一组视频文件（mp4/avi）或图像序列目录
- 参考数据集：真实视频样本（用于 FVD/FID 计算）
- Python 环境：torch, torchvision, scipy, lpips

## Procedure

### Step 1: Sample Generation

如果还没有生成样本，先从 checkpoint 生成：

```bash
python scripts/generate_samples.py \
  --checkpoint $CHECKPOINT_PATH \
  --num_samples $NUM_SAMPLES \
  --output_dir results/samples/$EXP_ID/ \
  --seeds "42,123,456,789" \
  --num_frames 16 \
  --resolution 256
```

固定 seeds 确保可复现。

### Step 2: Compute Metrics

```bash
python scripts/compute_metrics.py \
  --generated results/samples/$EXP_ID/ \
  --reference $REFERENCE_PATH \
  --metrics fvd,fid,lpips,ssim \
  --output results/metrics/$EXP_ID.json
```

各指标说明：
- **FVD (Fréchet Video Distance)**: 视频级分布距离，越低越好。对采样数敏感，建议 ≥2048 样本
- **FID (Fréchet Inception Distance)**: 帧级图像质量，越低越好
- **LPIPS (Learned Perceptual Image Patch Similarity)**: 感知相似度，越低越好
- **SSIM (Structural Similarity)**: 结构相似度，越高越好

用户可以只选择部分指标（如快速评测只跑 FVD）。

### Step 3: Results Interpretation

读取结果并与历史对比：

```bash
python scripts/compute_metrics.py --compare results/metrics/$EXP_ID.json --baseline results/metrics/$BASELINE_ID.json
```

解读指南：
- FVD 改善 >5% → 显著提升
- FVD 改善 <2% → 可能是噪声，需要更多样本验证
- FID 和 FVD 方向不一致 → 可能是时序质量变化（FID 只看单帧）
- LPIPS 改善但 SSIM 下降 → 感知质量提升但像素级偏差增大（通常可接受）

### Step 4: Anomaly Detection

检查是否有异常：
- 某个 seed 的结果远差于其他 → 可能触发了特定失败模式
- 指标方差过大 → 样本数不够或模型不稳定
- 所有指标同时大幅恶化 → 训练可能崩溃，检查 loss 曲线

## Output Format

```json
{
  "skill": "video-quality",
  "checkpoint": "ckpt-042",
  "num_samples": 2048,
  "metrics": {
    "fvd": {"value": 142.3, "delta_vs_baseline": -12.5, "delta_pct": "-8.1%"},
    "fid": {"value": 18.7, "delta_vs_baseline": -2.1, "delta_pct": "-10.1%"},
    "lpips": {"value": 0.234, "delta_vs_baseline": -0.015, "delta_pct": "-6.0%"},
    "ssim": {"value": 0.847, "delta_vs_baseline": 0.012, "delta_pct": "+1.4%"}
  },
  "summary": "All metrics improved vs baseline. FVD -8.1% is significant.",
  "anomalies": [],
  "recommendation": "Checkpoint is an improvement. Proceed to qualitative eval."
}
```

## Integration with Knowledge Base

- 指标趋势写入 `knowledge-base.yaml`（如"FVD 在 batch_size>64 时不稳定"）
- 异常发现触发 failure-analysis
- 采样策略经验（如"FVD 需要 ≥2048 样本"）作为 best practice 记录

## Evolution Hooks

- `configs/eval_profiles/` 中的 num_samples 和 metrics 列表可调整
- 知识库中的采样经验指导未来的默认参数
- 如果团队引入新指标（如 VBench），可扩展 compute_metrics.py 并在此文件中添加说明
