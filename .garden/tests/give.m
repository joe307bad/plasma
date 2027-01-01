// Gives a Mac window what is on the clipboard called $PLASMA_CLIPBOARD, for files.robot, when it is told with SIGUSR1:
// $GIVE is `drop`, as if it was dragged there and let go, or `paste`, as the menu's Paste does. `play` presses play in the
// page's video. The pointer, the keyboard and the clipboard everybody uses stay as they are for whoever works here.
#import <AppKit/AppKit.h>

// What AppKit tells a window about something dragged over it, as far as it is asked here.
@interface Dragged : NSObject
@property NSPasteboard *draggingPasteboard;
@end
@implementation Dragged
@end

static NSView *find(NSView *v, Class c) {
    if ([v isKindOfClass:c]) return v;
    for (NSView *s in v.subviews) { NSView *f = find(s, c); if (f) return f; }
    return nil;
}

static void give(void) {
    NSString *how = @(getenv("GIVE") ?: "");
    if ([how isEqual:@"paste"]) { fprintf(stderr, "give: paste %d\n", [NSApp sendAction:@selector(paste:) to:nil from:NSApp.mainMenu ?: (id)NSApp]); return; }
    for (NSWindow *w in NSApp.windows) {
        if (!w.toolbar) continue;
        if ([how isEqual:@"play"]) {
            id player = [find(w.contentView, NSClassFromString(@"AVPlayerView")) valueForKey:@"player"];
            [player performSelector:@selector(play)];
            fprintf(stderr, "give: play %d\n", player != nil);
            return;
        }
        Dragged *d = Dragged.new;
        d.draggingPasteboard = [NSPasteboard pasteboardWithName:@(getenv("PLASMA_CLIPBOARD") ?: "")];
        // A window hands these on to its delegate.
        id<NSDraggingDestination> to = [w respondsToSelector:@selector(performDragOperation:)] ? (id)w : (id)w.delegate;
        id<NSDraggingInfo> it = (id<NSDraggingInfo>)d;
        BOOL takes = [to respondsToSelector:@selector(draggingEntered:)] && [to draggingEntered:it] != NSDragOperationNone;
        fprintf(stderr, "give: drop %d\n", takes && [to performDragOperation:it]);
        return;
    }
}

__attribute__((constructor)) static void begin(void) {
    static dispatch_source_t told;
    signal(SIGUSR1, SIG_IGN);
    told = dispatch_source_create(DISPATCH_SOURCE_TYPE_SIGNAL, SIGUSR1, 0, dispatch_get_main_queue());
    dispatch_source_set_event_handler(told, ^{ give(); });
    dispatch_resume(told);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{ fprintf(stderr, "give: ready\n"); });
}
