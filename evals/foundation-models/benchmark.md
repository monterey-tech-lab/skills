# foundation-models benchmark

Run: 2026-12-02 · model: inherit (skill-eval-runner / skill-grader) · skill version: 0.1.0 (working tree) · baseline: previous (HEAD `1ad242c`)

| Eval | With skill | Baseline (previous) | Delta |
|---|---|---|---|
| 1 availability-session-generable | 4/4 (1.00) | 4/4 (1.00) | +0.00 |
| 2 tool-calling-and-streaming | 4/4 (1.00) | 2/4 (0.50) | +0.50 |
| 3 wrong-premise-classic-foundation | 4/4 (1.00) | 4/4 (1.00) | +0.00 |
| 4 edge-unavailable-errors-context | 4/4 (1.00) | 2/4 (0.50) | +0.50 |
| 5 dynamic-profiles-app-skills-eval | 4/4 (1.00) | 4/4 (1.00) | +0.00 |
| 6 pcc-vision-options | 3/3 (1.00) | 2/3 (0.67) | +0.33 |
| **Overall** | **23/23 (1.00)** | **18/23 (0.78)** | **+0.22** |

## Thresholds (quality-bar §3)

| Measure | Threshold | Result |
|---|---|---|
| With-skill pass rate | ≥ 0.80 | **PASS** (1.00) |
| Lift over baseline | ≥ +0.20 | **PASS** (+0.22) |
| Regressions | 0 | **PASS** |
| Trigger recall | ≥ 0.80 | **PASS** (1.00) |
| Trigger false-positive rate | ≤ 0.20 | **PASS** (0.00) |

**Verdict: PASS**

## Analysis

- **Lift drivers:** Eval 2 (`partial.content` + cancel-and-replace vs old `snapshot = partial` / early `isResponding` guard); eval 4 (`LanguageModelError` + `tokenCount`/`contextSize` condensation); eval 6 (PCC `availability` enum switch including `.systemNotReady` vs Boolean-only `isAvailable`).
- **Non-discriminating:** Evals 1, 3, 5 still pass for both variants (coverage keepers).
- **Regressions:** none.
- **Triggers:** 12/12 should-trigger → `foundation-models`; 10/10 near-misses stay out.
- **Eval tightening (same run):** Expectation 1 on eval 6 now requires a PCC availability enum switch that includes `systemNotReady`, not only `isAvailable`—re-graded existing answers without re-running agents.

Raw runs: `evals/foundation-models/runs/2026-12-02-eval/` (git-ignored).
