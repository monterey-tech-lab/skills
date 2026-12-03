---
title: Stream PartiallyGenerated Snapshots Not Token Deltas
impact: CRITICAL
impactDescription: keeps SwiftUI bound to structured partials instead of broken string appends
tags: stream, PartiallyGenerated, streamResponse, SwiftUI, iOS26
---

## Stream PartiallyGenerated Snapshots Not Token Deltas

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
