# FoundationModelsSkillValidation

Compile-checks self-contained **Correct** examples from `skills/foundation-models/rules`.

## Requirements

- macOS with **Xcode 26+** (FoundationModels framework)
- Apple Intelligence / on-device model optional for `swift test` construction tests; generation calls are not required to pass CI

## Commands

```bash
cd validation/FoundationModelsSkillValidation
swift build
swift test
```

If the local SDK cannot import `FoundationModels`, skip this package and rely on CI / a machine with Xcode 26+.
