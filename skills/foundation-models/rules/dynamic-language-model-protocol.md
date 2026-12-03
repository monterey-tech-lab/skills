---
title: Use LanguageModel Protocol for Custom Model Providers
impact: MEDIUM
impactDescription: keeps third-party or local models behind the same LanguageModelSession API
tags: dynamic, LanguageModel, providers, iOS27
---

## Use LanguageModel Protocol for Custom Model Providers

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
