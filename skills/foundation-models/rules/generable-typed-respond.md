---
title: Prefer Generable Respond Over Parsing Free-Text JSON
impact: CRITICAL
impactDescription: gets type-safe structured output via constrained decoding
tags: generable, Guide, structured-output
---

## Prefer Generable Respond Over Parsing Free-Text JSON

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
