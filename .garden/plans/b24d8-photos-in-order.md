# Photos picked together arrive in the order they were picked

- The system's picker is asked for an ordered selection, so it numbers what is picked and gives it in that order.
- The files are still copied side by side, so a slow one from iCloud doesn't hold up the rest. Each has its place in the list from the start, whichever is there first.
- The app is told once, when the last one has come or failed. One that can't be copied is left out, and the others stay in their order.
- Nothing changes for an app's code: `choose_files` is called as before.

Files, the other picker, gives what was chosen all at once, and has no order of its own to keep.
