---
title: Handle LanguageModelError with GenerationError Fallback
impact: CRITICAL
impactDescription: maps typed generation failures to recovery UX instead of a generic Generation failed string
tags: session, LanguageModelError, GenerationError, recovery, iOS27
---

## Handle LanguageModelError with GenerationError Fallback

**Impact: CRITICAL (maps typed generation failures to recovery UX instead of a generic Generation failed string)**

On OS 27+, catch `LanguageModelError` and branch on cases such as context size exceeded, rate limited, refusal, timeout, and guardrail violation. Apps that still deploy to OS 26 must fall back to the deprecated `LanguageModelSession.GenerationError`. Do not surface only `"Generation failed"` when typed recovery is available.

**Incorrect (opaque catch-all):**

```swift
import FoundationModels

func summarize(_ prompt: String, session: LanguageModelSession) async -> String {
    do {
        let response = try await session.respond(to: prompt)
        return response.content
    } catch {
        return "Generation failed"
    }
}
```

**Correct (LanguageModelError on 27+; GenerationError on 26):**

```swift
import FoundationModels

enum SummarizeOutcome {
    case text(String)
    case userMessage(String)
}

func summarize(_ prompt: String, session: LanguageModelSession) async -> SummarizeOutcome {
    do {
        let response = try await session.respond(to: prompt)
        return .text(response.content)
    } catch {
        if #available(iOS 27.0, macOS 27.0, visionOS 27.0, *),
           let error = error as? LanguageModelError {
            switch error {
            case .contextSizeExceeded:
                return .userMessage("This conversation is too long. Start a new session or trim history.")
            case .rateLimited:
                return .userMessage("The model is busy. Wait a moment and try again.")
            case .refusal:
                return .userMessage("The model declined this request. Rephrase and try again.")
            case .timeout:
                return .userMessage("The request timed out. Try a shorter prompt.")
            case .guardrailViolation:
                return .userMessage("This request hit a safety guardrail. Change the content and retry.")
            case .unsupportedCapability, .unsupportedTranscriptContent,
                 .unsupportedGenerationGuide, .unsupportedLanguageOrLocale:
                return .userMessage(error.localizedDescription)
            @unknown default:
                return .userMessage(error.localizedDescription)
            }
        } else if let error = error as? LanguageModelSession.GenerationError {
            return .userMessage(error.localizedDescription)
        } else {
            return .userMessage("Generation failed. Try again.")
        }
    }
}
```

Confirm case names against current `LanguageModelError` docs for your SDK; keep an `@unknown`/`default` arm. Pair context overflows with `prompt-manage-context-window`.

Reference: [LanguageModelError](https://developer.apple.com/documentation/foundationmodels/languagemodelerror), [Generating content and performing tasks with Foundation Models](https://developer.apple.com/documentation/foundationmodels/generating-content-and-performing-tasks-with-foundation-models)
