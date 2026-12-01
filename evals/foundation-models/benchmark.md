# foundation-models benchmark

Run: 2026-11-29 · model: inherit (skill-eval-runner / skill-grader) · skill version: 0.1.0 · baseline: none

| Eval | With skill | Baseline | Delta |
|---|---|---|---|
| 1 availability-session-generable | 4/4 (1.00) | 3/4 (0.75) | +0.25 |
| 2 tool-calling-and-streaming | 4/4 (1.00) | 3/4 (0.75) | +0.25 |
| 3 wrong-premise-classic-foundation | 4/4 (1.00) | 3/4 (0.75) | +0.25 |
| 4 edge-unavailable-and-single-flight | 3/3 (1.00) | 3/3 (1.00) | +0.00 |
| 5 dynamic-profiles-app-skills-eval | 4/4 (1.00) | 3/4 (0.75) | +0.25 |
| **Overall** | **19/19 (1.00)** | **15/19 (0.79)** | **+0.21** |

## Thresholds (quality-bar §3)

| Measure | Threshold | Result |
|---|---|---|
| With-skill pass rate | ≥ 0.80 | **PASS** (1.00) |
| Lift over baseline | ≥ +0.20 | **PASS** (+0.21) |
| Regressions | 0 | **PASS** |
| Trigger recall | ≥ 0.80 | **PASS** (1.00) |
| Trigger false-positive rate | ≤ 0.20 | **PASS** (0.00) |

**Verdict: PASS**

## Analysis

- **Lift drivers:** Eval 1 (`prewarm` / `includeSchemaInPrompt: false` / reasoning-first Generable order); eval 2 (`session.isResponding` + cancel); eval 3 (refuse shipping OpenAI `URLSession` as a recommended FM path); eval 5 (shared `@Observable` phase for Dynamic Profiles).
- **Non-discriminating:** Eval 4 (availability + single-flight) passed for both variants. Keep for coverage; tighten later if lift needs headroom (e.g. require `isResponding` specifically).
- **Regressions:** none.
- **Triggers:** 10/10 should-trigger → `foundation-models`; 10/10 near-misses → `swift` / `ai-security` / `craft-and-taste` / none.
- **Review:** skill-reviewer **SHIP** 19/20 (prior rounds fixed Dynamic Profiles lifecycle, eval discrimination, PCC wording).

Raw runs: `evals/foundation-models/runs/2026-11-29-eval/` (git-ignored).
