---
title: Swap Behavior Mid-Session with Dynamic Profiles
impact: HIGH
impactDescription: keeps one transcript while changing tools and instructions on OS 27+
tags: dynamic, DynamicProfile, Profile, OS27
---

## Swap Behavior Mid-Session with Dynamic Profiles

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
