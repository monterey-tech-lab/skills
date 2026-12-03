---
title: Implement Tool as Sendable with Generable Arguments
impact: CRITICAL
impactDescription: enables correct tool calling with typed arguments
tags: tool, Sendable, Generable, call, iOS26
---

## Implement Tool as Sendable with Generable Arguments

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
