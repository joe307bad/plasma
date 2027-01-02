# Undo takes back one step at a time, also on a busy Mac

AppKit puts everything that changes in one turn of its run loop into one step of undo. So before each tool and each Undo, Plasma lets the step before it close. It gave AppKit three passes of the run loop for that, whatever happened in them. On a busy Mac other things may be in line first.

Now it goes on until the step is closed, and gives up after half a second if something else holds one open.

The loss itself couldn't be repeated: 240 pairs of Undo at a load of 250 to 580 were all right. This closes the one way that the code left open. `Each tool of the editor is one step to undo` proves that the steps are still one each.
