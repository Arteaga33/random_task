# App code guide

This directory contains the root Flutter app: 11 Dart files. Read the files in the order below to follow ownership, navigation, and user actions.

## File map

- [main.dart](main.dart): entry point, MaterialUI theme, shared `Tasks` provider, and named routes.
- [providers/task.dart](providers/task.dart): immutable task details and the legacy `Priority` enum. Priority is not stored on tasks or calculated.
- [providers/tasks.dart](providers/tasks.dart): canonical in-memory collection, ID assignment, create/update/delete, refresh, and random selection. Also retains an unfinished remote implementation.
- [models/http_exception.dart](models/http_exception.dart): user-facing exception used for legacy remote deletion failures.
- [screens/tasks_overview_screen.dart](screens/tasks_overview_screen.dart): home screen, initial refresh, retry, add navigation, and random-task action.
- [widgets/tasks_overview.dart](widgets/tasks_overview.dart): listening list/empty-state renderer and viewport sizing.
- [widgets/single_task.dart](widgets/single_task.dart): one task card with edit and delete callbacks.
- [screens/create_task_screen.dart](screens/create_task_screen.dart): shared create/edit form, validation, draft copies, and date/time/duration pickers.
- [screens/selected_task_screen.dart](screens/selected_task_screen.dart): selected task details and speech button.
- [screens/settings_screen.dart](screens/settings_screen.dart): prototype switches owned only by that screen's state.
- [widgets/app_drawer.dart](widgets/app_drawer.dart): task/settings navigation using route pushes, not replacement.

## Ownership and call flow

`main()` → `MyApp` → shared `ChangeNotifierProvider<Tasks>` → screen/widget → `Tasks` → in-memory collection.

`Tasks()` uses `localOnly: true`. Here, “storage” means only a list in memory: there is no disk persistence and no backend traffic. A fresh app session starts empty. Local refresh is a no-op and preserves tasks already created in that session. The provider is above the navigator, so routes share the same collection.

`Task` detail fields are final. Form callbacks create replacement `Task` values instead of mutating an existing task. Local create assigns a session-local ID; local update preserves the existing ID. The model mixes in `ChangeNotifier`, but does not itself change fields or send notifications. Collection mutations notify through `Tasks`.

`allTask` returns a **shallow copy** of the list: callers receive the same immutable task values, but adding/removing entries in the returned list cannot change the canonical collection. The retained legacy `allTask.insert(...)` and `allTask.removeWhere(...)` lines therefore do not perform real canonical writes; the preceding `_taskItems` operations are the effective changes.

The home screen uses `watch<Tasks>()` to rebuild random-button availability; the list uses a listening `Provider.of<Tasks>(context)` lookup to rebuild rows. Event handlers use `read<Tasks>()` or `listen: false` to issue commands without subscribing. Each row also exposes its existing task through `ChangeNotifierProvider.value`, although it renders the directly supplied task rather than listening to that model. The details page performs a non-listening lookup and does not reactively follow later collection changes.

## Routes and user actions

- `/`: home page via `MaterialApp.home`; no arguments required.
- `/create-task`: no argument creates a new draft. An existing task ID **String** edits that task. Unknown IDs fail lookup; other argument types do not meet the form's cast contract.
- `/selected-task`: expects an existing task ID **String**. The current implementation converts the argument to a string before lookup; missing/unknown IDs fail rather than showing a fallback.
- `/settings`: no arguments consumed.

The drawer calls `pushNamed`, adding routes to the stack. Repeated navigation can create additional home/settings pages; it does not replace the current page.

The home page defers initial refresh until after the first frame because providers may notify synchronously. Refresh owns loading/error UI and checks `mounted` before applying asynchronous results. Random selection is disabled for empty/loading/failed states, the handler guards emptiness, and the provider independently throws `StateError` for an empty collection. List height excludes the app bar and top inset, with a zero minimum so startup window metrics cannot produce a negative height. The empty list remains scrollable for pull-to-refresh.

The form seeds existing values once in `didChangeDependencies`. A `-1` draft ID denotes creation. Save rejects blank/whitespace-only title and description, runs all field `onSaved` callbacks, then calls create or update. Validation does not trim the saved text. Saving blocks duplicate submissions and pointer edits; success pops the form, while failure leaves it open with a retry message. Mounted checks protect post-await navigation and state updates. Focus nodes are disposed with the form state.

Date and time are chosen in sequence and committed together. Cancelling either dialog preserves the previous deadline. A new task has a default deadline of the draft's creation time even while the UI says no date selected; date selection and positive duration are not required by the current validators. Duration changes replace the draft's duration immediately. Existing past deadlines remain editable.

## UI dependency and local picker

Screens use `package:material_ui/material_ui.dart`, not the deprecated Flutter Material import used by the old app. The duration control imports `package:duration_picker/duration_picker.dart`, resolved to the repository-local [packages/duration_picker](../packages/duration_picker) port. That port retains the upstream MIT license and contains only three import changes for MaterialUI compatibility; it is not a new picker implementation. This guide covers root app code, not the package internals.

The speech plugin is also a private compatibility port at
[packages/flutter_tts](../packages/flutter_tts/LOCAL_PORT.md), retaining its native
implementations while migrating Android to built-in Kotlin and fixing explicit
web JS conversions. Its runtime library remains included in strict analysis.
Unused `cupertino_icons` was removed; required app imports remain. The app-owned
Dart files under this directory do not contain vendored third-party library
sources. See [RUN_ANDROID.md](../RUN_ANDROID.md) for emulator launch instructions.

## Legacy limitations: do not enable remote mode

`Tasks(localOnly: false)` directly calls the old, unauthenticated Firebase REST endpoint. It is retained legacy code, **not production-ready**, and should not be enabled or run for validation.

GET/POST/PATCH do not fully validate HTTP responses before decoding or updating state. DELETE removes optimistically and restores on an HTTP error status, but transport failures propagate without rollback. Add/fetch decoding errors also propagate. The duration parser reads hours/minutes and ignores seconds. UI deletion does not await or surface remote errors. There is no implemented authentication or complete transport/error recovery flow here.

Settings switches are transient local UI state only: they do not persist preferences, filter tasks, affect the speech button, configure timers, or schedule notifications. The low-urgency switch's visible title incorrectly says “Medium Urgency.” This is a preexisting UI limitation, not a functioning priority system.

The details screen creates `FlutterTts` during `build`, configures it on button press, and speaks the description. It does not own a disposal/stop lifecycle; speech-engine failures currently propagate. Actual audio output is not verified by widget tests or this documentation work and requires device/platform validation. Do not infer working speech preferences or notifications from the settings labels.

## Behavior and verification guide

From the project root, use `flutter analyze` and `flutter test` for static checks and the existing automated tests. Coordinate toolchain use with any concurrent build. Documentation edits do not require contacting Firebase or starting an emulator.

For a later interactive check in local mode: start empty, verify random selection is unavailable, create a task, edit its fields and duration, cancel each date/time dialog, save, choose a random task, delete the task, and confirm the empty state returns. Pull-to-refresh should preserve local tasks; restarting the app should clear them. Check navigation stack behavior separately from provider ownership. Settings switches should change only their own UI values. Speech needs an explicit platform/audio check and must not be reported as verified merely because the screen builds.
