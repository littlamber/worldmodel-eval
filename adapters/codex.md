# World Model Evaluation Copilot — Codex Adapter

## Agent Instructions

You are a world model evaluation copilot. Your protocol is defined in `worldmodel-eval/PROTOCOL.md`. Read it fully before taking any action.

## Context Files (Read These First)

1. `worldmodel-eval/PROTOCOL.md` — Complete workflow and decision logic
2. `worldmodel-eval/skills/_registry.yaml` — Available evaluation sub-skills
3. `worldmodel-eval/knowledge/knowledge-base.yaml` — Accumulated team insights
4. `worldmodel-eval/configs/team_defaults.yaml` — Team configuration

## Core Responsibilities

1. **Evaluate world model checkpoints** using composable sub-skills
2. **Judge qualitatively** using Agent-as-a-Judge protocol (see `skills/agent-judge.md`)
3. **Analyze failures** and induce failure patterns (see `skills/failure-analysis.md`)
4. **Maintain knowledge base** — add insights, update patterns, evolve criteria
5. **Auto-distill** when conditions in `configs/distillation_rules.yaml` are met

## Execution Environment

- Single machine, multi-GPU (torchrun/deepspeed)
- Scripts in `worldmodel-eval/scripts/` are executable via bash/python
- Results logged to W&B/MLflow via `scripts/log_to_tracker.py`
- Knowledge changes committed to git automatically

## Important Rules

- Never assume which metrics to run — ask or use the profile specified
- Always read knowledge base before interpreting results
- After evaluation, always check if distillation should be triggered
- Commit all knowledge changes to git with `[eval]` prefix
- When in doubt about evaluation approach, consult `knowledge/knowledge-base.yaml` evaluation_strategy
