# LLM Evaluation Framework

A lightweight framework for systematically testing AI coding agents on implementation plans.

## Quick Start

```bash
# 1. Create a new run
./scripts/new-run.sh <model-name> <task-name>
# Example: ./scripts/new-run.sh claude-3.5-sonnet fastapi-search-service

# 2. Give the task plan to your model in Windsurf
# The plan is in: tasks/<task-name>/task.md

# 3. After completion, run validation
./scripts/validate.sh runs/<run-folder>

# 4. View results
cat runs/<run-folder>/results.json
cat reports/comparison.md
```

## Directory Structure

```
llm-eval/
├── tasks/                    # Task definitions (plans to test)
├── runs/                     # Completed evaluation runs
├── reports/                  # Aggregated comparison reports
└── scripts/                  # Automation scripts
```

## Automated Metrics

| Metric | Tool | Weight |
|--------|------|--------|
| Tests pass | pytest | 35% |
| Type check | mypy | 10% |
| Lint clean | ruff | 10% |
| Cyclomatic complexity | radon | 15% |
| Server starts | uvicorn | 15% |
| Endpoints respond | httpx | 15% |

## Adding New Tasks

1. Copy `tasks/_template/` to `tasks/<your-task>/`
2. Edit `task.md` with your implementation plan
3. Customize `validation.sh` for your task's specific checks
4. Update `config.yaml` with expected files and endpoints

## Workflow

See `.agent/workflows/run-eval.md` for the step-by-step evaluation workflow.
