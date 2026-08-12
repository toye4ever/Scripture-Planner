# Scripture Planner MVP 0.2.2

A cross-platform Flutter Bible-plan builder for Android and Windows.

## Included in this milestone

- 16 editable common Bible plans.
- Fully custom passage lists from typing, pasting, TXT, CSV, or JSON imports.
- Start date, **end date**, selected weekdays, and reminder time.
- Automatic balancing of chapters across every eligible date before the deadline.
- A local plan assistant that can:
  - remove verse ranges and keep chapter references only;
  - change the end date from a written instruction;
  - change reading weekdays;
  - add Bible references.
- Full plan editing after creation.
- **Catch me up** redistribution that keeps completed readings and spreads unfinished material from today through the existing end date.
- A default Bible version for each plan plus a separate version override for every scheduled reading.
- A small install/download control beside an unavailable version in the reader.
- Direct KJV offline-package download and conversion from eBible.org.
- Protected NLT API access through the included Supabase Edge Function.
- Device text-to-speech with playback speed and selection from installed English voices.
- Crash-safe Windows narration that runs in an isolated System.Speech process; stopping audio cannot terminate the app.
- Local plan, completion, version-choice, and installation-state persistence.

## Windows setup or update

Install the latest stable Flutter SDK, Android Studio, and Visual Studio with **Desktop development with C++**. Open PowerShell in this folder and run:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\setup_windows.ps1
```

For an existing generated project, you can normally update with:

```powershell
flutter clean
flutter pub get
flutter analyze
flutter test
flutter run -d windows
```

The setup script also adds Android internet access for Bible-version downloads and the Android text-to-speech service query.

## Run on Android

```powershell
flutter devices
flutter run -d YOUR_DEVICE_ID
```

## Bible-version installation

### KJV

KJV is displayed with a download icon until its complete offline package is installed. The app downloads the official eBible.org VPL archive, converts the canonical 66 books to local JSON, and saves it in the application-support directory. The small bundled KJV sample is only a development fallback.

### NLT

The full NLT text is not bundled or offered as a public offline download. Configure the protected API first using `docs/NLT_SETUP.md`. After that, enabling NLT makes it available on demand. Offline caching must follow the permissions in the final license.

Run with the public Supabase configuration:

```powershell
flutter run -d windows `
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co `
  --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

## Plan assistant examples

```text
Only include the chapters of the Bible.
Change the end date to August 30, 2026.
Read on Monday, Wednesday, and Friday.
Add Romans 8.
```

The MVP assistant is intentionally local and deterministic. It does not send plan text to an external AI provider. A model-backed assistant can be added later behind an approval and validation layer.

## Voice behavior

Bible versions and narration voices are separate installations:

- Scripture Planner manages Bible text packages and licensed text access.
- Android and Windows manage text-to-speech voice packs.
- The reader lists the English voices the operating system reports as installed.
- Some Android voices may require a network connection; these display a cloud icon.

## Current boundaries

- Native scheduled reminder delivery is not implemented yet; the selected time is stored.
- Audio works from the reader, but Android foreground audio, lock-screen media controls, and saved playback position are later milestones.
- Plan data still uses `SharedPreferencesAsync`; a production release should migrate it to Drift/SQLite.
- The KJV download requires internet for the initial installation.
- NLT access, display, attribution, caching, and commercial use remain subject to Tyndale's current terms and written permissions.

See `PROJECT_STATUS.md` for a precise implementation checklist.


## Windows Stop-audio fix

Version 0.2.2 does not call the `flutter_tts` Windows `stop()` implementation. Windows narration runs in a separate PowerShell/System.Speech process, and the Stop button terminates only that process. Android continues to use the native `flutter_tts` implementation.
