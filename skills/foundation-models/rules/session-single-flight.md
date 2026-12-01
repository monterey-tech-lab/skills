---
title: One Generation at a Time with isResponding
impact: CRITICAL
impactDescription: avoids concurrent-request errors and overlapping spinners
tags: session, isResponding, concurrency, SwiftUI
---

## One Generation at a Time with isResponding

**Impact: CRITICAL (avoids concurrent-request errors and overlapping spinners)**

A `LanguageModelSession` accepts one request at a time. Concurrent `respond` / `streamResponse` calls error. Gate on `session.isResponding`, cancel the previous SwiftUI task, and prefer a single `.task` or button entry point over stacked `onAppear` + `onChange` + button fires.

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

**Correct (guard isResponding; cancel prior task):**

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
        guard !session.isResponding else { return }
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

Pair with `session-check-availability` so you never start generation when the model is unavailable.

Reference: [Generating content and performing tasks with Foundation Models](https://developer.apple.com/documentation/foundationmodels/generating-content-and-performing-tasks-with-foundation-models), [WWDC25 Meet the Foundation Models framework](https://developer.apple.com/videos/play/wwdc2025/286/)
