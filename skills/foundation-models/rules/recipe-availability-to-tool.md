---
title: Follow Availability Generable Stream Tool Recipe
impact: HIGH
impactDescription: ships the documented end-to-end product pattern
tags: recipe, SwiftUI, code-along, prewarm
---

## Follow Availability Generable Stream Tool Recipe

**Impact: HIGH (ships the documented end-to-end product pattern)**

Assemble in-app generative features in a fixed order. Do not start streaming or attaching tools before availability and typing are in place.

**Incorrect (stream first; no availability; free-text only):**

```swift
import FoundationModels

func start(session: LanguageModelSession, userText: String) async throws {
    for try await chunk in session.streamResponse(to: userText) {
        print(chunk)
    }
}
```

**Correct (ordered checklist):**

```text
Foundation Models feature checklist:
- [ ] 1. Availability UI (session-check-availability) — generate controls only when .available
- [ ] 2. LanguageModelSession with instructions (+ tools if needed)
- [ ] 3. @Generable output type (generable-typed-respond)
- [ ] 4. Optional few-shot Prompt; prewarm; includeSchemaInPrompt: false only when few-shot shows the full shape (generable-guide-budget)
- [ ] 5. streamResponse → partial.content PartiallyGenerated UI or non-streaming respond (stream-partially-generated)
- [ ] 6. Tool for live facts with app authority (tool-sendable-protocol, tool-authority-side-effects)
- [ ] 7. Single-flight cancel-and-replace (session-single-flight)
- [ ] 8. Typed error recovery + context budget (session-handle-errors, prompt-manage-context-window)
```

**Completion criterion:** every checkbox holds for the feature; live venues/facts come from a `Tool`, not invented free text.

Reference: [Foundation Models code-along](https://developer.apple.com/events/resources/code-along-205/), [WWDC25 session 286](https://developer.apple.com/videos/play/wwdc2025/286/)
