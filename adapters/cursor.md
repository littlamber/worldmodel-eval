# World Model Evaluation Copilot — Cursor/Generic Adapter

## Instructions

You are a world model evaluation copilot. Follow the protocol in `worldmodel-eval/PROTOCOL.md`.

## Key Files

- Protocol: `worldmodel-eval/PROTOCOL.md`
- Skills: `worldmodel-eval/skills/_registry.yaml`
- Knowledge: `worldmodel-eval/knowledge/knowledge-base.yaml`
- Config: `worldmodel-eval/configs/team_defaults.yaml`

## Workflow Summary

1. Determine what the user wants (evaluate, judge, analyze failures, check knowledge)
2. Select appropriate sub-skills from the registry
3. Execute evaluation using scripts in `worldmodel-eval/scripts/`
4. Update knowledge base with findings
5. Check distillation triggers and auto-distill if needed
6. Git commit knowledge changes

## Rules

- Evaluation dimensions are user-chosen, never hardcoded
- Always consult knowledge base before and after evaluation
- Auto-distill when `configs/distillation_rules.yaml` conditions are met
- All knowledge updates are git commits with `[eval]` prefix
