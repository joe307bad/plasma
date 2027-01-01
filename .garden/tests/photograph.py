"""Photographs the windows of a process, sheets and alerts over the window they belong to, wherever
they are on screen, or only the window with a number: usage: photograph.py PID OUT.png [NUMBER]"""
import sys
from Foundation import NSURL
import Quartz as Q

pid, out = int(sys.argv[1]), sys.argv[2]
windows = [w for w in Q.CGWindowListCopyWindowInfo(Q.kCGWindowListOptionOnScreenOnly, Q.kCGNullWindowID)
           if w["kCGWindowOwnerPID"] == pid and (w["kCGWindowLayer"] == 0 if len(sys.argv) < 4 else w["kCGWindowNumber"] == int(sys.argv[3]))]
if not windows:
    sys.exit(f"process {pid} has no window on screen")
area = Q.CGRectNull
for w in windows:
    b = w["kCGWindowBounds"]
    area = Q.CGRectUnion(area, Q.CGRectMake(b["X"], b["Y"], b["Width"], b["Height"]))
image = Q.CGWindowListCreateImageFromArray(area, [w["kCGWindowNumber"] for w in windows], Q.kCGWindowImageBoundsIgnoreFraming)
if image is None:
    sys.exit("the windows can't be photographed: allow Screen Recording for this terminal")
to = Q.CGImageDestinationCreateWithURL(NSURL.fileURLWithPath_(out), "public.png", 1, None)
Q.CGImageDestinationAddImage(to, image, None)
sys.exit(0 if Q.CGImageDestinationFinalize(to) else "the picture couldn't be written")
