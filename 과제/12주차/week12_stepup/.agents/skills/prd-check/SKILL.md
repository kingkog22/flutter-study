---
name: prd-check
description: >-
  Use this skill before and after implementing features in StepUp to verify scope,
  constraints, and requirement alignment against docs/PRD.md and existing code.
---

# PRD Check

## Steps

1. Read `docs/PRD.md`, `docs/development-log.md`, and `GEMINI.md` to confirm:
   - Target requirement ID (e.g., `M01`~`M09`, `FR01`~`FR13`) and current week's minimal scope.
   - Constraints: `StatefulWidget` + `setState`, in-memory state only, no new packages in `pubspec.yaml`, no unrequested features or design changes.
2. Inspect `lib/main.dart` and `test/widget_test.dart` to confirm existing features, keys, and UI patterns remain intact.
3. Verify the implementation covers normal, boundary, and repeated behaviors without breaking existing `AC01`~`AC12` or `SC01`~`SC03`.
4. Run `flutter analyze`, `dart analyze`, and `flutter test`, and record actual outputs including any failures or skipped checks in `IMPLEMENTATION.md`.
