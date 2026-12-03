---
title: Require Private Cloud Compute Entitlement Before PCC
impact: CRITICAL
impactDescription: avoids fatal first prompts and quota failures on PCC models
tags: session, PCC, entitlement, PrivateCloudCompute, iOS26
---

## Require Private Cloud Compute Entitlement Before PCC

**Impact: CRITICAL (avoids fatal first prompts and quota failures on PCC models)**

Private Cloud Compute (`PrivateCloudComputeLanguageModel`) requires the `com.apple.developer.private-cloud-compute` entitlement. Creating a PCC model without the entitlement may only log a warning; the **first prompt** can **fatal**. Availability is not permission. After entitlement, check `availability` and `quotaUsage.isLimitReached` before prompting. Default to on-device `SystemLanguageModel`; escalate to PCC only when entitled, available, and under quota.

**Incorrect (prompt PCC without entitlement or quota check):**

```swift
import FoundationModels

let cloud = PrivateCloudComputeLanguageModel()
let session = LanguageModelSession(model: cloud, instructions: "Research deeply.")
let response = try await session.respond(to: longPrompt) // may fatal without entitlement
```

**Correct (prefer on-device; PCC only when entitled, available, and under quota):**

```swift
import FoundationModels

enum SessionChoice {
    case onDevice(LanguageModelSession)
    case privateCloud(LanguageModelSession)
    case unavailable(String)
}

func makeSession(preferCloud: Bool, hasPCCEntitlement: Bool) -> SessionChoice {
    if preferCloud, hasPCCEntitlement {
        let cloud = PrivateCloudComputeLanguageModel()
        switch cloud.availability {
        case .available:
            if cloud.quotaUsage.isLimitReached {
                return .unavailable("Private Cloud Compute daily quota is exhausted. Try again after reset.")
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
```

Escape hatch: if the feature cannot run without PCC and entitlement or quota is missing, disable the feature in UI rather than calling PCC APIs.

Reference: [Detecting available Apple Foundation Models](https://developer.apple.com/documentation/foundationmodels/detecting-available-apple-foundation-models), [Foundation Models framework](https://developer.apple.com/foundation-models-framework/)
