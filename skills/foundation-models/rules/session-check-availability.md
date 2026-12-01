---
title: Gate Generation on SystemLanguageModel Availability
impact: CRITICAL
impactDescription: prevents crashes and hung UI when the model is missing or downloading
tags: session, availability, SystemLanguageModel, fallback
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
            ContentUnavailableView("Device Not Supported", systemImage: "iphone.slash")
        case .unavailable(.appleIntelligenceNotEnabled):
            ContentUnavailableView(
                "Apple Intelligence Off",
                systemImage: "apple.intelligence",
                description: Text("Turn on Apple Intelligence in Settings to use this feature.")
            )
        case .unavailable(.modelNotReady):
            ContentUnavailableView(
                "Model Preparing",
                systemImage: "arrow.down.circle",
                description: Text("The on-device model is still downloading. Try again shortly.")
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

Escape hatch: for features that work without the model, show non-AI UI in every unavailable branch instead of `ContentUnavailableView`.

Reference: [Generating content and performing tasks with Foundation Models](https://developer.apple.com/documentation/foundationmodels/generating-content-and-performing-tasks-with-foundation-models), [Detecting available Apple Foundation Models](https://developer.apple.com/documentation/foundationmodels/detecting-available-apple-foundation-models)
