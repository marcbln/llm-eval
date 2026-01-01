# Task Template

Copy this folder to create a new evaluation task.

## Files to Create

1. `task.md` - The implementation plan (prompt for the model)
2. `config.yaml` - Task configuration
3. `validation.sh` - Validation script (customize as needed)

---

## config.yaml Template

```yaml
name: "Task Name"
type: backend  # backend | frontend | fullstack
description: "Brief description of what this task tests"

# Expected files after implementation
expected_files:
  - src/main.py
  - tests/test_main.py
  - pyproject.toml

# Validation commands
validation:
  install: "uv sync"
  test: "uv run pytest"
  typecheck: "uv run mypy src"
  lint: "uv run ruff check src"
  complexity: "uv run radon cc src -a -nc"

# Server configuration (for backend tasks)
server:
  start: "uv run uvicorn src.main:app --port 8765"
  warmup_seconds: 3
  health_endpoint: "/health"

# Smoke tests (endpoints to verify)
smoke_tests:
  - path: "/health"
    method: GET
    expect_status: 200
  - path: "/api/example"
    method: POST
    body: '{"test": true}'
    expect_status: 200
```

---

## task.md Template

```markdown
---
name: "Task Name"
type: backend
estimated_time: 60min
---

# Task: [Name]

## Context
[Background information the model needs]

## Requirements
[What the model should implement]

## Deliverables
- [ ] File 1
- [ ] File 2
- [ ] Tests passing

## Implementation Plan
[Detailed steps/phases]
```
