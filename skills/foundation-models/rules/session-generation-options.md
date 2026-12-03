---
title: Set GenerationOptions Sampling Temperature and Token Limits
impact: MEDIUM-HIGH
impactDescription: keeps classification deterministic and caps runaway verbosity
tags: session, GenerationOptions, samplingMode, temperature, iOS26
---

## Set GenerationOptions Sampling Temperature and Token Limits

**Impact: MEDIUM-HIGH (keeps classification deterministic and caps runaway verbosity)**

Pass `GenerationOptions` when you need determinism or length caps. On OS 26 use `sampling:`; on OS 27 prefer `samplingMode:` (the rename of `sampling`). Use `.greedy` for classification / tool reliability. Set `temperature` only when you need more variety. Reserve `maximumResponseTokens` to stop runaway verbosity—not as a substitute for concise prompts.

**Incorrect (creative sampling for a closed enum classification):**

```swift
import FoundationModels

@Generable
enum TripTag {
    case foodie, outdoors, museums
}

let notes = "Street food and night markets"
let session = LanguageModelSession(instructions: "Classify the trip.")
let options = GenerationOptions(temperature: 1.2)
let response = try await session.respond(
    to: notes,
    generating: TripTag.self,
    options: options
)
```

**Correct (greedy sampling; version-aware label; token cap):**

```swift
import FoundationModels

@Generable
enum TripTag {
    case foodie, outdoors, museums
}

func classifyTrip(notes: String) async throws -> TripTag {
    let session = LanguageModelSession(
        instructions: "Pick the single best trip tag."
    )
    let options: GenerationOptions
    if #available(iOS 27.0, macOS 27.0, visionOS 27.0, *) {
        options = GenerationOptions(
            samplingMode: .greedy,
            temperature: 0,
            maximumResponseTokens: 64
        )
    } else {
        options = GenerationOptions(
            sampling: .greedy,
            temperature: 0,
            maximumResponseTokens: 64
        )
    }
    return try await session.respond(
        to: notes,
        generating: TripTag.self,
        options: options
    ).content
}
```

Confirm initializer labels against your SDK; prefer looking up `GenerationOptions` over inventing parameter names.

Reference: [Generating content and performing tasks with Foundation Models](https://developer.apple.com/documentation/foundationmodels/generating-content-and-performing-tasks-with-foundation-models), [WWDC26 What’s new in the Foundation Models framework](https://developer.apple.com/videos/play/wwdc2026/241/)
