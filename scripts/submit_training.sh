#!/bin/bash
# Submit training job (non-blocking)
# Usage: bash scripts/submit_training.sh --config PATH [--exp-id ID]

set -euo pipefail

CONFIG=""
EXP_ID=""
NUM_GPUS=""
LAUNCHER="torchrun"
EXTRA_ARGS=""

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
RUN_DIR="$PROJECT_DIR/.run"

while [[ $# -gt 0 ]]; do
  case $1 in
    --config) CONFIG="$2"; shift 2 ;;
    --exp-id) EXP_ID="$2"; shift 2 ;;
    --num-gpus) NUM_GPUS="$2"; shift 2 ;;
    --launcher) LAUNCHER="$2"; shift 2 ;;
    --) shift; EXTRA_ARGS="$*"; break ;;
    *) echo "Unknown option: $1"; exit 1 ;;
  esac
done

if [[ -z "$CONFIG" ]]; then
  echo "Error: --config is required (path to training config)"
  exit 1
fi

if [[ -z "$EXP_ID" ]]; then
  EXP_ID="train-$(date +%Y%m%d-%H%M%S)"
fi

if [[ -z "$NUM_GPUS" ]]; then
  NUM_GPUS=$(nvidia-smi -L 2>/dev/null | wc -l || echo "1")
fi

mkdir -p "$RUN_DIR"
LOG_FILE="$RUN_DIR/$EXP_ID.log"

echo "=== Submitting Training Job ==="
echo "Config: $CONFIG"
echo "Experiment ID: $EXP_ID"
echo "GPUs: $NUM_GPUS"
echo "Launcher: $LAUNCHER"
echo "Log: $LOG_FILE"
echo ""

# Build launch command
if [[ "$LAUNCHER" == "torchrun" ]]; then
  CMD="torchrun --nproc_per_node=$NUM_GPUS train.py --config $CONFIG $EXTRA_ARGS"
elif [[ "$LAUNCHER" == "deepspeed" ]]; then
  CMD="deepspeed --num_gpus=$NUM_GPUS train.py --config $CONFIG $EXTRA_ARGS"
else
  echo "Error: Unknown launcher '$LAUNCHER'"
  exit 1
fi

echo "Command: $CMD"
echo ""

# Launch in background
nohup $CMD > "$LOG_FILE" 2>&1 &
PID=$!

# Record PID and metadata
echo "$PID" > "$RUN_DIR/current_pid"
cat > "$RUN_DIR/current_job.json" << EOF
{
  "pid": $PID,
  "exp_id": "$EXP_ID",
  "config": "$CONFIG",
  "num_gpus": $NUM_GPUS,
  "launcher": "$LAUNCHER",
  "start_time": "$(date -Iseconds)",
  "log_file": "$LOG_FILE",
  "status": "running"
}
EOF

echo "Job submitted! PID: $PID"
echo "Monitor with: bash scripts/poll_job.sh"
echo "Logs: tail -f $LOG_FILE"
