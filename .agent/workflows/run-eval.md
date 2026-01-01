---
description: Run an LLM evaluation on a task
---

# LLM Evaluation Workflow

## Prerequisites
- Task defined in `tasks/<task-name>/`
- Model selected in Windsurf IDE

## Steps

### 1. Create Run Folder
```bash
./scripts/new-run.sh <model-name> <task-name>
```
This creates `runs/{YYMMDD_HHmm}_{model}_{task}/` with:
- `meta.yaml` (pre-filled metadata)
- `workspace/` (empty folder for generated code)

### 2. Start Timer
Note the start time in `meta.yaml` (auto-filled by script).

### 3. Execute Task
// turbo-all
1. Open the task plan: `tasks/<task-name>/task.md`
2. Copy the plan content
3. Give it to your selected model in Windsurf
4. Let the model implement in `runs/<run>/workspace/`
5. Log any manual interventions in `meta.yaml`

### 4. Run Validation
```bash
./scripts/validate.sh runs/<run-folder>
```
This runs all automated checks and generates `results.json`.

### 5. Update Comparison
```bash
./scripts/update-comparison.sh
```
Regenerates `reports/comparison.md` from all runs.

## Intervention Logging

If you need to manually correct the model's output:
1. Increment `interventions` in `meta.yaml`
2. Add a note describing what you fixed

## Tips
- Run the same task with different models sequentially
- Keep workspace folders for later analysis
- Compare `results.json` files directly for quick diffs
