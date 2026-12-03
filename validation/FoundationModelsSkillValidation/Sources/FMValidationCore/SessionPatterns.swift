// Rules: session-pcc-entitlement, session-handle-errors, session-generation-options,
// prompt-manage-context-window, tool-sendable-protocol, generable-guide-budget,
// generable-typed-respond, recipe-content-tagging-no-adapters

import FoundationModels

// MARK: - PCC entitlement + quota (session-pcc-entitlement)

public enum SessionChoice: Sendable {
    case onDevice(LanguageModelSession)
    case privateCloud(LanguageModelSession)
    case unavailable(String)
}

public func makeSession(preferCloud: Bool, hasPCCEntitlement: Bool) -> SessionChoice {
    if preferCloud, hasPCCEntitlement {
        let cloud = PrivateCloudComputeLanguageModel()
        switch cloud.availability {
        case .available:
            if cloud.quotaUsage.isLimitReached {
                return .unavailable(
                    "Private Cloud Compute daily quota is exhausted. Try again after reset."
                )
            }
            return .privateCloud(
                LanguageModelSession(
                    model: cloud,
                    instructions: "You handle longer research prompts within quota."
                )
            )
        case .unavailable(.deviceNotEligible):
            return .unavailable("This device cannot use Private Cloud Compute.")
        case .unavailable(.systemNotReady):
            return .unavailable("Private Cloud Compute is not ready yet. Try again shortly.")
        case .unavailable:
            return .unavailable("Private Cloud Compute is unavailable.")
        }
    }
    return .onDevice(
        LanguageModelSession(
            instructions: "You are a concise on-device assistant."
        )
    )
}

// MARK: - Typed errors (session-handle-errors)

public enum SummarizeOutcome: Sendable {
    case text(String)
    case userMessage(String)
}

public func summarize(_ prompt: String, session: LanguageModelSession) async -> SummarizeOutcome {
    do {
        let response = try await session.respond(to: prompt)
        return .text(response.content)
    } catch {
        if #available(iOS 27.0, macOS 27.0, visionOS 27.0, *),
           let error = error as? LanguageModelError {
            switch error {
            case .contextSizeExceeded:
                return .userMessage(
                    "This conversation is too long. Start a new session or trim history."
                )
            case .rateLimited:
                return .userMessage("The model is busy. Wait a moment and try again.")
            case .refusal:
                return .userMessage("The model declined this request. Rephrase and try again.")
            case .timeout:
                return .userMessage("The request timed out. Try a shorter prompt.")
            case .guardrailViolation:
                return .userMessage(
                    "This request hit a safety guardrail. Change the content and retry."
                )
            case .unsupportedCapability, .unsupportedTranscriptContent,
                 .unsupportedGenerationGuide, .unsupportedLanguageOrLocale:
                return .userMessage(error.localizedDescription)
            @unknown default:
                return .userMessage(error.localizedDescription)
            }
        } else if let error = error as? LanguageModelSession.GenerationError {
            return .userMessage(error.localizedDescription)
        } else {
            return .userMessage("Generation failed. Try again.")
        }
    }
}

// MARK: - Generation options (session-generation-options)

@Generable
public enum TripTag {
    case foodie, outdoors, museums
}

public func classifyTrip(notes: String) async throws -> TripTag {
    let session = LanguageModelSession(
        instructions: "Pick the single best trip tag."
    )
    let options: GenerationOptions
    if #available(iOS 27.0, macOS 27.0, visionOS 27.0, *) {
        options = GenerationOptions(
            samplingMode: .greedy,
            temperature: 0,
            maximumResponseTokens: 64
        )
    } else {
        options = GenerationOptions(
            sampling: .greedy,
            temperature: 0,
            maximumResponseTokens: 64
        )
    }
    return try await session.respond(
        to: notes,
        generating: TripTag.self,
        options: options
    ).content
}

// MARK: - Context window (prompt-manage-context-window)

public enum ContextBudgetError: Error {
    case promptTooLarge(Int, limit: Int)
}

public func newContextualSession(with originalSession: LanguageModelSession) -> LanguageModelSession {
    let allEntries = originalSession.transcript
    let condensedEntries = [allEntries.first, allEntries.last].compactMap { $0 }
    let condensedTranscript = Transcript(entries: condensedEntries)
    let newSession = LanguageModelSession(transcript: condensedTranscript)
    newSession.prewarm()
    return newSession
}

public func respondWithinBudget(
    model: SystemLanguageModel,
    session: inout LanguageModelSession,
    prompt: String
) async throws -> String {
    let contextLimit = model.contextSize
    if #available(iOS 26.4, macOS 26.4, visionOS 26.4, *) {
        let promptTokens = try await model.tokenCount(for: prompt)
        if promptTokens >= contextLimit {
            throw ContextBudgetError.promptTooLarge(promptTokens, limit: contextLimit)
        }
    }
    if #available(iOS 27.0, macOS 27.0, visionOS 27.0, *) {
        session.transcriptErrorHandlingPolicy = .revertTranscript
    }
    do {
        return try await session.respond(to: prompt).content
    } catch {
        if #available(iOS 27.0, macOS 27.0, visionOS 27.0, *),
           case LanguageModelError.contextSizeExceeded = error {
            session = newContextualSession(with: session)
            return try await session.respond(to: prompt).content
        }
        throw error
    }
}

// MARK: - Tools (tool-sendable-protocol)

public struct POI: Sendable {
    public var name: String
    public init(name: String) { self.name = name }
}

public protocol POIDatabase: Sendable {
    func nearby(category: String) async throws -> [POI]
}

public struct InMemoryPOIDatabase: POIDatabase {
    public init() {}
    public func nearby(category: String) async throws -> [POI] {
        [POI(name: "Sample \(category)")]
    }
}

public struct FindPOITool: Tool {
    public let name = "findPointsOfInterest"
    public let description = "Look up places in the app database by category."

    @Generable
    public struct Arguments {
        @Guide(description: "Category such as museum or cafe")
        public var category: String
    }

    private let database: any POIDatabase

    public init(database: any POIDatabase) {
        self.database = database
    }

    public func call(arguments: Arguments) async throws -> String {
        let places = try await database.nearby(category: arguments.category)
        return places.map(\.name).joined(separator: ", ")
    }
}

public func makePOISession() -> LanguageModelSession {
    let tool = FindPOITool(database: InMemoryPOIDatabase())
    return LanguageModelSession(
        tools: [tool],
        instructions: "When you need real venues, call findPointsOfInterest."
    )
}

// MARK: - Generable report (generable-guide-budget)

@Generable
public struct Report {
    @Guide(description: "Brief chain of thought before the score")
    public var reasoningSteps: String

    @Guide(description: "Integer score from 1 to 5", .range(1...5))
    public var score: Int
}

public func scoreTripNotes(_ notes: String) async throws -> Report {
    let session = LanguageModelSession(
        instructions: "Score trip notes. Follow the example shape exactly."
    )
    let prompt = """
        Example:
        reasoningSteps: Short walkability notes.
        score: 4

        Notes:
        \(notes)
        """
    session.prewarm()
    return try await session.respond(
        to: prompt,
        generating: Report.self,
        includeSchemaInPrompt: false
    ).content
}

// MARK: - Typed itinerary (generable-typed-respond)

@Generable
public struct Itinerary {
    @Guide(description: "Short trip title")
    public var title: String

    @Guide(description: "Day-by-day themes", .count(1...7))
    public var days: [DayPlan]
}

@Generable
public struct DayPlan {
    public var dayNumber: Int
    public var theme: String
}

public func loadItinerary(session: LanguageModelSession, prompt: String) async throws -> Itinerary {
    try await session.respond(to: prompt, generating: Itinerary.self).content
}

// MARK: - Content tagging (recipe-content-tagging-no-adapters)

@Generable
public struct ContentTaggingResult {
    @Guide(description: "Short topic tags for the note")
    public var topics: [String]

    @Guide(description: "Dominant sentiment")
    public var sentiment: String
}

public enum TagError: Error {
    case modelUnavailable
}

public func tagNote(_ text: String) async throws -> ContentTaggingResult {
    let general = SystemLanguageModel.default
    guard general.availability == .available else {
        throw TagError.modelUnavailable
    }
    let model = SystemLanguageModel(useCase: .contentTagging)
    let session = LanguageModelSession(
        model: model,
        instructions: "Tag topics and sentiment. Do not invent facts."
    )
    return try await session.respond(
        to: text,
        generating: ContentTaggingResult.self
    ).content
}
