---
title: Keep On-Device Prompts Short and Single-Task
impact: HIGH
impactDescription: fits smaller context windows and improves reliability on AFM Core
tags: prompt, context, few-shot, on-device
---

## Keep On-Device Prompts Short and Single-Task

**Impact: HIGH (fits smaller context windows and improves reliability on AFM Core)**

On-device models are device-scale: short imperative prompts, one task per call, role in instructions, few-shot examples when helpful (roughly 2–15 simple pairs). Prefer programmatic branching over long conditional prompts. Read `contextSize` / model variant at runtime—do not hard-code a forever-4096 assumption (AFM Core Advanced and PCC expose larger windows on supported OS versions).

**Incorrect (frontier-LLM style mega-prompt):**

```swift
import FoundationModels

let session = LanguageModelSession(instructions: "")
let prompt = """
    You are an expert. First solve this calculus problem, then generate Swift
    source for a compiler pass, then write a 20-page travel essay, and if the
    user is VIP do X else Y else Z with nested policies...
    \(hugeDocument)
    """
let response = try await session.respond(to: prompt)
```

**Correct (one task; role in instructions; check context):**

```swift
import FoundationModels

let model = SystemLanguageModel.default
let trimmedNotes = "Kyoto, 3 days, mid budget"
// Use model.contextSize / variant; for tokenCount and condensation see prompt-manage-context-window.
let session = LanguageModelSession(
    instructions: "Extract destination, dates, and budget as short phrases only."
)
let prompt = """
    Trip notes:
    \(trimmedNotes)
    """
let response = try await session.respond(to: prompt)
```

For structured multi-field output, use `@Generable` (`generable-typed-respond`) instead of asking for JSON in a long prompt.

Reference: [Prompting an on-device foundation model](https://developer.apple.com/documentation/foundationmodels/prompting-an-on-device-foundation-model), [Detecting available Apple Foundation Models](https://developer.apple.com/documentation/foundationmodels/detecting-available-apple-foundation-models)
