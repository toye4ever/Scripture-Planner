# Patch notes — 0.2.0

- Replaced reading-session count with an editable end date.
- Added deadline-aware schedule generation.
- Added full plan editing and compatible completion preservation.
- Added Catch me up redistribution.
- Added local instruction-based plan assistant.
- Added chapter-only normalization for verse-range imports.
- Added default and per-reading Bible versions.
- Added Bible-version install status and download controls.
- Added direct KJV offline installer.
- Added NLT licensed-access enablement behavior.
- Added installed-device voice selection.
- Updated tests, Android internet setup, docs, and future sync schema.

## 0.2.1 analyzer fixes

- Await the selected KJV file-loading future correctly.
- Remove the `use_null_aware_elements` collection lint in the TTS voice map.


## 0.2.2 Windows narration crash fix

- Replaced the Windows `flutter_tts.stop()` path with an isolated Windows System.Speech process.
- Stop narration now terminates only the speech process instead of risking application termination.
- Disabled Stop while narration is idle.
- Added visible narration state and recoverable error messages.
- Kept `flutter_tts` for Android and other supported mobile platforms.
