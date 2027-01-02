# A second app, ready for the App Store

Sparebook, in `examples/sparebook`: a notebook of what the things at home take, when each was last changed, when it is due
again and what to buy. It needs no network, no account and no server, and is a finished app for a Mac, an iPhone and an iPad.

- **AC-1, AC-4**: the app, and its tests in `.garden/tests/sparebook.robot`: what somebody does with it on a Mac and an iPhone.
- **AC-3**: `python3 .garden/tests/day.py start` begins a day of it, and `check` says how it went. The test fails until 24 hours
  are over at a commit whose app is the one that ran.
  Two runs of 1 January 2027 ended early, and neither by a fault: 10:17 to 18:47:38, and 19:39:52 to 23:02:03. Each time the
  system log has a click in the app's window and then a normal exit, with no crash report: its window was closed by hand.
  Their records are kept in `target/day-until-20270101-192652` and `target/day-until-20270101-230459`. A third began at
  23:05:03, and its window stays open. `day.py` now says in its record when a click closed the window.
- **AC-2** stays open until Apple has said yes. What review asks for is in `examples/sparebook/store`, with a list of what Joe has
  to do. Nothing is registered, uploaded or sent.

Found on the way, in Plasma, and fixed here: an app couldn't ask what day it is; the Mac bundle always had an exception in its
sandbox that review may refuse; a build for TestFlight could never go to the store; an iPhone app couldn't draw a page again
that is open under another tab; a screen's `follow` kept a processor busy while a test measured.
A menu that left no room for its name at the largest text is a ticket of its own, ts6r7.
