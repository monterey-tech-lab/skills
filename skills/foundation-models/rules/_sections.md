# Sections

This file defines all sections, their ordering, impact levels, and descriptions.
The section ID (in parentheses) is the filename prefix used to group rules.

---

## 1. Availability and Session Setup (session)

**Impact:** CRITICAL  
**Description:** Gate on model availability, keep one in-flight generation, separate instructions from prompts, and treat Private Cloud Compute entitlements as hard requirements.

## 2. Prompting On-Device Models (prompt)

**Impact:** HIGH  
**Description:** Write short, single-task prompts sized for smaller on-device models; put role and constraints in instructions.

## 3. Guided Generation (generable)

**Impact:** CRITICAL  
**Description:** Prefer `@Generable` / `@Guide` typed outputs over free-text JSON parsing; manage schema and guide budget.

## 4. Tool Calling (tool)

**Impact:** CRITICAL  
**Description:** Implement `Tool` as Sendable with `@Generable` arguments; keep side effects behind app authority, not model whim.

## 5. Streaming and UI (stream)

**Impact:** CRITICAL  
**Description:** Consume `streamResponse` as `PartiallyGenerated` snapshots in SwiftUI, not token-delta chat UI.

## 6. Real Product Recipes (recipe)

**Impact:** HIGH  
**Description:** Match tasks to on-device strengths (summarize, extract, classify, structured content) and follow the availability → Generable → stream → tool pattern.

## 7. Dynamic Profiles and Skills API (dynamic)

**Impact:** HIGH  
**Description:** Swap instructions and tools mid-session with Dynamic Profiles on OS 27+; disambiguate App Intents skills, coding Agent Skills, and utilities skills APIs.

## 8. App Intents System Skills (intent)

**Impact:** HIGH  
**Description:** Expose multi-step Siri / Apple Intelligence workflows via `Skills.skillsbundle` and tool intents without treating skills as deterministic scripts.

## 9. Evaluation and Tooling (eval)

**Impact:** HIGH  
**Description:** Prototype with the `fm` CLI and validate prompts, profiles, and tool calling with the Evaluations framework before shipping OS 27+ features.
