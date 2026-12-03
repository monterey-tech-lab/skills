---
title: One Generation at a Time with isResponding
impact: CRITICAL
impactDescription: avoids concurrent-request errors and overlapping spinners
tags: session, isResponding, concurrency, SwiftUI, iOS26
---

## One Generation at a Time with isResponding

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
