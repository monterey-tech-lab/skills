---
title: Keep Guides Short and Respect Generation Order
impact: MEDIUM-HIGH
impactDescription: reduces context cost and unstable partial fills
tags: generable, Guide, schema, context, iOS26
---

## Keep Guides Short and Respect Generation Order

**Impact: MEDIUM-HIGH (reduces context cost and unstable partial fills)**

`@Guide` text and embedded schemas consume context. Keep descriptions short. Properties generate in **declaration order**—put fields the model should reason about first (for example a `reasoningSteps` string) before dependent fields. Set `includeSchemaInPrompt: false` **only when few-shot examples already show the full output shape**; a “stable schema” alone does not teach the model if it never sees the schema. Call `prewarm()` when you need lower first-token latency after setup.

**Incorrect (verbose guides; schema always off without examples; random property order):**

```swift
import FoundationModels

@Generable
struct Report {
    var score: Int
    @Guide(description: """
        Please thoughtfully elaborate in several paragraphs why this score
        might be appropriate considering historical analogs and edge cases...
        """)
    var reasoningSteps: String
}

let session = LanguageModelSession(instructions: "Score trip notes.")
let prompt = "Rate these notes."
let response = try await session.respond(
    to: prompt,
    generating: Report.self,
    includeSchemaInPrompt: false // wrong: no few-shot shape for the model to copy
)
```

**Correct (short guides; reasoning first; omit schema only with few-shot shape):**

```swift
import FoundationModels

@Generable
struct Report {
    @Guide(description: "Brief chain of thought before the score")
    var reasoningSteps: String

    @Guide(description: "Integer score from 1 to 5", .range(1...5))
    var score: Int
}

let session = LanguageModelSession(
    instructions: "Score trip notes. Follow the example shape exactly."
)
let prompt = """
    Example:
    reasoningSteps: Short walkability notes.
    score: 4

    Notes:
    Compact downtown hotel near trains.
    """

session.prewarm()
let response = try await session.respond(
    to: prompt,
    generating: Report.self,
    includeSchemaInPrompt: false
)
let report = response.content
```

**Default:** leave `includeSchemaInPrompt` at its default (`true`) until you add few-shot text that already demonstrates every field. Confirm parameter names against current `LanguageModelSession` docs for your SDK.

Reference: [Generable](https://developer.apple.com/documentation/foundationmodels/generable), [Foundation Models code-along](https://developer.apple.com/events/resources/code-along-205/)
