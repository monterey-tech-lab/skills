// Rules: stream-partially-generated, session-single-flight, session-check-availability

import FoundationModels
import Observation
import SwiftUI

@Generable
public struct StreamItinerary {
    public var title: String
    public var days: [String]
}

@MainActor
@Observable
public final class StreamModel {
    public var snapshot: StreamItinerary.PartiallyGenerated?
    public let session = LanguageModelSession(instructions: "Plan trips.")

    public init() {}

    public func run(_ prompt: String) async throws {
        let stream = session.streamResponse(to: prompt, generating: StreamItinerary.self)
        for try await partial in stream {
            snapshot = partial.content
        }
    }
}

@MainActor
@Observable
public final class PlannerModel {
    public private(set) var session = LanguageModelSession(instructions: "Plan trips.")
    public private(set) var output = ""
    private var inFlight: Task<Void, Never>?

    public init() {}

    public func generate(_ prompt: String) {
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

    public func cancel() {
        inFlight?.cancel()
        inFlight = nil
    }
}

public struct AvailabilityGateView: View {
    private var model: SystemLanguageModel { .default }
    @State private var prompt = ""
    @State private var result = ""

    public init() {}

    public var body: some View {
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
            ContentUnavailableView("Apple Intelligence Off", systemImage: "apple.intelligence")
        case .unavailable(.modelNotReady):
            ContentUnavailableView("Model Preparing", systemImage: "arrow.down.circle")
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
