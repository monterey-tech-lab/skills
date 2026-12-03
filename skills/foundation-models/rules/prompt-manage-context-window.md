---
title: Manage Context with tokenCount and Transcript Condensing
impact: CRITICAL
impactDescription: prevents contextSizeExceeded failures and silent transcript bloat
tags: prompt, contextSize, tokenCount, transcript, iOS26
---

## Manage Context with tokenCount and Transcript Condensing

**Impact: CRITICAL (prevents contextSizeExceeded failures and silent transcript bloat)**

Read `model.contextSize` at runtime—do not hard-code 4096 forever. On OS 26.4+, measure payloads with `SystemLanguageModel.tokenCount(for:)` for instructions, prompts, tools, schemas, and transcript entries. When the session throws a context-size error, condense the transcript (keep instructions + key turns) or start a new session. On OS 27+, set `transcriptErrorHandlingPolicy` deliberately (`.revertTranscript` vs `.preserveTranscript`).

**Incorrect (ignore budget; never condense):**

```swift
import FoundationModels

let session = LanguageModelSession(instructions: "You are a trip planner.")
// Append every user turn forever; never check contextSize or tokenCount.
let response = try await session.respond(to: hugeAccumulatedPrompt)
```

**Correct (measure, then condense on overflow):**

```swift
import FoundationModels

func newContextualSession(with originalSession: LanguageModelSession) -> LanguageModelSession {
    let allEntries = originalSession.transcript
    let condensedEntries = [allEntries.first, allEntries.last].compactMap { $0 }
    let condensedTranscript = Transcript(entries: condensedEntries)
    let newSession = LanguageModelSession(transcript: condensedTranscript)
    newSession.prewarm()
    return newSession
}

func respondWithinBudget(
    model: SystemLanguageModel,
    session: inout LanguageModelSession,
    prompt: String
) async throws -> String {
    let contextLimit = model.contextSize
    if #available(iOS 26.4, macOS 26.4, visionOS 26.4, *) {
        let promptTokens = try await model.tokenCount(for: prompt)
        if promptTokens >= contextLimit {
            throw ContextBudgetError.promptTooLarge(promptTokens, limit: contextLimit)
        }
    }
    if #available(iOS 27.0, macOS 27.0, visionOS 27.0, *) {
        session.transcriptErrorHandlingPolicy = .revertTranscript
    }
    do {
        return try await session.respond(to: prompt).content
    } catch {
        if #available(iOS 27.0, macOS 27.0, visionOS 27.0, *),
           case LanguageModelError.contextSizeExceeded = error {
            session = newContextualSession(with: session)
            return try await session.respond(to: prompt).content
        }
        throw error
    }
}

enum ContextBudgetError: Error {
    case promptTooLarge(Int, limit: Int)
}
```

Split oversized jobs across multiple sessions (chunk → summarize → combine) when a single prompt cannot fit.

Reference: [Managing the context window](https://developer.apple.com/documentation/foundationmodels/managing-the-context-window), [TN3193](https://developer.apple.com/documentation/Technotes/tn3193-managing-the-on-device-foundation-model-s-context-window), [tokenCount(for:)](https://developer.apple.com/documentation/foundationmodels/systemlanguagemodel/tokencount(for:))
