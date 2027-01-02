// Does to the app, 5 seconds after it began, what somebody else would: LATER=dark turns it dark, and LATER=scroll moves its long
// list by half a row, with no event for the app.
#import <AppKit/AppKit.h>

static NSTableView *longest(NSView *v) {
    if ([v isKindOfClass:NSTableView.class] && ((NSTableView *)v).numberOfRows > 1000) return (NSTableView *)v;
    for (NSView *in in v.subviews) { NSTableView *t = longest(in); if (t) return t; }
    return nil;
}

__attribute__((constructor)) static void begin(void) {
    BOOL dark = [NSProcessInfo.processInfo.environment[@"LATER"] isEqual:@"dark"];
    CFRunLoopTimerRef t = CFRunLoopTimerCreateWithHandler(NULL, CFAbsoluteTimeGetCurrent() + 5, 0, 0, 0, ^(CFRunLoopTimerRef x) {
        if (dark) { NSApp.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua]; return; }
        for (NSWindow *w in NSApp.windows) {
            NSTableView *l = longest(w.contentView);
            NSClipView *c = l.enclosingScrollView.contentView;
            if (c) [c scrollToPoint:NSMakePoint(c.bounds.origin.x, c.bounds.origin.y + [l rectOfRow:0].size.height / 2)];
        }
    });
    CFRunLoopAddTimer(CFRunLoopGetMain(), t, kCFRunLoopCommonModes);
}
