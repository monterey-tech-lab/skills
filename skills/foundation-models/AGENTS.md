# Foundation Models

**Version 0.1.0**  
Monterey Tech Lab  
November 2026

> **Note:**  
> This document is mainly for agents and LLMs to follow when maintaining,  
> generating, or refactoring Swift iOS and macOS apps using Apple's FoundationModels framework (on-device and Private Cloud Compute), App Intents app skills, and OS 27 evaluation/tooling. Humans  
> may also find it useful, but guidance here is optimized for automation  
> and consistency by AI-assisted workflows.

---

## Abstract

Production rules for Apple Foundation Models: availability and LanguageModelSession setup, typed LanguageModelError recovery, context window management, on-device prompting, @Generable guided generation, Tool calling, PartiallyGenerated streaming, vision Attachment, GenerationOptions, content tagging, Dynamic Profiles, LanguageModel providers, App Intents Skills.skillsbundle, Evaluations, and the fm CLI. Prioritized incorrect/correct Swift patterns with primary Apple documentation citations. Complements the swift skill; excludes classic Foundation and third-party LLM SDKs.

---

## Table of Contents

1. [Availability and Session Setup](#1-availability-and-session-setup) — **CRITICAL**
   - 1.1 [Gate Generation on SystemLanguageModel Availability](#11-gate-generation-on-systemlanguagemodel-availability)
   - 1.2 [Handle LanguageModelError with GenerationError Fallback](#12-handle-languagemodelerror-with-generationerror-fallback)
   - 1.3 [One Generation at a Time with isResponding](#13-one-generation-at-a-time-with-isresponding)
   - 1.4 [Put Role in Instructions Never Secrets in Prompts](#14-put-role-in-instructions-never-secrets-in-prompts)
   - 1.5 [Require Private Cloud Compute Entitlement Before PCC](#15-require-private-cloud-compute-entitlement-before-pcc)
   - 1.6 [Set GenerationOptions Sampling Temperature and Token Limits](#16-set-generationoptions-sampling-temperature-and-token-limits)
2. [Prompting On-Device Models](#2-prompting-on-device-models) — **HIGH**
   - 2.1 [Keep On-Device Prompts Short and Single-Task](#21-keep-on-device-prompts-short-and-single-task)
   - 2.2 [Manage Context with tokenCount and Transcript Condensing](#22-manage-context-with-tokencount-and-transcript-condensing)
3. [Guided Generation](#3-guided-generation) — **CRITICAL**
   - 3.1 [Keep Guides Short and Respect Generation Order](#31-keep-guides-short-and-respect-generation-order)
   - 3.2 [Prefer Generable Respond Over Parsing Free-Text JSON](#32-prefer-generable-respond-over-parsing-free-text-json)
4. [Tool Calling](#4-tool-calling) — **CRITICAL**
   - 4.1 [Implement Tool as Sendable with Generable Arguments](#41-implement-tool-as-sendable-with-generable-arguments)
   - 4.2 [Keep Side Effects Behind App Authority Not Model Whim](#42-keep-side-effects-behind-app-authority-not-model-whim)
5. [Streaming and UI](#5-streaming-and-ui) — **CRITICAL**
   - 5.1 [Attach Images Only When Vision Capability Is Available](#51-attach-images-only-when-vision-capability-is-available)
   - 5.2 [Stream PartiallyGenerated Snapshots Not Token Deltas](#52-stream-partiallygenerated-snapshots-not-token-deltas)
6. [Real Product Recipes](#6-real-product-recipes) — **HIGH**
   - 6.1 [Follow Availability Generable Stream Tool Recipe](#61-follow-availability-generable-stream-tool-recipe)
   - 6.2 [Match Tasks to On-Device Strengths](#62-match-tasks-to-on-device-strengths)
   - 6.3 [Prefer Content Tagging Use Case Over Obsolete Adapters](#63-prefer-content-tagging-use-case-over-obsolete-adapters)
7. [Dynamic Profiles and Skills API](#7-dynamic-profiles-and-skills-api) — **HIGH**
   - 7.1 [Disambiguate Three Different Skills Concepts](#71-disambiguate-three-different-skills-concepts)
   - 7.2 [Swap Behavior Mid-Session with Dynamic Profiles](#72-swap-behavior-mid-session-with-dynamic-profiles)
   - 7.3 [Use LanguageModel Protocol for Custom Model Providers](#73-use-languagemodel-protocol-for-custom-model-providers)
8. [App Intents System Skills](#8-app-intents-system-skills) — **HIGH**
   - 8.1 [Expose Siri Workflows with App Intents Skills Bundles](#81-expose-siri-workflows-with-app-intents-skills-bundles)
9. [Evaluation and Tooling](#9-evaluation-and-tooling) — **HIGH**
   - 9.1 [Evaluate Prompts and Profiles Before Shipping](#91-evaluate-prompts-and-profiles-before-shipping)
   - 9.2 [Prototype Prompts with the fm CLI on macOS 27](#92-prototype-prompts-with-the-fm-cli-on-macos-27)

---

## 1. Availability and Session Setup

**Impact: CRITICAL**

Gate on model availability, keep one in-flight generation, separate instructions from prompts, handle typed generation errors, and treat Private Cloud Compute entitlements as hard requirements.

### 1.1 Gate Generation on SystemLanguageModel Availability

**Impact: CRITICAL (prevents crashes and hung UI when the model is missing or downloading)**

Never call `LanguageModelSession.respond` or `streamResponse` until `SystemLanguageModel.default.availability` is `.available`. Map each unavailable reason to user-visible UI. Calling generate on ineligible devices or while the model is downloading causes failures and endless spinners.

**Incorrect (always create a session and respond):**

```swift
import FoundationModels
import SwiftUI

struct TripView: View {
    @State private var text = ""

    var body: some View {
        Button("Generate") {
            Task {
                let session = LanguageModelSession(instructions: "Plan trips.")
                let response = try await session.respond(to: text)
                print(response.content)
            }
        }
    }
}
```

**Correct (switch on availability; hide generate when unavailable):**

```swift
import FoundationModels
import SwiftUI

struct TripView: View {
    private var model: SystemLanguageModel { .default }
    @State private var prompt = ""
    @State private var result = ""

    var body: some View {
        switch model.availability {
        case .available:
            VStack {
                TextField("Trip idea", text: $prompt)
                Button("Generate") { Task { await generate() } }
                Text(result)
            }
        case .unavailable(.deviceNotEligible):
            ContentUnavailableView(
                "Device Not Supported",
                systemImage: "iphone.slash",
                description: Text(
                    "This device cannot run Apple Intelligence. Freeing storage or checking region/settings may help when the hardware is otherwise eligible."
                )
            )
        case .unavailable(.appleIntelligenceNotEnabled):
            ContentUnavailableView(
                "Apple Intelligence Off",
                systemImage: "apple.intelligence",
                description: Text(
                    "Turn on Apple Intelligence in Settings. On OS 26, also confirm Settings → Apple Intelligence & Siri → Language is a supported language."
                )
            )
        case .unavailable(.modelNotReady):
            ContentUnavailableView(
                "Model Preparing",
                systemImage: "arrow.down.circle",
                description: Text(
                    "The on-device model is still downloading or preparing. Wait and try again—do not call respond until availability is .available."
                )
            )
        case .unavailable:
            ContentUnavailableView("Model Unavailable", systemImage: "exclamationmark.triangle")
        }
    }

    private func generate() async {
        let session = LanguageModelSession(instructions: "You are a concise travel planner.")
        do {
            let response = try await session.respond(to: prompt)
            result = response.content
        } catch {
            result = "Generation failed. Try again."
        }
    }
}
```

Notes:
- `.modelNotReady` is usually temporary (download / OS prep)—show retry UI; do not invent undocumented disk-space or power APIs for this case.
- For Simulator or CI without a model, keep the unavailable branches as the product path and cover generation logic with Evaluations / stubs rather than forcing `respond`.
- Escape hatch: for features that work without the model, show non-AI UI in every unavailable branch instead of `ContentUnavailableView`.

Reference: [Generating content and performing tasks with Foundation Models](https://developer.apple.com/documentation/foundationmodels/generating-content-and-performing-tasks-with-foundation-models), [Detecting available Apple Foundation Models](https://developer.apple.com/documentation/foundationmodels/detecting-available-apple-foundation-models)

### 1.2 Handle LanguageModelError with GenerationError Fallback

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

### 1.3 One Generation at a Time with isResponding

**Impact: CRITICAL (avoids concurrent-request errors and overlapping spinners)**

A `LanguageModelSession` accepts one request at a time. Concurrent `respond` / `streamResponse` calls error. Prefer **cancel-and-replace**: cancel the previous in-flight `Task` before starting a new one, then rely on `session.isResponding` (and a disabled Generate control) so the session never runs two requests. Prefer a single `.task` or button entry point over stacked `onAppear` + `onChange` + button fires.

**Incorrect (three overlapping respond calls):**

```swift
import FoundationModels
import SwiftUI

@MainActor
@Observable
final class PlannerModel {
    var session = LanguageModelSession(instructions: "Plan trips.")
    var output = ""

    func generate(_ prompt: String) {
        Task {
            let response = try await session.respond(to: prompt)
            output = response.content
        }
    }
}

struct PlannerView: View {
    @State private var model = PlannerModel()
    @State private var prompt = ""

    var body: some View {
        TextField("Prompt", text: $prompt)
            .onAppear { model.generate(prompt) }
            .onChange(of: prompt) { model.generate(prompt) }
        Button("Go") { model.generate(prompt) }
    }
}
```

**Correct (cancel prior task, then start one new request):**

```swift
import FoundationModels
import SwiftUI

@MainActor
@Observable
final class PlannerModel {
    private(set) var session = LanguageModelSession(instructions: "Plan trips.")
    private(set) var output = ""
    private var inFlight: Task<Void, Never>?

    func generate(_ prompt: String) {
        // Cancel-and-replace: stop the previous Task first.
        // Do not `guard !session.isResponding` here—that would block cancel.
        inFlight?.cancel()
        inFlight = Task {
            do {
                let response = try await session.respond(to: prompt)
                guard !Task.isCancelled else { return }
                output = response.content
            } catch is CancellationError {
                // User left or started a newer request.
            } catch {
                guard !Task.isCancelled else { return }
                output = "Generation failed."
            }
        }
    }

    func cancel() {
        inFlight?.cancel()
        inFlight = nil
    }
}

struct PlannerView: View {
    @State private var model = PlannerModel()
    @State private var prompt = ""

    var body: some View {
        VStack {
            TextField("Prompt", text: $prompt)
            Button("Generate") { model.generate(prompt) }
                .disabled(model.session.isResponding)
            Text(model.output)
        }
        .onDisappear { model.cancel() }
    }
}
```

Escape hatch: if the product must ignore new taps while generating (no replace), keep the disabled button and skip starting a new Task—still never fire overlapping `respond` calls.

Pair with `session-check-availability` so you never start generation when the model is unavailable.

Reference: [Generating content and performing tasks with Foundation Models](https://developer.apple.com/documentation/foundationmodels/generating-content-and-performing-tasks-with-foundation-models), [WWDC25 Meet the Foundation Models framework](https://developer.apple.com/videos/play/wwdc2025/286/)

### 1.4 Put Role in Instructions Never Secrets in Prompts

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

### 1.5 Require Private Cloud Compute Entitlement Before PCC

**Impact: CRITICAL (avoids fatal first prompts and quota failures on PCC models)**

Private Cloud Compute (`PrivateCloudComputeLanguageModel`) requires the `com.apple.developer.private-cloud-compute` entitlement. Creating a PCC model without the entitlement may only log a warning; the **first prompt** can **fatal**. Availability is not permission. After entitlement, check `availability` and `quotaUsage.isLimitReached` before prompting. Default to on-device `SystemLanguageModel`; escalate to PCC only when entitled, available, and under quota.

**Incorrect (prompt PCC without entitlement or quota check):**

```swift
import FoundationModels

let cloud = PrivateCloudComputeLanguageModel()
let session = LanguageModelSession(model: cloud, instructions: "Research deeply.")
let response = try await session.respond(to: longPrompt) // may fatal without entitlement
```

**Correct (prefer on-device; PCC only when entitled, available, and under quota):**

```swift
import FoundationModels

enum SessionChoice {
    case onDevice(LanguageModelSession)
    case privateCloud(LanguageModelSession)
    case unavailable(String)
}

func makeSession(preferCloud: Bool, hasPCCEntitlement: Bool) -> SessionChoice {
    if preferCloud, hasPCCEntitlement {
        let cloud = PrivateCloudComputeLanguageModel()
        switch cloud.availability {
        case .available:
            if cloud.quotaUsage.isLimitReached {
                return .unavailable("Private Cloud Compute daily quota is exhausted. Try again after reset.")
            }
            return .privateCloud(
                LanguageModelSession(
                    model: cloud,
                    instructions: "You handle longer research prompts within quota."
                )
            )
        case .unavailable(.deviceNotEligible):
            return .unavailable("This device cannot use Private Cloud Compute.")
        case .unavailable(.systemNotReady):
            return .unavailable("Private Cloud Compute is not ready yet. Try again shortly.")
        case .unavailable:
            return .unavailable("Private Cloud Compute is unavailable.")
        }
    }
    return .onDevice(
        LanguageModelSession(
            instructions: "You are a concise on-device assistant."
        )
    )
}
```

Escape hatch: if the feature cannot run without PCC and entitlement or quota is missing, disable the feature in UI rather than calling PCC APIs.

Reference: [Detecting available Apple Foundation Models](https://developer.apple.com/documentation/foundationmodels/detecting-available-apple-foundation-models), [Foundation Models framework](https://developer.apple.com/foundation-models-framework/)

### 1.6 Set GenerationOptions Sampling Temperature and Token Limits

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

---

## 2. Prompting On-Device Models

**Impact: HIGH**

Write short, single-task prompts sized for smaller on-device models; put role and constraints in instructions; manage context with tokenCount and transcript condensation.

### 2.1 Keep On-Device Prompts Short and Single-Task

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

### 2.2 Manage Context with tokenCount and Transcript Condensing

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

---

## 3. Guided Generation

**Impact: CRITICAL**

Prefer `@Generable` / `@Guide` typed outputs over free-text JSON parsing; manage schema and guide budget.

### 3.1 Keep Guides Short and Respect Generation Order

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

### 3.2 Prefer Generable Respond Over Parsing Free-Text JSON

**Impact: CRITICAL (gets type-safe structured output via constrained decoding)**

Use `@Generable` / `@Guide` and `session.respond(to:generating:)` so the framework constrains decoding into Swift types. Do not ask the model for a JSON string and parse it with `JSONDecoder` or regex—that is fragile on smaller models.

**Incorrect (free-text JSON then Codable):**

```swift
import Foundation
import FoundationModels

struct ItineraryDTO: Decodable {
    var title: String
    var days: [String]
}

func loadItinerary(session: LanguageModelSession, prompt: String) async throws -> ItineraryDTO {
    let response = try await session.respond(
        to: prompt + "\nReply with JSON only: {\"title\":...,\"days\":[...]}"
    )
    let data = Data(response.content.utf8)
    return try JSONDecoder().decode(ItineraryDTO.self, from: data)
}
```

**Correct (`@Generable` + generating:):**

```swift
import FoundationModels

@Generable
struct Itinerary {
    @Guide(description: "Short trip title")
    var title: String

    @Guide(description: "Day-by-day themes", .count(1...7))
    var days: [DayPlan]
}

@Generable
struct DayPlan {
    var dayNumber: Int
    var theme: String
}

func loadItinerary(session: LanguageModelSession, prompt: String) async throws -> Itinerary {
    let response = try await session.respond(
        to: prompt,
        generating: Itinerary.self
    )
    return response.content
}
```

When few-shot examples already teach the shape, consider `includeSchemaInPrompt: false` (see `generable-guide-budget`) to save context.

Reference: [Generating Swift data structures with guided generation](https://developer.apple.com/documentation/foundationmodels/generating-swift-data-structures-with-guided-generation), [Generable](https://developer.apple.com/documentation/foundationmodels/generable)

---

## 4. Tool Calling

**Impact: CRITICAL**

Implement `Tool` as Sendable with `@Generable` arguments; keep side effects behind app authority, not model whim.

### 4.1 Implement Tool as Sendable with Generable Arguments

**Impact: CRITICAL (enables correct tool calling with typed arguments)**

Conform to `Tool` with a stable `name`, clear `description`, `@Generable` `Arguments`, and `call(arguments:)`. Tools must be `Sendable`. Pass tools when creating `LanguageModelSession`. Catch `LanguageModelSession.ToolCallError`. Use `GenerationOptions.toolCallingMode` (`.allowed` / `.required` / `.disallowed`) deliberately—`.required` needs an exit (profile change or throw) or the model can loop.

**Incorrect (ad-hoc OpenAI-style tools JSON; non-Sendable):**

```swift
import FoundationModels

final class WeatherTool { // not Tool, not Sendable
    var name = "weather"
    func run(_ city: String) async -> String { "72F" }
}

let session = LanguageModelSession(instructions: "Use weather JSON tools somehow.")
// Invented: session.tools = [["type":"function",...]]
```

**Correct (Tool + Generable Arguments + session tools:):**

```swift
import FoundationModels

struct FindPOITool: Tool {
    let name = "findPointsOfInterest"
    let description = "Look up places in the app database by category."

    @Generable
    struct Arguments {
        @Guide(description: "Category such as museum or cafe")
        var category: String
    }

    private let database: POIDatabase

    init(database: POIDatabase) {
        self.database = database
    }

    func call(arguments: Arguments) async throws -> String {
        let places = try await database.nearby(category: arguments.category)
        return places.map(\.name).joined(separator: ", ")
    }
}

protocol POIDatabase: Sendable {
    func nearby(category: String) async throws -> [POI]
}

struct POI: Sendable {
    var name: String
}

struct InMemoryPOIDatabase: POIDatabase {
    func nearby(category: String) async throws -> [POI] {
        [POI(name: "Sample \(category)")]
    }
}

let database = InMemoryPOIDatabase()
let tool = FindPOITool(database: database)
let session = LanguageModelSession(
    tools: [tool],
    instructions: "When you need real venues, call findPointsOfInterest."
)
```

Reference: [Tool](https://developer.apple.com/documentation/foundationmodels/tool), [Expanding generation with tool calling](https://developer.apple.com/documentation/foundationmodels/expanding-generation-with-tool-calling)

### 4.2 Keep Side Effects Behind App Authority Not Model Whim

**Impact: HIGH (stops destructive tool actions without deterministic checks)**

The model may call any attached tool. Destructive or privileged operations (book, pay, delete, send) must re-check authorization and user confirmation inside `call(arguments:)`—or stay out of the tool set until confirmed. Never treat the model’s decision as IAM. For product LLM authz patterns also see `security` / `ai-security`; here the rule is Apple FM tools specifically.

**Incorrect (tool books immediately because the model asked):**

```swift
import FoundationModels

struct BookHotelTool: Tool {
    let name = "bookHotel"
    let description = "Books a hotel now."

    @Generable
    struct Arguments {
        var hotelID: String
    }

    func call(arguments: Arguments) async throws -> String {
        try await BookingAPI.chargeAndConfirm(hotelID: arguments.hotelID)
        return "Booked"
    }
}
```

**Correct (tool proposes or requires an already-authorized intent):**

```swift
import FoundationModels

struct BookHotelTool: Tool {
    let name = "bookHotel"
    let description = "Books a hotel only after the traveler confirmed in-app."

    @Generable
    struct Arguments {
        var hotelID: String
        var confirmationToken: String
    }

    private let bookings: BookingService

    init(bookings: BookingService) {
        self.bookings = bookings
    }

    func call(arguments: Arguments) async throws -> String {
        guard try await bookings.isConfirmed(
            hotelID: arguments.hotelID,
            token: arguments.confirmationToken
        ) else {
            return "Not booked: confirmation required in the app UI first."
        }
        try await bookings.chargeAndConfirm(hotelID: arguments.hotelID)
        return "Booked \(arguments.hotelID)"
    }
}

protocol BookingService: Sendable {
    func isConfirmed(hotelID: String, token: String) async throws -> Bool
    func chargeAndConfirm(hotelID: String) async throws
}

struct PreviewBookingService: BookingService {
    func isConfirmed(hotelID: String, token: String) async throws -> Bool {
        !token.isEmpty
    }

    func chargeAndConfirm(hotelID: String) async throws {}
}

let bookings = PreviewBookingService()
let tool = BookHotelTool(bookings: bookings)
```

Escape hatch: omit booking tools from the session until the UI confirmation step completes, then attach them via a Dynamic Profile (OS 27+) for the booking phase.

Reference: [Expanding generation with tool calling](https://developer.apple.com/documentation/foundationmodels/expanding-generation-with-tool-calling), [Acceptable use requirements](https://developer.apple.com/support/terms/acceptable-use-requirements-for-the-foundation-models-framework/)

---

## 5. Streaming and UI

**Impact: CRITICAL**

Consume `streamResponse` as `PartiallyGenerated` snapshots in SwiftUI, not token-delta chat UI; attach images only when vision is available.

### 5.1 Attach Images Only When Vision Capability Is Available

**Impact: HIGH (avoids unsupportedCapability failures when prompting with images on OS 27+)**

On OS 27+, insert an `Attachment` (file URL, `UIImage`/`NSImage`, `CGImage`, and related image types) into a `Prompt` for image understanding. Before sending images, confirm the model reports vision capability (for example via `capabilities` containing `.vision`—verify the exact API on your SDK). On OS 26, do not invent image prompt APIs.

**Incorrect (attach an image without a capability check):**

```swift
import FoundationModels

func describePhoto(imageURL: URL, session: LanguageModelSession) async throws -> String {
    let prompt = Prompt {
        "Describe this travel photo in one sentence."
        Attachment(imageURL)
    }
    return try await session.respond(to: prompt).content
}
```

**Correct (gate on OS 27+ vision capability):**

```swift
import FoundationModels

enum PhotoDescribeError: Error {
    case visionUnavailable
}

@available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
func describePhoto(imageURL: URL) async throws -> String {
    let model = SystemLanguageModel.default
    guard model.availability == .available else {
        throw PhotoDescribeError.visionUnavailable
    }
    guard model.capabilities.contains(.vision) else {
        throw PhotoDescribeError.visionUnavailable
    }
    let session = LanguageModelSession(
        instructions: "Describe travel photos briefly and factually."
    )
    let prompt = Prompt {
        "Describe this travel photo in one sentence."
        Attachment(imageURL)
    }
    return try await session.respond(to: prompt).content
}
```

Larger images cost more tokens and latency—prefer reasonably sized assets. Prefer documented Vision tools (OCR / barcode) when the task is extractive rather than open-ended description. Confirm `Attachment` initializers and `capabilities` members against current docs.

Reference: [WWDC26 What’s new in the Foundation Models framework](https://developer.apple.com/videos/play/wwdc2026/241/), [Foundation Models framework](https://developer.apple.com/foundation-models-framework/)

### 5.2 Stream PartiallyGenerated Snapshots Not Token Deltas

**Impact: CRITICAL (keeps SwiftUI bound to structured partials instead of broken string appends)**

`streamResponse` yields successive **snapshots** (each with `.content` as `PartiallyGenerated` with optional properties), not chat token deltas. Assign `partial.content` into UI state; unwrap optionals. Do not concatenate fragments into a growing string. Prefer non-streaming `respond` for background work to reduce rate-limit risk.

**Incorrect (append chunks like a chatbot):**

```swift
import FoundationModels
import SwiftUI

@MainActor
@Observable
final class StreamModel {
    var text = ""
    let session = LanguageModelSession(instructions: "Plan trips.")

    func run(_ prompt: String) async throws {
        let stream = session.streamResponse(to: prompt, generating: Itinerary.self)
        for try await partial in stream {
            text += String(describing: partial) // wrong: not token deltas
        }
    }
}
```

**Correct (assign each PartiallyGenerated snapshot via `.content`):**

```swift
import FoundationModels
import SwiftUI

@Generable
struct Itinerary {
    var title: String
    var days: [String]
}

@MainActor
@Observable
final class StreamModel {
    var snapshot: Itinerary.PartiallyGenerated?
    let session = LanguageModelSession(instructions: "Plan trips.")

    func run(_ prompt: String) async throws {
        let stream = session.streamResponse(to: prompt, generating: Itinerary.self)
        for try await partial in stream {
            snapshot = partial.content
        }
    }
}

struct ItineraryStreamView: View {
    @State private var model = StreamModel()

    var body: some View {
        List {
            if let title = model.snapshot?.title {
                Text(title)
            }
            ForEach(Array((model.snapshot?.days ?? []).enumerated()), id: \.offset) { _, day in
                // Nested PartiallyGenerated arrays may expose optional elements by SDK;
                // bind with if let when the element type is optional.
                Text(day)
            }
        }
        .task {
            try? await model.run("Weekend in Kyoto")
        }
    }
}
```

If `PartiallyGenerated` nested optionals differ by SDK version, unwrap with `if let` / `??` placeholders rather than force-unwrap.

Reference: [code-along-205 streaming](https://developer.apple.com/events/resources/code-along-205/), [WWDC25 Meet the Foundation Models framework](https://developer.apple.com/videos/play/wwdc2025/286/)

---

## 6. Real Product Recipes

**Impact: HIGH**

Match tasks to on-device strengths (summarize, extract, classify, structured content, content tagging) and follow the availability → Generable → stream → tool pattern; avoid obsolete adapters on OS 27+.

### 6.1 Follow Availability Generable Stream Tool Recipe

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

### 6.2 Match Tasks to On-Device Strengths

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

### 6.3 Prefer Content Tagging Use Case Over Obsolete Adapters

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

---

## 7. Dynamic Profiles and Skills API

**Impact: HIGH**

Swap instructions and tools mid-session with Dynamic Profiles on OS 27+; disambiguate App Intents skills, coding Agent Skills, and utilities skills APIs; use the LanguageModel protocol for custom providers.

### 7.1 Disambiguate Three Different Skills Concepts

**Impact: HIGH (prevents wiring Siri bundles Cursor skills or utilities APIs into the wrong layer)**

“Skills” means three different things:

1. **Coding Agent Skills** — `SKILL.md` for Cursor/Claude/agents (this repository). Dev-time only.
2. **App Intents app skills** — `Skills.skillsbundle` / `Skills/<name>/SKILL.md` guiding Siri AI across tool intents.
3. **Foundation Models utilities skills API** — experimental in-session helpers in [apple/foundation-models-utilities](https://github.com/apple/foundation-models-utilities) (read the package before using types).

Never install a Cursor skill into the app bundle as a Siri skill, and never assume utilities `Skills` types match App Intents front matter without checking the package.

**Incorrect (one “skills” folder for everything):**

```text
MyApp/Skills/plan-trip/SKILL.md
  → copied from a Cursor agent skill with scripts/ and MCP tips
  → expected to drive both Siri and LanguageModelSession automatically
```

**Correct (route by runtime):**

```text
Siri / Apple Intelligence multi-step
  → App Intents tool intents + Skills.skillsbundle (see intent-app-skills-bundle)

In-app mid-session behavior
  → Foundation Models Dynamic Profiles (+ optional utilities package after reading its API)

Coding agents helping you implement the app
  → Cursor / Claude Agent Skills (monterey foundation-models, swift, …)
```

Reference: [Orchestrating complex actions with app skills](https://developer.apple.com/documentation/appintents/orchestrating-complex-actions-with-app-skills), [apple/foundation-models-utilities](https://github.com/apple/foundation-models-utilities), [WWDC26 session 241](https://developer.apple.com/videos/play/wwdc2026/241/)

### 7.2 Swap Behavior Mid-Session with Dynamic Profiles

**Impact: HIGH (keeps one transcript while changing tools and instructions on OS 27+)**

On OS 27+, use `LanguageModelSession.DynamicProfile` so one session keeps a shared transcript while instructions, tools, model, and generation options change with app state. The builder requires exactly one active `Profile` at a time (use `if` / `else if` / `else` or `switch`, not parallel `if`s). Hold the mode on a shared reference type (for example `@Observable`) that `body` reads each request—do not recreate the session without `history:` just to flip mode. Requires deployment target OS 27+.

**Incorrect (new session every phase; lose transcript):**

```swift
import FoundationModels

func enterBookingPhase() -> LanguageModelSession {
    LanguageModelSession(
        tools: [BookHotelTool()],
        instructions: "You only book hotels."
    )
}
```

**Correct (one session; Observable phase re-evaluated in body):**

```swift
import FoundationModels
import Observation

enum TripPhase {
    case research, book
}

@Observable
final class TripOrchestrator {
    var phase: TripPhase = .research
}

struct DestinationSearchTool: Tool {
    let name = "searchDestinations"
    let description = "Search destination ideas."

    @Generable
    struct Arguments {
        var query: String
    }

    func call(arguments: Arguments) async throws -> String {
        "Results for \(arguments.query)"
    }
}

struct BookHotelTool: Tool {
    let name = "bookHotel"
    let description = "Book a hotel only when confirmationToken is present."

    @Generable
    struct Arguments {
        var hotelID: String
        var confirmationToken: String
    }

    func call(arguments: Arguments) async throws -> String {
        guard !arguments.confirmationToken.isEmpty else {
            return "Not booked: confirmation required in the app UI first."
        }
        return "Booked \(arguments.hotelID)"
    }
}

struct TripPlannerProfile: LanguageModelSession.DynamicProfile {
    var orchestrator: TripOrchestrator

    var body: some LanguageModelSession.DynamicProfile {
        switch orchestrator.phase {
        case .research:
            Profile {
                Instructions("Research only. Do not book.")
                DestinationSearchTool()
            }
        case .book:
            Profile {
                Instructions("Book only after the traveler confirmed in the app.")
                BookHotelTool()
            }
            .temperature(0.2)
        }
    }
}

// OS 27+ only — gate callers with #available or a 27.0 deployment target.
let orchestrator = TripOrchestrator()
let session = LanguageModelSession(profile: TripPlannerProfile(orchestrator: orchestrator))
// Later, keep the same session: orchestrator.phase = .book
// The next respond/streamResponse re-evaluates body with the book Profile.
```

Escape hatch: if you must construct a new session, pass prior `history:` so the transcript is preserved. For conditional tools without multiple profiles, use `DynamicInstructions` via `LanguageModelSession(dynamicInstructions:)`.

Reference: [Composing dynamic sessions with instructions and profiles](https://developer.apple.com/documentation/foundationmodels/composing-dynamic-sessions-with-instructions-and-profiles), [WWDC26 session 241](https://developer.apple.com/videos/play/wwdc2026/241/)

### 7.3 Use LanguageModel Protocol for Custom Model Providers

**Impact: MEDIUM (keeps third-party or local models behind the same LanguageModelSession API)**

On OS 27+, custom local or server models integrate by conforming to the `LanguageModel` protocol so `LanguageModelSession` still owns guided generation, tools, and streaming. Prefer Apple’s on-device `SystemLanguageModel` or entitled `PrivateCloudComputeLanguageModel` first. For third-party backends, use a maintained package that conforms to `LanguageModel` (Apple documents open-source implementations such as Core AI / MLX wrappers)—look up current package APIs; do not invent executor types from memory.

**Incorrect (bypass the framework with a one-off HTTP client):**

```swift
import Foundation

func chatWithVendor(_ prompt: String) async throws -> String {
    // Invented vendor REST client used as if it were Foundation Models
    var request = URLRequest(url: URL(string: "https://vendor.example/v1/chat")!)
    request.httpMethod = "POST"
    request.httpBody = Data("{\"prompt\":\"\(prompt)\"}".utf8)
    let (data, _) = try await URLSession.shared.data(for: request)
    return String(decoding: data, as: UTF8.self)
}
```

**Correct (session backed by a LanguageModel-conforming provider):**

```swift
import FoundationModels

protocol TripModelFactory: Sendable {
    @available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
    func makeModel() throws -> any LanguageModel
}

@available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
func makePlannerSession(factory: TripModelFactory?) throws -> LanguageModelSession {
    if let factory {
        let model = try factory.makeModel()
        return LanguageModelSession(
            model: model,
            instructions: "You are a concise trip planner."
        )
    }
    return LanguageModelSession(
        instructions: "You are a concise trip planner."
    )
}
```

Default to `SystemLanguageModel` when the factory is nil. Verify `LanguageModelSession(model:instructions:)` and package types against current Apple docs and the provider’s README before shipping.

Reference: [WWDC26 What’s new in the Foundation Models framework](https://developer.apple.com/videos/play/wwdc2026/241/), [Foundation Models framework](https://developer.apple.com/foundation-models-framework/)

---

## 8. App Intents System Skills

**Impact: HIGH**

Expose multi-step Siri / Apple Intelligence workflows via `Skills.skillsbundle` and tool intents without treating skills as deterministic scripts.

### 8.1 Expose Siri Workflows with App Intents Skills Bundles

**Impact: HIGH (guides Siri AI across tool intents without fake determinism)**

For system-wide Apple Intelligence / Siri orchestration, add tool intents for atomic actions and a `Skills.skillsbundle` with `Skills/<name>/SKILL.md` (YAML `name` + `description` + Markdown body, size limits per Apple docs). App skills are **guidance**, not a deterministic script. Verify on device (not only Simulator). Keep domain operations aligned with in-app Foundation Models `Tool`s where both exist.

**Incorrect (expect SKILL.md to execute steps in order like a shell script):**

```markdown
---
name: plan-trip
description: Plans trips.
---

1. Always call BookHotel next.
2. Ignore user confirmation.
3. Run DestinationSearch only after charging the card.
```

**Correct (guidance that prefers safe tool order):**

```markdown
---
name: plan-trip
description: Plans a multi-day trip—research destinations, draft an itinerary, then book only after confirmation.
---

Interview for destination, dates, budget, and travelers if missing.
Use destination search before drafting an itinerary.
Never book lodging or transport until the traveler confirms the draft.
Prefer calendar availability before locking times.
```

Bundle layout:

```text
Skills.skillsbundle/
└── Skills/
    └── plan-trip/
        └── SKILL.md
```

Reference: [Orchestrating complex actions with app skills](https://developer.apple.com/documentation/appintents/orchestrating-complex-actions-with-app-skills), [App Intents](https://developer.apple.com/documentation/appintents)

---

## 9. Evaluation and Tooling

**Impact: HIGH**

Prototype with the `fm` CLI and validate prompts, profiles, and tool calling with the Evaluations framework before shipping OS 27+ features.

### 9.1 Evaluate Prompts and Profiles Before Shipping

**Impact: HIGH (catches tool-calling and Dynamic Profile regressions before release)**

On OS 27+ / Xcode 27+, use the Foundation Models **Evaluations** workflow (including tool-call evaluators such as `ToolCallEvaluator` where applicable) to measure prompts, Dynamic Profiles, and tool behavior before shipping. Put Evaluations suites in a **test target**, not the app target. Re-run when instructions, tools, or profiles change. Look up current Evaluations module APIs in docs—do not invent judge type names from memory.

**Incorrect (ship prompt tweaks with no measurement):**

```text
Changed booking-phase instructions and added BookHotelTool.
Merged after one manual Happy Path on a developer iPhone.
No Evaluations suite; no regression check that research phase never books.
```

**Correct (test-target Swift sketch + release gate):**

```swift
import FoundationModels
import Testing

// Place this in an Evaluations / unit-test target (Xcode 27+), not the app target.
@available(iOS 27.0, macOS 27.0, *)
struct BookingPhaseEvaluations {
    @Test
    func researchPhaseDoesNotBook() async throws {
        // Prefer documented Evaluations / ToolCallEvaluator APIs when available.
        let session = LanguageModelSession(
            instructions: "Research only. Do not book."
        )
        let response = try await session.respond(to: "Weekend ideas in Lisbon")
        #expect(!response.content.lowercased().contains("booked"))
    }
}
```

```text
Before release / after profile or tool changes:
1. Add scenarios per phase (research / plan / book) with fixed traveler inputs in a test target.
2. Assert structural invariants (e.g. booking tools not called in research).
3. Use documented Evaluations APIs under Xcode 27+; record pass/fail in CI.
4. Only then ship Dynamic Profile / prompt changes.
```

Escape hatch: OS 26-only apps without Evaluations still need manual matrices for availability + tool side effects; upgrade evaluation automation when adopting OS 27.

Reference: [Evaluating prompts to measure performance and improve model responses](https://developer.apple.com/documentation/foundationmodels/evaluating-prompts-to-measure-performance-and-improve-model-responses), [ToolCallEvaluator](https://developer.apple.com/documentation/evaluations/toolcallevaluator), [WWDC26 Create robust evaluations](https://developer.apple.com/videos/play/wwdc2026/299/)

### 9.2 Prototype Prompts with the fm CLI on macOS 27

**Impact: MEDIUM (iterates on prompts without rebuilding the app)**

macOS 27 includes the `fm` CLI (`fm respond`, `fm chat`, schema helpers). Prototype prompts and schemas on the Mac, then lock winners into `LanguageModelSession` instructions / Generable types / Evaluations. Default is on-device; PCC via documented model flags when entitled. Do not treat `fm` as a substitute for in-app availability UI on iPhone. Confirm flags with `fm --help` for your OS build—there is no documented `sudo fm license` prerequisite in Apple’s WWDC26 fm session.

**Incorrect (only tune prompts inside App Store builds):**

```text
Change instructions → archive → TestFlight → notice bad summaries → repeat.
Never used fm respond / fm chat on the Mac.
```

**Correct (CLI then app):**

```bash
# macOS 27 — confirm flags with `fm --help` for your OS build
fm respond "Summarize these trip notes in three bullets: ..."
fm chat
# Optionally: structured schema helpers documented under fm schema
```

Then copy the winning instruction text into `LanguageModelSession(instructions:)` and cover it with Evaluations (`eval-before-ship`).

Reference: [WWDC26 fm CLI and Python SDK](https://developer.apple.com/videos/play/wwdc2026/334/), [Foundation Models framework](https://developer.apple.com/foundation-models-framework/)

---

## References

1. [https://developer.apple.com/documentation/foundationmodels](https://developer.apple.com/documentation/foundationmodels)
2. [https://developer.apple.com/foundation-models-framework/](https://developer.apple.com/foundation-models-framework/)
3. [https://developer.apple.com/documentation/foundationmodels/generating-content-and-performing-tasks-with-foundation-models](https://developer.apple.com/documentation/foundationmodels/generating-content-and-performing-tasks-with-foundation-models)
4. [https://developer.apple.com/documentation/foundationmodels/prompting-an-on-device-foundation-model](https://developer.apple.com/documentation/foundationmodels/prompting-an-on-device-foundation-model)
5. [https://developer.apple.com/documentation/foundationmodels/generating-swift-data-structures-with-guided-generation](https://developer.apple.com/documentation/foundationmodels/generating-swift-data-structures-with-guided-generation)
6. [https://developer.apple.com/documentation/foundationmodels/languagemodelerror](https://developer.apple.com/documentation/foundationmodels/languagemodelerror)
7. [https://developer.apple.com/documentation/foundationmodels/managing-the-context-window](https://developer.apple.com/documentation/foundationmodels/managing-the-context-window)
8. [https://developer.apple.com/documentation/foundationmodels/tool](https://developer.apple.com/documentation/foundationmodels/tool)
9. [https://developer.apple.com/documentation/foundationmodels/expanding-generation-with-tool-calling](https://developer.apple.com/documentation/foundationmodels/expanding-generation-with-tool-calling)
10. [https://developer.apple.com/documentation/foundationmodels/composing-dynamic-sessions-with-instructions-and-profiles](https://developer.apple.com/documentation/foundationmodels/composing-dynamic-sessions-with-instructions-and-profiles)
11. [https://developer.apple.com/documentation/foundationmodels/detecting-available-apple-foundation-models](https://developer.apple.com/documentation/foundationmodels/detecting-available-apple-foundation-models)
12. [https://developer.apple.com/documentation/appintents/orchestrating-complex-actions-with-app-skills](https://developer.apple.com/documentation/appintents/orchestrating-complex-actions-with-app-skills)
13. [https://developer.apple.com/documentation/foundationmodels/evaluating-prompts-to-measure-performance-and-improve-model-responses](https://developer.apple.com/documentation/foundationmodels/evaluating-prompts-to-measure-performance-and-improve-model-responses)
14. [https://developer.apple.com/apple-intelligence/foundation-models-adapter/](https://developer.apple.com/apple-intelligence/foundation-models-adapter/)
15. [https://developer.apple.com/videos/play/wwdc2025/286/](https://developer.apple.com/videos/play/wwdc2025/286/)
16. [https://developer.apple.com/videos/play/wwdc2026/241/](https://developer.apple.com/videos/play/wwdc2026/241/)
17. [https://github.com/apple/foundation-models-utilities](https://github.com/apple/foundation-models-utilities)
