---
title: Keep Side Effects Behind App Authority Not Model Whim
impact: HIGH
impactDescription: stops destructive tool actions without deterministic checks
tags: tool, authority, safety, side-effects
---

## Keep Side Effects Behind App Authority Not Model Whim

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
