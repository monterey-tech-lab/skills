---
title: Gate Generation on SystemLanguageModel Availability
impact: CRITICAL
impactDescription: prevents crashes and hung UI when the model is missing or downloading
tags: session, availability, SystemLanguageModel, fallback, iOS26
---

## Gate Generation on SystemLanguageModel Availability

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
