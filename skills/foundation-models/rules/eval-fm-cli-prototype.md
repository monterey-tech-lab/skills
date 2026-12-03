---
title: Prototype Prompts with the fm CLI on macOS 27
impact: MEDIUM
impactDescription: iterates on prompts without rebuilding the app
tags: eval, fm, CLI, macOS27
---

## Prototype Prompts with the fm CLI on macOS 27

**Impact: MEDIUM (iterates on prompts without rebuilding the app)**

macOS 27 includes the `fm` CLI (`fm respond`, `fm chat`, schema helpers). Prototype prompts and schemas on the Mac, then lock winners into `LanguageModelSession` instructions / Generable types / Evaluations. Default is on-device; PCC via documented model flags when entitled. Do not treat `fm` as a substitute for in-app availability UI on iPhone. Confirm flags with `fm --help` for your OS build—there is no documented `sudo fm license` prerequisite in Apple’s WWDC26 fm session.

**Incorrect (only tune prompts inside App Store builds):**

```text
Change instructions → archive → TestFlight → notice bad summaries → repeat.
Never used fm respond / fm chat on the Mac.
```

**Correct (CLI then app):**

```bash
# macOS 27 — confirm flags with `fm --help` for your OS build
fm respond "Summarize these trip notes in three bullets: ..."
fm chat
# Optionally: structured schema helpers documented under fm schema
```

Then copy the winning instruction text into `LanguageModelSession(instructions:)` and cover it with Evaluations (`eval-before-ship`).

Reference: [WWDC26 fm CLI and Python SDK](https://developer.apple.com/videos/play/wwdc2026/334/), [Foundation Models framework](https://developer.apple.com/foundation-models-framework/)
