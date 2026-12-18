# Local duration picker compatibility port

Upstream: `duration_picker` 2.0.0, by Julian Steenbakker and its contributors.
Source: https://pub.dev/packages/duration_picker/versions/2.0.0
Repository: https://github.com/juliansteenbakker/duration_picker
License: upstream MIT license reproduced in `LICENSE`.

The files under `lib/` are the published 2.0.0 source with only the Material
imports changed from `package:flutter/material.dart` to
`package:material_ui/material_ui.dart` wherever used. No dial behavior or public
API changed.
This prevents old/new Material theme and localization types from being mixed.

The package manifest adds `material_ui` and marks this port private. Nothing in
the shared pub cache or installed Flutter SDK was patched. The app uses this
copy through a path dependency. App/widget tests exercise it, including saving
a changed duration under the migrated Material UI widget tree.

When upstream supports `material_ui`, replace the path dependency with a
compatible hosted release, rerun strict analysis and tests, then remove this
local copy. Do not silently overwrite it during an upstream refresh: compare
source changes and retain the applicable copyright/license notices.
