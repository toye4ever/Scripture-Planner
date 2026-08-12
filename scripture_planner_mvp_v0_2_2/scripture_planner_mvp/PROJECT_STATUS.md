# Project status — MVP 0.2

## Implemented in the shared Flutter source

- Responsive Android and Windows interface
- 16 editable built-in plan templates
- Custom pasted references and TXT/CSV/JSON imports
- Validation for all 66 canonical Bible books
- Start date plus deadline-based end-date scheduling
- Editable reading weekdays and reminder time
- Even distribution across eligible dates through the deadline
- Local plan assistant for chapter-only cleanup, end-date changes, weekday changes, and adding references
- Complete plan editing after creation
- Catch-up redistribution of all unfinished readings
- Preservation of compatible completed chapters when a plan is edited
- Default plan translation plus per-reading translation overrides
- Translation install indicators in the reader and Settings
- Direct downloadable KJV offline installation from the official eBible VPL archive
- Protected NLT access through a Supabase Edge Function
- English device-voice enumeration, voice selection, playback rate, speak, and stop
- Local persistence for plans, completion, translation overrides, and enabled versions
- Parser, assistant, and deadline-scheduler tests

## Important licensing and installation behavior

- KJV is treated as a downloadable offline package. The bundled JSON is only a small fallback sample.
- NLT is treated as licensed online access in this milestone. It cannot be represented as a freely downloadable full offline package without suitable rights.
- Voice packs are installed and maintained by Android or Windows, not by the Bible-version installer.

## Requires local Flutter validation

This generation environment does not contain Flutter or Dart. Run the following locally after extracting the project:

```powershell
flutter clean
flutter pub get
flutter analyze
flutter test
```

## Deliberately deferred

- Model-backed natural-language assistant with authenticated server calls
- Undo history and assistant change previews
- Native Android and Windows reminder scheduling
- Android foreground media service and lock-screen controls
- Playback-position persistence and verse-level highlighting
- NLT offline caching pending explicit license terms
- Cross-device account synchronization
- Production migration from SharedPreferences to Drift/SQLite
