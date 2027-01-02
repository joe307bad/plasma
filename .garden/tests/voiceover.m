// What VoiceOver finds in a Mac app, and what it does there: the system's own accessibility tree, read and pressed from inside
// the app, where no permission is needed and nobody's screen or keyboard is taken. Each line on standard input is one thing
// to do, and the answer goes to standard error, between `BEGIN` and `END`:
//   tree                  every element: depth, role, title, description, value, actions, where it is, whether it is enabled, and subrole
//   press NAME            presses the element with this name, or chooses the row that has it in it
//   set NAME<tab>VALUE    goes to the field with this name and gives it a value
//   key TEXT              types it where the keyboard is, a letter at a time; `key escape`, `key left` and `key command-f` press those
//   film play|pause|now   does that with the video there is, or only looks at it: FILM seconds, rate, its width and height, its window's, and the screen's
//   size WIDTHxHEIGHT     the window, as somebody drags it from its top left corner
//   more NAME, less NAME  turns a slider or a stepper up or down
//   drag X Y<tab>X Y      the mouse pressed at one place, moved to another and let go: events of the app's own, so nobody's pointer moves
// Whatever the app has VoiceOver announce is written as `ANNOUNCED ...`.
//   scroll                the page, a screen down, as VoiceOver does when it goes on
//   code CODE             a key of the keyboard by its number, for the app only; `code CODE<tab>control` with Control
//   menus                 the menu bar's titles, with their menus' titles
//   look dark|light       the app only
// With PLASMA_CONTRAST=more the app finds Increase Contrast on in System Settings, which stay as they are.
// With PLASMA_KEYS=all it finds Keyboard Navigation on in the same way, with which Tab goes to every control.
#import <AppKit/AppKit.h>
#import <AVKit/AVKit.h>
#import <ApplicationServices/ApplicationServices.h>
#import <objc/runtime.h>

extern bool _AXInterfaceGetIncreaseContrastEnabled(void);
extern AXError _AXUIElementGetWindow(AXUIElementRef, CGWindowID *);
static bool more_contrast(void) { const char *is = getenv("PLASMA_CONTRAST"); return is && !strcmp(is, "more"); }
__attribute__((used, section("__DATA,__interpose"))) static struct { const void *ours, *theirs; } contrast = { (void *)more_contrast, (void *)_AXInterfaceGetIncreaseContrastEnabled };

// What the app asks VoiceOver to say by itself.
static void announced(id of, NSString *what, NSDictionary *about) {
  if ([what isEqual:NSAccessibilityAnnouncementRequestedNotification]) fprintf(stderr, "ANNOUNCED %s\n", [[about[NSAccessibilityAnnouncementKey] description] UTF8String]);
  NSAccessibilityPostNotificationWithUserInfo(of, what, about);
}
__attribute__((used, section("__DATA,__interpose"))) static struct { const void *ours, *theirs; } telling = { (void *)announced, (void *)NSAccessibilityPostNotificationWithUserInfo };

static id get(AXUIElementRef e, CFStringRef k) { CFTypeRef v = NULL; AXUIElementCopyAttributeValue(e, k, &v); return CFBridgingRelease(v); }
static NSString *line(id s) { return s ? [[[s description] stringByReplacingOccurrencesOfString:@"\n" withString:@"|"] stringByReplacingOccurrencesOfString:@"\t" withString:@" "] : @""; }
static NSArray *actions(AXUIElementRef e) { CFArrayRef a = NULL; AXUIElementCopyActionNames(e, &a); return CFBridgingRelease(a) ?: @[]; }
static void walk(AXUIElementRef e, int depth, BOOL (^see)(AXUIElementRef, int)) {
  if (!see(e, depth)) return;
  // Of a long list only the lines in sight: nobody hears ten thousand.
  CFIndex lines = 0; AXUIElementGetAttributeValueCount(e, kAXRowsAttribute, &lines);
  for (id c in (NSArray *)get(e, lines > 100 ? kAXVisibleRowsAttribute : kAXChildrenAttribute)) walk((__bridge AXUIElementRef)c, depth + 1, see);
}
// The badge that AppKit itself lays over a window while somebody records it, as Garden does: a window of 66 by 20 points
// called "Window", before the app's own in the list. Every app gets it, also one without Plasma, and it goes with the recording.
static BOOL is_recording_badge(AXUIElementRef w) {
  CGWindowID n = 0;
  return _AXUIElementGetWindow(w, &n) == kAXErrorSuccess && [NSStringFromClass([NSApp windowWithWindowNumber:n].class) isEqual:@"NSLocalWindowSharingWindow"];
}
static void everywhere(BOOL (^see)(AXUIElementRef, int)) {
  AXUIElementRef app = AXUIElementCreateApplication(getpid());
  for (id w in (NSArray *)get(app, kAXWindowsAttribute)) if (!is_recording_badge((__bridge AXUIElementRef)w)) walk((__bridge AXUIElementRef)w, 0, see);
  CFRelease(app);
}
static BOOL is_named(AXUIElementRef e, NSString *name) {
  for (NSString *k in @[@"AXTitle", @"AXDescription"]) if ([line(get(e, (__bridge CFStringRef)k)) isEqual:name]) return YES;
  return NO;
}
static id find(NSString *name, BOOL (^fits)(AXUIElementRef)) {
  __block id found = nil;
  everywhere(^(AXUIElementRef e, int d) { if (!found && is_named(e, name) && fits(e)) found = (__bridge id)e; return (BOOL)!found; });
  return found;
}
static id row_with(NSString *name) {
  __block id found = nil, row = nil;
  everywhere(^(AXUIElementRef e, int d) {
    if ([get(e, kAXRoleAttribute) isEqual:@"AXRow"]) row = (__bridge id)e;
    if (!found && row && [line(get(e, kAXValueAttribute)) isEqual:name]) found = row;
    return (BOOL)!found;
  });
  return found;
}
static void tree(void) {
  everywhere(^(AXUIElementRef e, int d) {
    id at = get(e, kAXPositionAttribute), size = get(e, kAXSizeAttribute); CGPoint p = {0}; CGSize z = {0};
    if (at) AXValueGetValue((__bridge AXValueRef)at, kAXValueCGPointType, &p);
    if (size) AXValueGetValue((__bridge AXValueRef)size, kAXValueCGSizeType, &z);
    NSMutableArray *can = [NSMutableArray array]; for (NSString *a in actions(e)) [can addObject:line(a)];
    fprintf(stderr, "AX\t%d\t%s\t%s\t%s\t%s\t%s\t%.0f %.0f %.0f %.0f\t%d\t%s\n", d, line(get(e, kAXRoleAttribute)).UTF8String, line(get(e, kAXTitleAttribute)).UTF8String, line(get(e, kAXDescriptionAttribute)).UTF8String,
            line(get(e, kAXValueAttribute)).UTF8String, [can componentsJoinedByString:@","].UTF8String, p.x, p.y, z.width, z.height, [get(e, kAXEnabledAttribute) ?: @YES intValue], line(get(e, kAXSubroleAttribute)).UTF8String);
    return YES;
  });
}
static void titles(NSMenu *m, int depth) {
  for (NSMenuItem *i in m.itemArray) if (!i.isSeparatorItem && !i.hidden) { fprintf(stderr, "MENU\t%d\t%s\n", depth, line(i.submenu && !depth ? i.submenu.title : i.title).UTF8String); if (i.submenu) titles(i.submenu, depth + 1); }
}
static BOOL act(NSString *name, NSString *action) {
  id e = find(name, ^BOOL(AXUIElementRef x) { return [actions(x) containsObject:action]; });
  return e && AXUIElementPerformAction((__bridge AXUIElementRef)e, (__bridge CFStringRef)action) == kAXErrorSuccess;
}
// The events come one after the other in time, as a hand's do: a slider that finds them all waiting takes only the last.
static BOOL drag(NSString *from, NSString *to) {
  double x, y, u, v;
  if (sscanf(from.UTF8String, "%lf %lf", &x, &y) != 2 || sscanf(to.UTF8String, "%lf %lf", &u, &v) != 2) return NO;
  double top = NSMaxY(NSScreen.screens[0].frame);
  NSWindow *w = nil;
  for (NSWindow *o in NSApp.orderedWindows) if (!w && o.visible && NSPointInRect(NSMakePoint(x, top - y), o.frame)) w = o;
  if (!w) return NO;
  NSInteger n = w.windowNumber;
  for (int i = 0; i <= 12; i++) {
    double part = MIN(i, 10) / 10.0;
    NSPoint at = [w convertPointFromScreen:NSMakePoint(x + (u - x) * part, top - (y + (v - y) * part))];
    NSEventType kind = i == 0 ? NSEventTypeLeftMouseDown : i == 12 ? NSEventTypeLeftMouseUp : NSEventTypeLeftMouseDragged;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, i * 25 * NSEC_PER_MSEC), dispatch_get_global_queue(QOS_CLASS_USER_INTERACTIVE, 0), ^{
      [NSApp postEvent:[NSEvent mouseEventWithType:kind location:at modifierFlags:0 timestamp:NSProcessInfo.processInfo.systemUptime windowNumber:n context:nil eventNumber:1 clickCount:1 pressure:i == 12 ? 0 : 1] atStart:NO];
    });
  }
  return YES;
}
// As real keys come, through the app's own queue: to its window, which is behind all others, and not to whoever works here.
static void key(NSString *letters, unsigned short code, NSEventModifierFlags flags) {
  NSWindow *w = nil; for (NSWindow *x in NSApp.windows) if (x.toolbar) w = x;
  for (NSEventType t = NSEventTypeKeyDown; t <= NSEventTypeKeyUp; t++)
    [NSApp postEvent:[NSEvent keyEventWithType:t location:NSZeroPoint modifierFlags:flags timestamp:NSProcessInfo.processInfo.systemUptime windowNumber:w.windowNumber context:nil
                                    characters:letters charactersIgnoringModifiers:letters isARepeat:NO keyCode:code] atStart:NO];
}
static AVPlayerView *film_in(NSView *v) {
  if ([v isKindOfClass:AVPlayerView.class]) return (AVPlayerView *)v;
  for (NSView *s in v.subviews) { AVPlayerView *f = film_in(s); if (f) return f; }
  return nil;
}
static BOOL film(NSString *does) {
  for (NSWindow *w in NSApp.windows) {
    AVPlayerView *f = w.visible ? film_in(w.contentView) : nil;
    if (!f) continue;
    if ([does isEqual:@"play"]) [f.player play];
    if ([does isEqual:@"pause"]) [f.player pause];
    NSSize a = f.bounds.size, b = w.frame.size, c = (w.screen ?: NSScreen.mainScreen).frame.size;
    fprintf(stderr, "FILM %f %f %f %f %f %f %f %f\n", CMTimeGetSeconds(f.player.currentTime), f.player.rate, a.width, a.height, b.width, b.height, c.width, c.height);
    return YES;
  }
  return NO;
}
static BOOL obey(NSString *what, NSString *name, NSString *value) {
  if ([what isEqual:@"tree"]) { tree(); return YES; }
  if ([what isEqual:@"scroll"]) {
    __block id page = nil; __block double size = 0;
    everywhere(^(AXUIElementRef e, int d) {
      if (d > 2) return NO;
      id z = get(e, kAXSizeAttribute); CGSize s = {0}; if (z) AXValueGetValue((__bridge AXValueRef)z, kAXValueCGSizeType, &s);
      if ([get(e, kAXRoleAttribute) isEqual:@"AXScrollArea"] && s.width > size) { page = (__bridge id)e; size = s.width; }
      return YES;
    });
// Its bar, which is what VoiceOver moves.
    id bar = page ? get((__bridge AXUIElementRef)page, kAXVerticalScrollBarAttribute) : nil;
    double at = [get((__bridge AXUIElementRef)bar, kAXValueAttribute) doubleValue];
    AXError went = bar ? AXUIElementSetAttributeValue((__bridge AXUIElementRef)bar, kAXValueAttribute, (__bridge CFNumberRef)@(MIN(1, at + 0.5))) : kAXErrorNoValue;
    return went == kAXErrorSuccess;
  }
  if ([what isEqual:@"drag"]) return drag(name, value);
  if ([what isEqual:@"key"]) {
    if ([name isEqual:@"escape"]) key(@"\x1b", 53, 0);
    else if ([name isEqual:@"left"]) key([NSString stringWithFormat:@"%C", (unichar)NSLeftArrowFunctionKey], 123, NSEventModifierFlagFunction | NSEventModifierFlagNumericPad);
    else if ([name isEqual:@"right"]) key([NSString stringWithFormat:@"%C", (unichar)NSRightArrowFunctionKey], 124, NSEventModifierFlagFunction | NSEventModifierFlagNumericPad);
    else if ([name isEqual:@"command-f"]) { NSEvent *e = [NSEvent keyEventWithType:NSEventTypeKeyDown location:NSZeroPoint modifierFlags:NSEventModifierFlagCommand timestamp:NSProcessInfo.processInfo.systemUptime windowNumber:0 context:nil characters:@"f" charactersIgnoringModifiers:@"f" isARepeat:NO keyCode:3]; return [NSApp.mainMenu performKeyEquivalent:e]; }
    else for (NSUInteger i = 0; i < name.length; i++) key([name substringWithRange:NSMakeRange(i, 1)], 0, 0);
    return YES;
  }
  if ([what isEqual:@"film"]) return film(name);
  // The window as somebody drags it bigger or smaller, from its top left corner.
  if ([what isEqual:@"size"]) {
    NSSize z = NSSizeFromString([NSString stringWithFormat:@"{%@}", [name stringByReplacingOccurrencesOfString:@"x" withString:@","]]);
    for (NSWindow *w in NSApp.orderedWindows) if (w.visible && w.toolbar) { NSRect r = w.frame; r.origin.y += r.size.height - z.height; r.size = z; [w setFrame:r display:YES]; return YES; }
    return NO;
  }
  // A key, by its code, as the window gets it from a keyboard. The answer also says what has the keyboard after it.
  if ([what isEqual:@"code"]) {
    for (NSWindow *w in NSApp.orderedWindows) if (w.visible && w.toolbar) {
      unsigned short code = name.intValue; NSString *c = code == 48 ? @"\t" : code == 49 ? @" " : [NSString stringWithFormat:@"%C", (unichar)(code == 124 ? NSRightArrowFunctionKey : NSLeftArrowFunctionKey)];
      for (int up = 0; up < 2; up++) [w sendEvent:[NSEvent keyEventWithType:up ? NSEventTypeKeyUp : NSEventTypeKeyDown location:NSZeroPoint modifierFlags:[value isEqual:@"control"] ? NSEventModifierFlagControl : 0 timestamp:NSProcessInfo.processInfo.systemUptime windowNumber:w.windowNumber context:nil characters:c charactersIgnoringModifiers:c isARepeat:NO keyCode:code]];
      fprintf(stderr, "HAS %s\n", NSStringFromClass(w.firstResponder.class).UTF8String);
      return YES;
    }
    return NO;
  }
  if ([what isEqual:@"menus"]) { titles(NSApp.mainMenu, 0); return YES; }
  if ([what isEqual:@"look"]) { NSApp.appearance = [NSAppearance appearanceNamed:[name isEqual:@"dark"] ? NSAppearanceNameDarkAqua : NSAppearanceNameAqua]; return YES; }
  if ([what isEqual:@"more"]) return act(name, @"AXIncrement");
  if ([what isEqual:@"less"]) return act(name, @"AXDecrement");
  if ([what isEqual:@"press"]) {
    if (act(name, @"AXPress")) return YES;
    id row = row_with(name);
    return row && AXUIElementSetAttributeValue((__bridge AXUIElementRef)row, kAXSelectedAttribute, kCFBooleanTrue) == kAXErrorSuccess;
  }
  if ([what isEqual:@"set"]) {
    id e = find(name, ^BOOL(AXUIElementRef x) { Boolean can = NO; AXUIElementIsAttributeSettable(x, kAXValueAttribute, &can); return (BOOL)can; });
    if (!e) return NO;
    AXUIElementSetAttributeValue((__bridge AXUIElementRef)e, kAXFocusedAttribute, kCFBooleanTrue);
    return AXUIElementSetAttributeValue((__bridge AXUIElementRef)e, kAXValueAttribute, (__bridge CFStringRef)value) == kAXErrorSuccess;
  }
  return NO;
}
// As if this person had asked for less motion, with PLASMA_MOTION=less.
static BOOL less_motion(id me, SEL cmd) { const char *is = getenv("PLASMA_MOTION"); return is && !strcmp(is, "less"); }
__attribute__((constructor)) static void begin(void) {
  method_setImplementation(class_getInstanceMethod(NSWorkspace.class, @selector(accessibilityDisplayShouldReduceMotion)), (IMP)less_motion);
  const char *keys = getenv("PLASMA_KEYS");
  // What AppKit asks each control then: whether it takes the keyboard at all.
  if (keys && !strcmp(keys, "all")) for (Class c in @[NSButton.class, NSSegmentedControl.class])
    class_replaceMethod(c, @selector(canBecomeKeyView), imp_implementationWithBlock(^(NSControl *it) { return (BOOL)(it.enabled && it.acceptsFirstResponder && !it.hiddenOrHasHiddenAncestor); }), "c@:");
  dispatch_async(dispatch_get_global_queue(0, 0), ^{
    char *typed = NULL; size_t room = 0; ssize_t n;
    while ((n = getline(&typed, &room, stdin)) > 0) {
      NSString *all = [[[NSString alloc] initWithBytes:typed length:n encoding:NSUTF8StringEncoding] stringByTrimmingCharactersInSet:NSCharacterSet.newlineCharacterSet];
      NSRange space = [all rangeOfString:@" "];
      NSString *what = space.length ? [all substringToIndex:space.location] : all, *rest = space.length ? [all substringFromIndex:space.location + 1] : @"";
      NSArray *parts = [rest componentsSeparatedByString:@"\t"];
      dispatch_sync(dispatch_get_main_queue(), ^{
        fprintf(stderr, "BEGIN %s\n", all.UTF8String);
        BOOL yes = obey(what, parts[0], parts.count > 1 ? parts[1] : @"");
        fprintf(stderr, "END %s\n", yes ? "yes" : "no");
      });
    }
  });
}
