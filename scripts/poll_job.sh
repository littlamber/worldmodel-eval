#!/bin/bash
# Poll training job status
# Usage: bash scripts/poll_job.sh [--summary] [--watch]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
RUN_DIR="$PROJECT_DIR/.run"

SUMMARY_MODE=false
WATCH_MODE=false

while [[ $# -gt 0 ]]; do
  case $1 in
    --summary) SUMMARY_MODE=true; shift ;;
    --watch) WATCH_MODE=true; shift ;;
    *) shift ;;
  esac
done

JOB_FILE="$RUN_DIR/current_job.json"
PID_FILE="$RUN_DIR/current_pid"

if [[ ! -f "$JOB_FILE" ]]; then
  echo "No active job found."
  exit 0
fi

# Read job info
PID=$(cat "$PID_FILE" 2>/dev/null || echo "")
EXP_ID=$(python3 -c "import json; print(json.load(open('$JOB_FILE'))['exp_id'])" 2>/dev/null || echo "unknown")
LOG_FILE=$(python3 -c "import json; print(json.load(open('$JOB_FILE'))['log_file'])" 2>/dev/null || echo "")
START_TIME=$(python3 -c "import json; print(json.load(open('$JOB_FILE'))['start_time'])" 2>/dev/null || echo "")

# Check if process is alive
if [[ -n "$PID" ]] && kill -0 "$PID" 2>/dev/null; then
  STATUS="running"
else
  STATUS="completed"
fi

if $SUMMARY_MODE; then
  # One-line summary for skill dynamic context
  if [[ "$STATUS" == "running" ]]; then
    ELAPSED=$(( $(date +%s) - $(date -d "$START_TIME" +%s 2>/dev/null || echo "0") ))
    ELAPSED_MIN=$(( ELAPSED / 60 ))
    GPU_UTIL=$(nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader 2>/dev/null | head -1 || echo "N/A")
    LAST_LOSS=$(grep -oP 'loss[=: ]+\K[0-9.]+' "$LOG_FILE" 2>/dev/null | tail -1 || echo "N/A")
    echo "RUNNING | $EXP_ID | ${ELAPSED_MIN}min | GPU: $GPU_UTIL | Loss: $LAST_LOSS"
  else
    echo "COMPLETED | $EXP_ID | $(tail -1 "$LOG_FILE" 2>/dev/null || echo 'check logs')"
  fi
  exit 0
fi

# Full status report
echo "=== Job Status ==="
echo "Experiment: $EXP_ID"
echo "Status: $STATUS"
echo "PID: $PID"
echo "Started: $START_TIME"
echo ""

if [[ "$STATUS" == "running" ]]; then
  echo "--- GPU Utilization ---"
  nvidia-smi --query-gpu=index,utilization.gpu,memory.used,memory.total --format=csv,noheader 2>/dev/null || echo "nvidia-smi not available"
  echo ""

  echo "--- Recent Log (last 10 lines) ---"
  tail -10 "$LOG_FILE" 2>/dev/null || echo "Log file not found"
  echo ""

  echo "--- Latest Loss ---"
  grep -oP 'loss[=: ]+[0-9.]+' "$LOG_FILE" 2>/dev/null | tail -5 || echo "No loss values found in log"
else
  echo "--- Final Log Lines ---"
  tail -20 "$LOG_FILE" 2>/dev/null || echo "Log file not found"

  # Check exit code
  if wait "$PID" 2>/dev/null; then
    echo ""
    echo "Exit status: SUCCESS"
  else
    echo ""
    echo "Exit status: FAILED (check log for errors)"
  fi
fi
