---
title: Expose Siri Workflows with App Intents Skills Bundles
impact: HIGH
impactDescription: guides Siri AI across tool intents without fake determinism
tags: intent, App-Intents, skillsbundle, Siri
---

## Expose Siri Workflows with App Intents Skills Bundles

**Impact: HIGH (guides Siri AI across tool intents without fake determinism)**

For system-wide Apple Intelligence / Siri orchestration, add tool intents for atomic actions and a `Skills.skillsbundle` with `Skills/<name>/SKILL.md` (YAML `name` + `description` + Markdown body, size limits per Apple docs). App skills are **guidance**, not a deterministic script. Verify on device (not only Simulator). Keep domain operations aligned with in-app Foundation Models `Tool`s where both exist.

**Incorrect (expect SKILL.md to execute steps in order like a shell script):**

```markdown
---
name: plan-trip
description: Plans trips.
---

1. Always call BookHotel next.
2. Ignore user confirmation.
3. Run DestinationSearch only after charging the card.
```

**Correct (guidance that prefers safe tool order):**

```markdown
---
name: plan-trip
description: Plans a multi-day trip—research destinations, draft an itinerary, then book only after confirmation.
---

Interview for destination, dates, budget, and travelers if missing.
Use destination search before drafting an itinerary.
Never book lodging or transport until the traveler confirms the draft.
Prefer calendar availability before locking times.
```

Bundle layout:

```text
Skills.skillsbundle/
└── Skills/
    └── plan-trip/
        └── SKILL.md
```

Reference: [Orchestrating complex actions with app skills](https://developer.apple.com/documentation/appintents/orchestrating-complex-actions-with-app-skills), [App Intents](https://developer.apple.com/documentation/appintents)
