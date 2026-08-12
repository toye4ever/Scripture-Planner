# Next implementation milestones

## Milestone 3: production plan assistant

- Add an assistant change preview with Accept, Reject, and Undo.
- Support remove, reorder, replace, and “keep only these books” instructions.
- Add a model-backed assistant through a protected server endpoint.
- Validate every model-proposed reference and date before applying it.
- Never allow the assistant to silently discard invalid imported lines.

## Milestone 4: notifications

- Schedule Android reminders on selected weekdays and times.
- Add Windows toast notifications.
- Add a second reminder only when a reading remains incomplete.
- Recalculate reminders after edit and Catch me up.
- Handle timezone and daylight-saving changes.

## Milestone 5: background listening

- Add an Android foreground media service and lock-screen controls.
- Add chapter queueing, pause/resume position, sleep timer, and completion tracking.
- Highlight the currently spoken verse.
- Add Windows media-session integration where supported.

## Milestone 6: versions and audio

- Add resumable Bible-package downloads with progress and checksum verification.
- Add uninstall and storage-size controls.
- Add licensed translations only through provider-approved packaging or APIs.
- Store voice preference by device because available voice IDs differ between Android and Windows.
- Add professional narration only through separately licensed audio sources.

## Milestone 7: sync and production storage

- Replace prototype SharedPreferences plan storage with Drift/SQLite.
- Add optional Supabase authentication and encrypted sync.
- Sync plans, assignments, progress, notes, and bookmarks.
- Keep guest mode fully local.
- Add conflict resolution for offline changes from two devices.
