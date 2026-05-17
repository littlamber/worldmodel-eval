# World Model Evaluation Protocol

## Overview

This protocol defines a self-evolving evaluation system for world models. Any AI agent (Claude Code, Codex, Cursor, or custom agents) that can read markdown and execute bash commands can follow this protocol.

The system acts as a **model copilot** — it assists researchers in evaluating world models through composable sub-skills, accumulates team knowledge over time, and automatically distills insights to stay lean.

## Core Principles

1. **Human decides what to evaluate** — metrics and dimensions are never hardcoded; the researcher selects which sub-skills to run
2. **Composable sub-skills** — each evaluation capability is an independent unit that can be combined freely
3. **Agent-as-a-Judge** — qualitative assessment using predefined rubrics, complementing quantitative metrics
4. **Failure pattern induction** — observe bad cases, cluster them, form research hypotheses
5. **Self-evolving knowledge base** — the system gets smarter over time through automatic distillation
6. **Team knowledge accumulation** — individual discoveries become shared, validated insights

## Directory Layout

```
worldmodel-eval/
├── PROTOCOL.md              # This file — the agent reads this to know what to do
├── skills/                  # Composable evaluation sub-skills
│   ├── _registry.yaml      # Skill index (always read first)
│   ├── agent-judge.md
│   ├── failure-analysis.md
│   ├── video-quality.md
│   ├── physics-consistency.md
│   ├── temporal-coherence.md
│   └── controllability.md
├── knowledge/               # Self-evolving knowledge base
│   ├── knowledge-base.yaml  # Distilled insights (compact, always loadable)
│   ├── failure-patterns/    # Induced failure modes
│   ├── judging-criteria/    # Agent-as-a-Judge rubrics
│   └── evolution-log.yaml   # Change history of the knowledge base
├── configs/                 # Team configuration
│   ├── team_defaults.yaml
│   ├── distillation_rules.yaml
│   └── eval_profiles/       # Preset skill combinations
├── scripts/                 # Executable evaluation scripts
└── adapters/                # Platform-specific thin wrappers
```

---

## Workflow

### Phase 0: Intent Recognition

When invoked, determine what the user wants:

| User Intent | Action |
|---|---|
| "评测这个 checkpoint" | → Phase 1-4 |
| "分析失败案例" | → Load failure-analysis skill directly |
| "帮我打分比较这两个模型" | → Load agent-judge skill |
| "看看知识库" | → Display knowledge-base.yaml summary |
| "蒸馏/整理知识库" | → Phase 5 (distillation) |
| "新增一个评测子技能" | → Guided skill creation |
| No specific request | → Show current state + recommend next action |

### Phase 1: Skill Selection

1. Read `skills/_registry.yaml` to see available sub-skills
2. If user specified skills → use those
3. If user specified a profile → read `configs/eval_profiles/{profile}.yaml`
4. If neither → recommend based on context and knowledge base's `evaluation_strategy`

Present the selected skill combination to the user for confirmation before proceeding.

### Phase 2: Execution

For each selected sub-skill:
1. Read the skill's .md file for detailed instructions
2. Execute the evaluation (run scripts, analyze outputs)
3. Collect results in standardized format:

```json
{
  "skill": "video-quality",
  "timestamp": "2026-05-17T14:30:00Z",
  "checkpoint": "ckpt-042",
  "metrics": { ... },
  "summary": "one-line human-readable summary",
  "raw_output_path": "path/to/detailed/results"
}
```

### Phase 3: Synthesis

After all skills complete:
1. Aggregate results across dimensions
2. Compare with previous experiments (read `knowledge/knowledge-base.yaml`)
3. Identify improvements, regressions, and new phenomena
4. If failure-analysis was run → check for new failure patterns

### Phase 4: Decision & Knowledge Update

1. **Outcome judgment**: Is this experiment an improvement? (confirmed / refuted / inconclusive)
2. **Hypothesis formation**: Based on results + failure patterns, propose next research direction
3. **Knowledge update**:
   - New insight discovered → append to `knowledge-base.yaml`
   - New failure pattern → create file in `knowledge/failure-patterns/`
   - Judging criteria need update → modify `knowledge/judging-criteria/`
4. **Log everything** to experiment tracker (W&B/MLflow) via `scripts/log_to_tracker.py`
5. **Git commit** the knowledge changes with descriptive message

### Phase 5: Auto-Distillation

Triggered automatically when conditions in `configs/distillation_rules.yaml` are met.

Distillation process:
1. Review all entries in `knowledge-base.yaml`
2. **Merge** similar insights (keep the more general formulation)
3. **Promote** frequently-validated insights (increase confidence)
4. **Demote** insights not referenced in recent experiments (decrease confidence)
5. **Archive** low-confidence + low-access entries (move to a `_archived` section)
6. **Update** `evaluation_strategy` if patterns suggest a better default flow
7. Log the distillation in `knowledge/evolution-log.yaml`

Report: "Distilled knowledge base: merged N entries, archived M, promoted K."

---

## Sub-Skill Interface

Every sub-skill .md file MUST follow this structure:

```markdown
# Skill Name

## When to Use
(Conditions under which this skill is appropriate)

## Prerequisites
(What inputs/data are needed)

## Procedure
(Step-by-step execution instructions)

## Output Format
(Standardized JSON schema for results)

## Integration with Knowledge Base
(How results feed back into the knowledge system)

## Evolution Hooks
(How this skill's criteria/thresholds can be updated over time)
```

---

## Agent-as-a-Judge Protocol

When performing qualitative evaluation:

1. Load the relevant rubric from `knowledge/judging-criteria/`
2. For each sample, score on each dimension (1-5 scale)
3. Provide reasoning for each score (traceability)
4. Cross-sample comparison: rank and summarize
5. Flag cases where quantitative and qualitative assessments diverge
6. After judging, check if rubric needs updating:
   - All scores clustered at one end → criteria too loose/strict
   - New failure mode not captured by any dimension → suggest new dimension

---

## Failure Pattern Induction Protocol

When analyzing failures:

1. Collect low-scoring samples (from quantitative eval or Agent-Judge)
2. Group by visual/behavioral similarity
3. For each cluster, describe the failure mode in natural language
4. Check against existing patterns in `knowledge/failure-patterns/`
5. If new pattern:
   - Create `knowledge/failure-patterns/{pattern-name}.yaml`
   - Include: description, frequency, first_seen, hypothesis, suggested_fix
6. If known pattern:
   - Update frequency count and related experiments
   - Check if previous suggested_fix was attempted and whether it worked

---

## Knowledge Base Schema

`knowledge/knowledge-base.yaml`:
```yaml
version: 1
last_distilled: "2026-05-17"

insights:
  - id: "ins-001"
    insight: "..."
    confidence: high | medium | low
    source_experiments: ["exp-001", "exp-003"]
    contributed_by: ["researcher_a"]
    last_validated: "2026-05-17"
    access_count: 0
    tags: ["fvd", "sampling"]

evaluation_strategy:
  recommended_flow:
    - skill: "video-quality"
      purpose: "Quick quantitative screening"
      condition: "always"
    - skill: "agent-judge"
      purpose: "Qualitative assessment"
      condition: "always"
    - skill: "failure-analysis"
      purpose: "Deep dive on bad cases"
      condition: "when issues detected in prior steps"

meta_learnings:
  - "..."
```

---

## Distillation Rules

See `configs/distillation_rules.yaml` for trigger conditions and thresholds.

Auto-trigger check happens at the END of every Phase 4 (after knowledge update). The agent checks all trigger conditions and runs distillation if any are met.

---

## Cross-Agent Compatibility

This protocol is designed to work with ANY agent that can:
1. Read markdown files
2. Execute bash/python scripts
3. Read and write YAML/JSON files
4. Make git commits

Platform-specific adapters in `adapters/` provide the thin integration layer. The protocol itself contains no platform-specific syntax.

---

## Team Collaboration

- All knowledge files are git-versioned → team shares one brain
- Before modifying knowledge, pull latest to avoid conflicts
- Each knowledge update = one atomic git commit
- Experiment tracker (W&B/MLflow) provides the queryable dashboard
- Individual discoveries go through: observe → record → validate → distill

## Commands Reference

| Command | Description |
|---|---|
| `eval [--profile NAME] [--skills LIST]` | Run evaluation with selected skills |
| `judge [--dimension DIM] [--rubric NAME]` | Run Agent-as-a-Judge |
| `analyze-failures [--source EVAL_ID]` | Failure pattern induction |
| `knowledge` | Show knowledge base summary |
| `distill` | Manually trigger distillation |
| `add-skill` | Guided creation of new sub-skill |
| `evolve` | Review and update evaluation criteria |
| `history [--last N]` | Show experiment history |
