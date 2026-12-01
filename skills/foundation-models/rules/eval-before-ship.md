---
title: Evaluate Prompts and Profiles Before Shipping
impact: HIGH
impactDescription: catches tool-calling and Dynamic Profile regressions before release
tags: eval, Evaluations, ToolCallEvaluator, OS27
---

## Evaluate Prompts and Profiles Before Shipping

**Impact: HIGH (catches tool-calling and Dynamic Profile regressions before release)**

On OS 27+ / Xcode 27+, use the Foundation Models **Evaluations** workflow (including tool-call evaluators such as `ToolCallEvaluator` where applicable) to measure prompts, Dynamic Profiles, and tool behavior before shipping. Re-run when instructions, tools, or profiles change. Look up current Evaluations module APIs in docs—do not invent judge type names from memory.

**Incorrect (ship prompt tweaks with no measurement):**

```text
Changed booking-phase instructions and added BookHotelTool.
Merged after one manual Happy Path on a developer iPhone.
No Evaluations suite; no regression check that research phase never books.
```

**Correct (pre-release evaluation gate):**

```text
Before release / after profile or tool changes:
1. Add scenarios per phase (research / plan / book) with fixed traveler inputs.
2. Assert structural invariants in code-based evaluators
   (e.g. booking tools not called in research; required tools called when dates present).
3. Use documented Evaluations APIs (see ToolCallEvaluator / evaluating-prompts articles)
   under Xcode 27+; record pass/fail in CI or a release checklist.
4. Only then ship Dynamic Profile / prompt changes.
```

Escape hatch: OS 26-only apps without Evaluations still need manual matrices for availability + tool side effects; upgrade evaluation automation when adopting OS 27.

Reference: [Evaluating prompts to measure performance and improve model responses](https://developer.apple.com/documentation/foundationmodels/evaluating-prompts-to-measure-performance-and-improve-model-responses), [ToolCallEvaluator](https://developer.apple.com/documentation/evaluations/toolcallevaluator), [WWDC26 Create robust evaluations](https://developer.apple.com/videos/play/wwdc2026/299/)
