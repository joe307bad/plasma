// Does what a quick person does in the pages app, for pages.robot, and says what the app has at that very moment.
// It lives in the app: AppKit hears real presses and keys, while the pointer, the keyboard and the screen stay as
// they are for whoever works here. $PAGES_DO is which of the scenes below.
#import <AppKit/AppKit.h>
#define TABLE 3055 // how high a table of 60 lines is
#define HEAD 55

static NSString *scene;
static void (^shown)(void); // once: when a page has taken another's place, before the app hears of anything else
static NSString *was;

static void say(NSString *what) { fprintf(stderr, "%s\n", what.UTF8String); }
static void later(double s, void (^what)(void)) { dispatch_after(dispatch_time(DISPATCH_TIME_NOW, s * NSEC_PER_SEC), dispatch_get_main_queue(), what); }
static NSWindow *window(void) { for (NSWindow *w in NSApp.windows) if (w.toolbar) return w; return nil; }

static NSView *find(NSView *v, BOOL (^is)(NSView *)) {
    if (is(v)) return v;
    for (NSView *s in v.subviews) { NSView *f = find(s, is); if (f) return f; }
    return nil;
}
static NSView *table(void) { return find(window().contentView, ^BOOL(NSView *v) { return !v.isHiddenOrHasHiddenAncestor && fabs(v.frame.size.height - TABLE) < 1; }); }
static NSClipView *clip(void) { return table().enclosingScrollView.contentView; }
static NSString *subtitle(void) { return window().subtitle; }

// How many points of the table have no line, within `near` of what is seen.
static int empty(double near) {
    NSView *t = table();
    if (!t) return -1;
    NSRect seen = NSInsetRect([t convertRect:clip().bounds fromView:clip()], 0, -near);
    int none = 0;
    for (int y = MAX(HEAD, NSMinY(seen)); y < MIN(TABLE, NSMaxY(seen)); y++) {
        BOOL some = NO;
        for (NSView *r in t.subviews) if (fabs(r.frame.size.height - 50) < 1 && NSMinY(r.frame) <= y && y < NSMaxY(r.frame)) { some = YES; break; }
        if (!some) none++;
    }
    return none;
}
static int top(void) { return (int)clip().bounds.origin.y; }
static void scroll(int y) { [clip() scrollToPoint:NSMakePoint(0, y)]; [clip().enclosingScrollView reflectScrolledClipView:clip()]; }
// Something that isn't a press, so the app goes round once.
static void nudge(void) { [NSApp postEvent:[NSEvent otherEventWithType:NSEventTypeApplicationDefined location:NSZeroPoint modifierFlags:0 timestamp:0 windowNumber:window().windowNumber context:nil subtype:0 data1:0 data2:0] atStart:NO]; }

static void press(int place) {
    NSWindow *w = window();
    NSSegmentedControl *c = (NSSegmentedControl *)find(w.contentView.superview, ^BOOL(NSView *v) { return [v isKindOfClass:NSSegmentedControl.class] && ((NSSegmentedControl *)v).segmentCount == 3; });
    if (!c) { say(@"no views in the toolbar"); return; }
    NSPoint at = [c convertPoint:NSMakePoint(NSWidth(c.bounds) * (place + 0.5) / 3, NSMidY(c.bounds)) toView:nil];
    for (NSEventType t = NSEventTypeLeftMouseDown; t <= NSEventTypeLeftMouseUp; t++)
        [NSApp postEvent:[NSEvent mouseEventWithType:t location:at modifierFlags:0 timestamp:NSProcessInfo.processInfo.systemUptime windowNumber:w.windowNumber context:nil eventNumber:0 clickCount:1 pressure:t == NSEventTypeLeftMouseDown] atStart:NO];
}
static void key(NSString *k, int code) {
    [NSApp postEvent:[NSEvent keyEventWithType:NSEventTypeKeyDown location:NSZeroPoint modifierFlags:NSEventModifierFlagCommand timestamp:NSProcessInfo.processInfo.systemUptime windowNumber:window().windowNumber context:nil characters:k charactersIgnoringModifiers:k isARepeat:NO keyCode:code] atStart:NO];
}

static NSString *menus(void) {
    NSMutableArray *all = NSMutableArray.array;
    for (NSMenuItem *m in NSApp.mainMenu.itemArray) for (NSMenuItem *i in m.submenu.itemArray) if ([i.title hasPrefix:@"Run "]) [all addObject:[NSString stringWithFormat:@"%@ (%@)", i.title, i.enabled ? @"on" : @"dimmed"]];
    return [all componentsJoinedByString:@", "];
}
static NSString *sidebar(void) {
    NSView *t = find(window().contentView, ^BOOL(NSView *v) { return [v isKindOfClass:NSTableView.class]; });
    return !t || t.isHiddenOrHasHiddenAncestor ? @"away" : [NSString stringWithFormat:@"%ld rows, %s", (long)((NSTableView *)t).numberOfRows, NSWidth(t.visibleRect) > 200 ? "wide" : "narrow"];
}

// Every word in the table's columns against the room it has: cut off without a word about it, or with a tip that says it whole.
static NSString *words(void) {
    int all = 0, cut = 0, tips = 0; double first = 1e9;
    for (NSView *r in table().subviews) for (NSView *v in [r isKindOfClass:NSTextField.class] ? @[r] : r.subviews) {
        if (![v isKindOfClass:NSTextField.class]) { if ([v isKindOfClass:NSButton.class] && ((NSButton *)v).title.length) first = MIN(first, NSWidth(v.frame)); continue; }
        all++;
        if (v.fittingSize.width <= NSWidth(v.frame) + 0.5) continue;
        // What lies on top is what the pointer finds.
        NSView *top = [window().contentView.superview hitTest:[window().contentView.superview convertPoint:NSMakePoint(NSMidX(v.bounds), NSMidY(v.bounds)) fromView:v]];
        if ([top.toolTip isEqual:((NSTextField *)v).stringValue] && ((NSTextField *)v).lineBreakMode == NSLineBreakByTruncatingTail) tips++; else cut++;
        if (getenv("PAGES_TELL")) say([NSString stringWithFormat:@"%@ needs %.1f of %.1f", ((NSTextField *)v).stringValue, v.fittingSize.width, NSWidth(v.frame)]);
    }
    return [NSString stringWithFormat:@"%s words, %d cut off, %d too long for any column and with a tip, %s for the first column", all > 20 ? "many" : "few", cut, tips, first >= 300 && first < 1e9 ? "room" : "no room"];
}

static void go(void) {
    if ([scene isEqual:@"menus"]) { // nothing at all happens after the page has changed
        shown = ^{ later(0.5, ^{ say([NSString stringWithFormat:@"%@ has %@", window().title, menus()]); say(@"done"); }); };
        press(1);
    } else if ([scene isEqual:@"key"]) { // the key waits in line before the page has even changed
        press(1); key(@"\r", 36);
        later(1.5, ^{ say([NSString stringWithFormat:@"%@: %@", window().title, subtitle()]); say(@"done"); });
    } else if ([scene isEqual:@"quick"]) {
        __block int fills = 0; NSMutableArray *held = NSMutableArray.array;
        [NSNotificationCenter.defaultCenter addObserverForName:NSMenuDidAddItemNotification object:nil queue:nil usingBlock:^(NSNotification *n) {
            NSMenuItem *i = [n.object itemAtIndex:[n.userInfo[@"NSMenuItemIndex"] integerValue]];
            if ([i.title hasPrefix:@"Run "]) { fills++; [held addObject:i.title]; }
        }];
        press(1); press(2);
        later(1.5, ^{ say([NSString stringWithFormat:@"%@ has %@; built: %@", window().title, menus(), [held componentsJoinedByString:@", "]]); say(@"done"); });
    } else if ([scene isEqual:@"scroll"]) {
        shown = ^{
            say([NSString stringWithFormat:@"when it shows: %d empty in sight, %d near it", empty(0), empty(119)]);
            scroll(110); say([NSString stringWithFormat:@"scrolled at once: %d empty in sight", empty(0)]);
            scroll(1500); nudge();
            later(0.4, ^{ say([NSString stringWithFormat:@"scrolled far: at %d, %d empty in sight, %d near it", top(), empty(0), empty(119)]); say(@"done"); });
        };
        press(1);
    } else if ([scene isEqual:@"size"]) {
        [window() setContentSize:NSMakeSize(980, 300)];
        shown = ^{
            [window() setContentSize:NSMakeSize(1200, 900)]; nudge();
            later(0.4, ^{ say([NSString stringWithFormat:@"bigger: %d high, %d empty in sight, %d near it", (int)NSHeight(clip().bounds), empty(0), empty(119)]); say(@"done"); });
        };
        later(0.3, ^{ press(1); });
    } else if ([scene isEqual:@"place"]) {
        scroll(1500); nudge();
        later(0.4, ^{
            int was = top();
            shown = ^{
                shown = ^{
                    int first = top(), none = empty(0);
                    later(0.6, ^{ say([NSString stringWithFormat:@"left at %d, back at %d, then %d, %d empty in sight", was, first, top(), none]); say(@"done"); });
                };
                later(0.4, ^{ key(@"[", 33); });
            };
            press(1);
        });
    } else if ([scene isEqual:@"sidebar"]) {
        say([NSString stringWithFormat:@"Alpha: %@", sidebar()]);
        shown = ^{
            later(0.3, ^{
                say([NSString stringWithFormat:@"%@: %@", window().title, sidebar()]);
                shown = ^{ later(0.3, ^{ say([NSString stringWithFormat:@"%@: %@", window().title, sidebar()]); say(@"done"); }); };
                press(1);
            });
        };
        press(2);
    } else if ([scene isEqual:@"words"]) {
        shown = ^{ later(0.4, ^{ say(words()); say(@"done"); }); };
        press(2);
    } else say(@"no such scene");
}

__attribute__((constructor)) static void begin(void) {
    scene = @(getenv("PAGES_DO") ?: "");
    CFRunLoopObserverRef o = CFRunLoopObserverCreateWithHandler(NULL, kCFRunLoopAllActivities, true, 0, ^(CFRunLoopObserverRef _, CFRunLoopActivity a) {
        NSString *now = window().title;
        if (!now.length || [now isEqual:was]) return;
        BOOL first = !was; was = now.copy;
        if (first) { later(1, ^{ go(); }); return; }
        void (^what)(void) = shown; shown = nil;
        if (what) what();
    });
    CFRunLoopAddObserver(CFRunLoopGetMain(), o, kCFRunLoopCommonModes);
}
