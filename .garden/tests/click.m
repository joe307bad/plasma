// Clicks one of the views in a Mac window's toolbar, for tests. Loaded into the tour, it waits for SIGUSR1, then puts
// a click on view $CLICK_VIEW, counted from 0, in the app's own queue. AppKit hears a real click, while the pointer
// and the screen stay as they are for whoever works here. It says what the window's title is, each time it changes.
#import <AppKit/AppKit.h>

static NSSegmentedControl *switchIn(NSView *v, NSView *page) {
    if (v == page) return nil; // a page can have segmented controls of its own
    if ([v isKindOfClass:NSSegmentedControl.class]) return (NSSegmentedControl *)v;
    for (NSView *s in v.subviews) { NSSegmentedControl *c = switchIn(s, page); if (c) return c; }
    return nil;
}

static NSWindow *window(void) {
    for (NSWindow *w in NSApp.windows) if (w.toolbar) return w;
    return nil;
}

static void click(void) {
    int place = atoi(getenv("CLICK_VIEW") ?: "0");
    NSWindow *w = window();
    NSSegmentedControl *c = w ? switchIn(w.contentView.superview, w.contentView) : nil;
    if (place >= c.segmentCount) { fprintf(stderr, "click: no such view\n"); return; }
    NSPoint at = [c convertPoint:NSMakePoint(NSWidth(c.bounds) * (place + 0.5) / c.segmentCount, NSMidY(c.bounds)) toView:nil];
    for (NSEventType t = NSEventTypeLeftMouseDown; t <= NSEventTypeLeftMouseUp; t++)
        [NSApp postEvent:[NSEvent mouseEventWithType:t location:at modifierFlags:0 timestamp:NSProcessInfo.processInfo.systemUptime
                                         windowNumber:w.windowNumber context:nil eventNumber:0 clickCount:1 pressure:t == NSEventTypeLeftMouseDown] atStart:NO];
    fprintf(stderr, "click: view %d of %ld\n", place, (long)c.segmentCount);
}

__attribute__((constructor)) static void begin(void) {
    static dispatch_source_t told, watch;
    static NSString *was;
    signal(SIGUSR1, SIG_IGN);
    told = dispatch_source_create(DISPATCH_SOURCE_TYPE_SIGNAL, SIGUSR1, 0, dispatch_get_main_queue());
    dispatch_source_set_event_handler(told, ^{ click(); });
    dispatch_resume(told);
    watch = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
    dispatch_source_set_timer(watch, DISPATCH_TIME_NOW, NSEC_PER_SEC / 10, 0);
    dispatch_source_set_event_handler(watch, ^{
        NSString *now = window().title;
        if (now && ![now isEqualToString:was]) { was = [now copy]; fprintf(stderr, "title: %s\n", now.UTF8String); }
    });
    dispatch_resume(watch);
}
