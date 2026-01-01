# LLM Evaluation Comparison Report

Generated: (run ./scripts/update-comparison.sh to generate)

## Results Summary

| Run | Model | Task | Tests | Types | Lint | CC | Server | Endpoints | Time | Score |
|-----|-------|------|-------|-------|------|----|--------|-----------|------|-------|
| *No runs yet* | - | - | - | - | - | - | - | - | - | - |

## Scoring Formula

| Metric | Weight | Calculation |
|--------|--------|-------------|
| Tests | 35% | `(passed / total) × 35` |
| Types | 10% | 10 if passes, 0 otherwise |
| Lint | 10% | 10 if passes, 0 otherwise |
| Complexity | 15% | 15 if ≤5, 10 if ≤10, 5 if ≤15, 0 otherwise |
| Server | 15% | 15 if starts, 0 otherwise |
| Endpoints | 15% | `(passed / total) × 15` |

## Notes

- **CC** = Cyclomatic Complexity (average)
- Lower complexity scores indicate simpler, more maintainable code
- Time excludes human intervention time
