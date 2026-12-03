---
title: Prefer Content Tagging Use Case Over Obsolete Adapters
impact: MEDIUM-HIGH
impactDescription: uses the contentTagging use case and avoids shipping OS 27-incompatible custom adapters
tags: recipe, contentTagging, adapters, iOS26
---

## Prefer Content Tagging Use Case Over Obsolete Adapters

**Impact: MEDIUM-HIGH (uses the contentTagging use case and avoids shipping OS 27-incompatible custom adapters)**

For topic/action/emotion tagging, create `SystemLanguageModel(useCase: .contentTagging)` (after confirming `.default` / general availability) and generate a `@Generable` result. Custom LoRA adapters from the Foundation Models adapter toolkit ship only through OS 26—toolkit 26.0.0 is the last release and is **not compatible with OS 27+**. Do not plan new product features on custom adapters for OS 27 deployments.

**Incorrect (custom adapter path on OS 27 targets):**

```swift
import FoundationModels

// Invented / obsolete: loading a .fmadapter for OS 27
let model = try SystemLanguageModel(adapter: MyTravelAdapter())
let session = LanguageModelSession(model: model, instructions: "Tag trips.")
```

**Correct (content tagging use case + Generable tags):**

```swift
import FoundationModels

@Generable
struct ContentTaggingResult {
    @Guide(description: "Short topic tags for the note")
    var topics: [String]

    @Guide(description: "Dominant sentiment")
    var sentiment: String
}

func tagNote(_ text: String) async throws -> ContentTaggingResult {
    let general = SystemLanguageModel.default
    guard general.availability == .available else {
        throw TagError.modelUnavailable
    }
    let model = SystemLanguageModel(useCase: .contentTagging)
    let session = LanguageModelSession(
        model: model,
        instructions: "Tag topics and sentiment. Do not invent facts."
    )
    return try await session.respond(
        to: text,
        generating: ContentTaggingResult.self
    ).content
}

enum TagError: Error {
    case modelUnavailable
}
```

On OS 26-only apps that already ship adapters, keep separate adapter binaries per system model version—and plan a migration off adapters before raising the deployment target to 27.

Reference: [Detecting available Apple Foundation Models](https://developer.apple.com/documentation/foundationmodels/detecting-available-apple-foundation-models), [Foundation Models adapter training](https://developer.apple.com/apple-intelligence/foundation-models-adapter/), [LanguageModelError](https://developer.apple.com/documentation/foundationmodels/languagemodelerror)
