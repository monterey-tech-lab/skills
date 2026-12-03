---
title: Attach Images Only When Vision Capability Is Available
impact: HIGH
impactDescription: avoids unsupportedCapability failures when prompting with images on OS 27+
tags: stream, Attachment, vision, multimodal, iOS27
---

## Attach Images Only When Vision Capability Is Available

**Impact: HIGH (avoids unsupportedCapability failures when prompting with images on OS 27+)**

On OS 27+, insert an `Attachment` (file URL, `UIImage`/`NSImage`, `CGImage`, and related image types) into a `Prompt` for image understanding. Before sending images, confirm the model reports vision capability (for example via `capabilities` containing `.vision`—verify the exact API on your SDK). On OS 26, do not invent image prompt APIs.

**Incorrect (attach an image without a capability check):**

```swift
import FoundationModels

func describePhoto(imageURL: URL, session: LanguageModelSession) async throws -> String {
    let prompt = Prompt {
        "Describe this travel photo in one sentence."
        Attachment(imageURL)
    }
    return try await session.respond(to: prompt).content
}
```

**Correct (gate on OS 27+ vision capability):**

```swift
import FoundationModels

enum PhotoDescribeError: Error {
    case visionUnavailable
}

@available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
func describePhoto(imageURL: URL) async throws -> String {
    let model = SystemLanguageModel.default
    guard model.availability == .available else {
        throw PhotoDescribeError.visionUnavailable
    }
    guard model.capabilities.contains(.vision) else {
        throw PhotoDescribeError.visionUnavailable
    }
    let session = LanguageModelSession(
        instructions: "Describe travel photos briefly and factually."
    )
    let prompt = Prompt {
        "Describe this travel photo in one sentence."
        Attachment(imageURL)
    }
    return try await session.respond(to: prompt).content
}
```

Larger images cost more tokens and latency—prefer reasonably sized assets. Prefer documented Vision tools (OCR / barcode) when the task is extractive rather than open-ended description. Confirm `Attachment` initializers and `capabilities` members against current docs.

Reference: [WWDC26 What’s new in the Foundation Models framework](https://developer.apple.com/videos/play/wwdc2026/241/), [Foundation Models framework](https://developer.apple.com/foundation-models-framework/)
