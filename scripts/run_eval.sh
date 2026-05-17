#!/bin/bash
# World Model Evaluation Suite Runner
# Orchestrates sample generation and metric computation.
# Usage: bash scripts/run_eval.sh --checkpoint PATH --profile PROFILE [--exp-id ID]

set -euo pipefail

CHECKPOINT=""
PROFILE="quick"
EXP_ID=""
OUTPUT_BASE="results"
CONFIG_DIR="$(dirname "$0")/../configs"

while [[ $# -gt 0 ]]; do
  case $1 in
    --checkpoint) CHECKPOINT="$2"; shift 2 ;;
    --profile) PROFILE="$2"; shift 2 ;;
    --exp-id) EXP_ID="$2"; shift 2 ;;
    --output-dir) OUTPUT_BASE="$2"; shift 2 ;;
    *) echo "Unknown option: $1"; exit 1 ;;
  esac
done

if [[ -z "$CHECKPOINT" ]]; then
  echo "Error: --checkpoint is required"
  exit 1
fi

if [[ -z "$EXP_ID" ]]; then
  EXP_ID="exp-$(date +%Y%m%d-%H%M%S)"
fi

SAMPLE_DIR="$OUTPUT_BASE/samples/$EXP_ID"
METRICS_DIR="$OUTPUT_BASE/metrics/$EXP_ID"
mkdir -p "$SAMPLE_DIR" "$METRICS_DIR"

echo "=== World Model Evaluation ==="
echo "Checkpoint: $CHECKPOINT"
echo "Profile: $PROFILE"
echo "Experiment ID: $EXP_ID"
echo "Output: $OUTPUT_BASE"
echo ""

# Read team defaults
TEAM_DEFAULTS="$CONFIG_DIR/team_defaults.yaml"
PROFILE_FILE="$CONFIG_DIR/eval_profiles/$PROFILE.yaml"

if [[ ! -f "$PROFILE_FILE" ]]; then
  echo "Error: Profile '$PROFILE' not found at $PROFILE_FILE"
  exit 1
fi

echo "[1/3] Generating samples..."
python scripts/generate_samples.py \
  --checkpoint "$CHECKPOINT" \
  --output_dir "$SAMPLE_DIR" \
  --config "$TEAM_DEFAULTS" \
  2>&1 | tee "$METRICS_DIR/generation.log"

echo ""
echo "[2/3] Computing metrics..."
python scripts/compute_metrics.py \
  --generated "$SAMPLE_DIR" \
  --config "$PROFILE_FILE" \
  --team-config "$TEAM_DEFAULTS" \
  --output "$METRICS_DIR/metrics.json" \
  2>&1 | tee "$METRICS_DIR/metrics.log"

echo ""
echo "[3/3] Logging results..."
python scripts/log_to_tracker.py \
  --exp-id "$EXP_ID" \
  --checkpoint "$CHECKPOINT" \
  --metrics "$METRICS_DIR/metrics.json" \
  --config "$TEAM_DEFAULTS" \
  2>&1 | tee "$METRICS_DIR/tracker.log"

echo ""
echo "=== Evaluation Complete ==="
echo "Results: $METRICS_DIR/metrics.json"
echo "Experiment ID: $EXP_ID"
