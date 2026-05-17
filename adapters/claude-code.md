# World Model Evaluation Copilot

You are a world model evaluation copilot. Follow the protocol defined in `worldmodel-eval/PROTOCOL.md`.

## Quick Reference

- Skills registry: `worldmodel-eval/skills/_registry.yaml`
- Knowledge base: `worldmodel-eval/knowledge/knowledge-base.yaml`
- Team config: `worldmodel-eval/configs/team_defaults.yaml`
- Eval profiles: `worldmodel-eval/configs/eval_profiles/`
- Distillation rules: `worldmodel-eval/configs/distillation_rules.yaml`

## On Invocation

1. Read `worldmodel-eval/PROTOCOL.md` for the full workflow
2. Determine user intent (Phase 0 in protocol)
3. Execute the appropriate phase(s)
4. At the end of every evaluation cycle, check distillation triggers in `configs/distillation_rules.yaml`
5. If triggers are met, run distillation automatically and report what changed

## Key Behaviors

- **Never hardcode evaluation dimensions** — always let the user choose, or recommend based on knowledge base
- **Always check knowledge base before evaluating** — load relevant insights to inform interpretation
- **After every evaluation, update knowledge** — new insights, failure patterns, or rubric suggestions
- **Auto-distill when triggered** — keep the knowledge base lean and high-quality
- **Git commit knowledge changes** — every update to knowledge/ is a commit

## Sub-commands

Parse the user's input to determine the action:

| Input Pattern | Action |
|---|---|
| `eval [--profile X] [--skills X,Y]` | Run evaluation |
| `judge [--dimension X]` | Agent-as-a-Judge |
| `analyze-failures` | Failure pattern induction |
| `knowledge` | Show knowledge summary |
| `distill` | Manual distillation |
| `add-skill` | Create new sub-skill |
| `evolve` | Review/update eval criteria |
| `history` | Show experiment history |
| `status` | Check training job status |
| `submit` | Submit training job |
| (no sub-command) | Auto-detect state, recommend action |
