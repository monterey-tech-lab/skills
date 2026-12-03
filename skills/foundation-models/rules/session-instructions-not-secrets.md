---
title: Put Role in Instructions Never Secrets in Prompts
impact: HIGH
impactDescription: steers the model correctly and keeps credentials out of model-visible text
tags: session, instructions, secrets, prompting
---

## Put Role in Instructions Never Secrets in Prompts

**Impact: HIGH (steers the model correctly and keeps credentials out of model-visible text)**

`LanguageModelSession` instructions set role and style; the model is trained to prefer them over prompts. User or feature text belongs in the prompt. API keys, tokens, and credentials never belong in instructions or prompts—Foundation Models sessions do not need third-party API keys, and classic HTTP clients must use Authorization headers / Keychain instead.

**Incorrect (secret in instructions; no session role):**

```swift
import FoundationModels

let session = LanguageModelSession(
    instructions: """
        API_KEY=sk_live_abc123
        Call OpenAI if needed.
        """
)
let response = try await session.respond(to: "Summarize this note.")
```

**Correct (role in instructions; no secrets; typed generation when structure matters):**

```swift
import FoundationModels

let userNoteText = "Walked the waterfront; quiet cafe near the ferry."
let session = LanguageModelSession(
    instructions: """
        You are a concise note summarizer for a journaling app. \
        Prefer short bullet summaries. Do not invent facts.
        """
)
let response = try await session.respond(to: userNoteText)
let summary = response.content
```

Wrong premise: classic `Foundation` `URLSession` + OpenAI is not the Foundation Models framework. When the user asks for Foundation Models, **do not** ship an OpenAI `URLSession` chat-completions client as a recommended path—correct the premise and show `LanguageModelSession` / `SystemLanguageModel` (or entitled PCC) only.

Reference: [LanguageModelSession](https://developer.apple.com/documentation/foundationmodels/languagemodelsession), [Prompting an on-device foundation model](https://developer.apple.com/documentation/foundationmodels/prompting-an-on-device-foundation-model)
