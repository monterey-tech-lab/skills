---
title: Match Tasks to On-Device Strengths
impact: HIGH
impactDescription: avoids asking AFM Core for frontier-LLM workloads it fails
tags: recipe, summarize, extract, classify, capabilities
---

## Match Tasks to On-Device Strengths

**Impact: HIGH (avoids asking AFM Core for frontier-LLM workloads it fails)**

On-device Foundation Models excel at summarize, extract, classify/tag, refine text, and light creative dialog. Prefer `@Generable` and tools for structured work. Do not rely on free-form prompts for basic math, large code generation, or heavy multi-hop reasoning—use deterministic code, tools, or PCC only when entitled and appropriate.

**Incorrect (code generation and math as free-form FM prompts):**

```swift
import FoundationModels

let session = LanguageModelSession(instructions: "You are a compiler and calculator.")
let code = try await session.respond(to: "Write a full Swift parser and compute 284457^3.")
// Trust response.content as production source and numeric truth.
```

**Correct (extract/classify with Generable; compute in Swift):**

```swift
import FoundationModels

@Generable
enum TripTag {
    case foodie, outdoors, museums, nightlife
}

@Generable
struct TripLabels {
    @Guide(description: "Tags that fit the notes")
    var tags: [TripTag]

    @Guide(description: "One-sentence summary")
    var summary: String
}

func labelTrip(notes: String, session: LanguageModelSession) async throws -> TripLabels {
    try await session.respond(
        to: notes,
        generating: TripLabels.self
    ).content
}

func cube(_ value: Int) -> Int {
    value * value * value // deterministic; not the model
}
```

Reference: [Generating content and performing tasks with Foundation Models](https://developer.apple.com/documentation/foundationmodels/generating-content-and-performing-tasks-with-foundation-models)
