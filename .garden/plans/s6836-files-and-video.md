# People can give an app files, and play videos on an iPhone

- Mac: `choose_files` opens the system's panel, and an app that passes `files` to `run` hears of what is dropped or pasted.
- iPhone: `choose_files` opens the system's picker for Photos or Files, `ask_which` asks which, `say` says what has to be read.
- iPhone: a `Video` is a button that plays it in the system's own player.
- The tour has a place, Files, that uses all of it.
- Every app that depends on Plasma has to allow the new callbacks. The lists in the README, the docs and `tools/fetched.sh` have them.

Proved by `.garden/tests/files.robot`. On an iPhone the real pickers open, and a helper in the app gives their answer. On a Mac
the panel would take the screen, so the test names what would be chosen there.
