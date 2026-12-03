---
title: Evaluate Prompts and Profiles Before Shipping
impact: HIGH
impactDescription: catches tool-calling and Dynamic Profile regressions before release
tags: eval, Evaluations, ToolCallEvaluator, OS27, iOS27
---

## Evaluate Prompts and Profiles Before Shipping

**Impact: HIGH (catches tool-calling and Dynamic Profile regressions before release)**

On OS 27+ / Xcode 27+, use the Foundation Models **Evaluations** workflow (including tool-call evaluators such as `ToolCallEvaluator` where applicable) to measure prompts, Dynamic Profiles, and tool behavior before shipping. Put Evaluations suites in a **test target**, not the app target. Re-run when instructions, tools, or profiles change. Look up current Evaluations module APIs in docs—do not invent judge type names from memory.

**Incorrect (ship prompt tweaks with no measurement):**

```text
Changed booking-phase instructions and added BookHotelTool.
Merged after one manual Happy Path on a developer iPhone.
No Evaluations suite; no regression check that research phase never books.
```

**Correct (test-target Swift sketch + release gate):**

```swift
import FoundationModels
import Testing

// Place this in an Evaluations / unit-test target (Xcode 27+), not the app target.
@available(iOS 27.0, macOS 27.0, *)
struct BookingPhaseEvaluations {
    @Test
    func researchPhaseDoesNotBook() async throws {
        // Prefer documented Evaluations / ToolCallEvaluator APIs when available.
        let session = LanguageModelSession(
            instructions: "Research only. Do not book."
        )
        let response = try await session.respond(to: "Weekend ideas in Lisbon")
        #expect(!response.content.lowercased().contains("booked"))
    }
}
```

```text
Before release / after profile or tool changes:
1. Add scenarios per phase (research / plan / book) with fixed traveler inputs in a test target.
2. Assert structural invariants (e.g. booking tools not called in research).
3. Use documented Evaluations APIs under Xcode 27+; record pass/fail in CI.
4. Only then ship Dynamic Profile / prompt changes.
```

Escape hatch: OS 26-only apps without Evaluations still need manual matrices for availability + tool side effects; upgrade evaluation automation when adopting OS 27.

Reference: [Evaluating prompts to measure performance and improve model responses](https://developer.apple.com/documentation/foundationmodels/evaluating-prompts-to-measure-performance-and-improve-model-responses), [ToolCallEvaluator](https://developer.apple.com/documentation/evaluations/toolcallevaluator), [WWDC26 Create robust evaluations](https://developer.apple.com/videos/play/wwdc2026/299/)
