---
title: Keep Guides Short and Respect Generation Order
impact: MEDIUM-HIGH
impactDescription: reduces context cost and unstable partial fills
tags: generable, Guide, schema, context
---

## Keep Guides Short and Respect Generation Order

**Impact: MEDIUM-HIGH (reduces context cost and unstable partial fills)**

`@Guide` text and embedded schemas consume context. Keep descriptions short. Properties generate in **declaration order**—put fields the model should reason about first (for example a `reasoningSteps` string) before dependent fields. Disable schema-in-prompt when few-shot examples already define the shape; call `prewarm()` when you need lower first-token latency after setup.

**Incorrect (verbose guides; schema always on; random property order):**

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

let response = try await session.respond(
    to: prompt,
    generating: Report.self
    // includeSchemaInPrompt left on while also stuffing huge few-shot text
)
```

**Correct (short guides; reasoning first; trim schema when few-shot teaches shape):**

```swift
import FoundationModels

@Generable
struct Report {
    @Guide(description: "Brief chain of thought before the score")
    var reasoningSteps: String

    @Guide(description: "Integer score from 1 to 5", .range(1...5))
    var score: Int
}

session.prewarm()
let response = try await session.respond(
    to: prompt,
    generating: Report.self,
    includeSchemaInPrompt: false
)
```

**Default for product `@Generable` features:** call `prewarm()` after creating the session (and any few-shot setup), and set `includeSchemaInPrompt: false` once examples or a stable schema already teach the shape. Confirm parameter names against current `LanguageModelSession` docs for your SDK.

Reference: [Generable](https://developer.apple.com/documentation/foundationmodels/generable), [Foundation Models code-along](https://developer.apple.com/events/resources/code-along-205/)
