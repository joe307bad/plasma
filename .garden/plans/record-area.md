# A Mac app can record part of the screen

Garden needs it: somebody shows a bug by recording just the part of the screen where it happens.

- `record_area(file, most)` turns the pointer into a crosshair over every app and display. Somebody drags over a part, and that is recorded until `stop_recording()`. Escape or a click records nothing.
- An app that passes `records` to `run` hears how it goes, once a second, and reads it with `recording()`.
- `may_record()` says whether macOS allows it, and `ask_to_record()` opens that page of System Settings.
- A red line marks the part and takes no clicks. A Stop Recording button floats over everything. Neither is in the film.
- Apple's ScreenCaptureKit gives the pictures, without sound: at most 15 a second, and at most 1920 pixels on the longest side. It is loaded only when something is recorded.
- The film is written in pieces of two seconds, so an app that is killed loses only the last ones. It ends 8 MB before the most it may have.
- An app that was hidden, or whose window is in the Dock, stays open. Before, its next turn would have ended it.
- Every app that depends on Plasma has to allow six new callbacks. The lists in the README, the docs and `tools/fetched.sh` have them.

Proved by `.garden/tests/record.robot` with the tour's Files page. A helper in the app stands in for the pointer and for ScreenCaptureKit, so the tests take nobody's screen. They can't show what macOS's own question looks like, nor a real drag over other apps.
