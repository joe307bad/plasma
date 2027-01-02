// Stands in for the pointer and for the screen, for record.robot: what somebody drags over, and the pictures that macOS would
// give of it. The app's own code runs as it does for people; only Apple's ScreenCaptureKit and the question whether the screen
// may be recorded are answered here, so nothing of this Mac's screen is recorded, and macOS asks nobody.
//   AREA    `X Y WIDTH HEIGHT` is dragged over, from the bottom left of the main display; `click` or `escape` think better of it
//   VEIL    where to keep a picture of what covers the main display meanwhile
//   ALLOWED `no`: this app may not record the screen
//   FILM    what the screen shows: a number that counts seconds, or else `still`, `noise`, `none`, `refused`, `broken`
#import <AppKit/AppKit.h>
#import <ScreenCaptureKit/ScreenCaptureKit.h>
#import <objc/runtime.h>

static BOOL is(const char *name, const char *what) { const char *v = getenv(name); return v && !strcmp(v, what); }
#define SAY(...) fprintf(stderr, "film: " __VA_ARGS__)

static bool may(void) { return !is("ALLOWED", "no"); }
static bool ask(void) { SAY("asked for leave\n"); return may(); }
__attribute__((used, section("__DATA,__interpose"))) static struct { const void *new, *old; } swaps[] = {
    {(const void *)may, (const void *)CGPreflightScreenCaptureAccess}, {(const void *)ask, (const void *)CGRequestScreenCaptureAccess}};

@interface Shown : NSObject
@property CGDirectDisplayID displayID;
@property CGWindowID windowID;
@property NSArray *displays, *windows;
@end
@implementation Shown
@end

static NSError *fails(long code, NSString *why) { return [NSError errorWithDomain:SCStreamErrorDomain code:code userInfo:@{NSLocalizedDescriptionKey: why}]; }

static void content(id c, SEL s, BOOL a, BOOL b, void (^then)(id, NSError *)) {
    dispatch_async(dispatch_get_main_queue(), ^{
        Shown *all = Shown.new, *d = Shown.new;
        NSMutableArray *windows = NSMutableArray.new, *displays = NSMutableArray.new;
        for (NSWindow *w in NSApp.windows) if (w.windowNumber > 0) { Shown *o = Shown.new; o.windowID = (CGWindowID)w.windowNumber; [windows addObject:o]; }
        for (NSScreen *x in NSScreen.screens) { d = Shown.new; d.displayID = [x.deviceDescription[@"NSScreenNumber"] unsignedIntValue]; [displays addObject:d]; }
        all.windows = windows;
        all.displays = displays;
        dispatch_async(dispatch_get_global_queue(0, 0), ^{ then(all, nil); });
    });
}
__attribute__((ns_returns_retained)) static id filter(id me, SEL s, id display, NSArray *out) { SAY("leaves out %lu windows\n", (unsigned long)out.count); return Shown.new; }

@interface Film : NSObject
@property SCStreamConfiguration *how;
@property (weak) id<SCStreamDelegate> delegate;
@property id<SCStreamOutput> to;
@property dispatch_queue_t queue;
@property dispatch_source_t clock;
@property int n;
@end
@implementation Film
- (BOOL)addStreamOutput:(id<SCStreamOutput>)to type:(SCStreamOutputType)type sampleHandlerQueue:(dispatch_queue_t)q error:(NSError **)e { self.to = to; self.queue = q; return YES; }
- (void)give {
    int n = self.n++;
    BOOL idle = is("FILM", "none") || (is("FILM", "still") && n > 0);
    CMSampleBufferRef sample = NULL;
    CMSampleTimingInfo when = {kCMTimeInvalid, CMClockGetTime(CMClockGetHostTimeClock()), kCMTimeInvalid};
    if (idle) CMSampleBufferCreate(NULL, NULL, true, NULL, NULL, NULL, 0, 1, &when, 0, NULL, &sample);
    else {
        CVPixelBufferRef p = NULL;
        size_t w = self.how.width, h = self.how.height;
        CVPixelBufferCreate(NULL, w, h, kCVPixelFormatType_32BGRA, (__bridge CFDictionaryRef)@{(id)kCVPixelBufferIOSurfacePropertiesKey: @{}}, &p);
        CVPixelBufferLockBaseAddress(p, 0);
        uint8_t *at = CVPixelBufferGetBaseAddress(p);
        size_t row = CVPixelBufferGetBytesPerRow(p);
        if (is("FILM", "noise")) arc4random_buf(at, row * h);
        else {
            CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
            CGContextRef page = CGBitmapContextCreate(at, w, h, 8, row, rgb, kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Little);
            CGContextSetRGBFillColor(page, 1, 1, 1, 1);
            CGContextFillRect(page, CGRectMake(0, 0, w, h));
            NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithCGContext:page flipped:NO];
            [[NSString stringWithFormat:@"SECOND %d", n / 15 + 1] drawAtPoint:NSMakePoint(w * 0.08, h * 0.4) withAttributes:@{NSFontAttributeName: [NSFont systemFontOfSize:w / 8.0]}];
            NSGraphicsContext.currentContext = nil;
            CGContextRelease(page);
            CGColorSpaceRelease(rgb);
        }
        CVPixelBufferUnlockBaseAddress(p, 0);
        CMVideoFormatDescriptionRef kind = NULL;
        CMVideoFormatDescriptionCreateForImageBuffer(NULL, p, &kind);
        CMSampleBufferCreateForImageBuffer(NULL, p, true, NULL, NULL, kind, &when, &sample);
        CFRelease(kind);
        CVPixelBufferRelease(p);
    }
    [self.to stream:(SCStream *)self didOutputSampleBuffer:sample ofType:SCStreamOutputTypeScreen];
    CFRelease(sample);
    if (is("FILM", "broken") && n == 45) { dispatch_source_cancel(self.clock); [self.delegate stream:(SCStream *)self didStopWithError:fails(SCStreamErrorSystemStoppedStream, @"The display was disconnected.")]; }
}
- (void)startCaptureWithCompletionHandler:(void (^)(NSError *))then {
    CGRect r = self.how.sourceRect;
    SAY("records %.0f %.0f %.0f %.0f as %zux%zu, at most %lld a second, %s sound\n", r.origin.x, r.origin.y, r.size.width, r.size.height, self.how.width, self.how.height,
        self.how.minimumFrameInterval.timescale / self.how.minimumFrameInterval.value, self.how.capturesAudio || self.how.captureMicrophone ? "with" : "without");
    if (is("FILM", "refused")) { then(fails(SCStreamErrorFailedToStart, @"The stream failed to start.")); return; }
    self.clock = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, self.queue);
    dispatch_source_set_timer(self.clock, DISPATCH_TIME_NOW, NSEC_PER_SEC / 15, 0);
    dispatch_source_set_event_handler(self.clock, ^{ [self give]; });
    dispatch_resume(self.clock);
    then(nil);
}
- (void)stopCaptureWithCompletionHandler:(void (^)(NSError *))then { SAY("stopped\n"); if (self.clock) dispatch_source_cancel(self.clock); if (then) then(nil); }
@end
__attribute__((ns_returns_retained)) static id stream(id me, SEL s, id filter, SCStreamConfiguration *how, id d) { Film *f = Film.new; f.how = how; f.delegate = d; return f; }

static void point(NSEventType kind, double x, double y) {
    [NSApp postEvent:[NSEvent mouseEventWithType:kind location:NSMakePoint(x, y) modifierFlags:0 timestamp:NSProcessInfo.processInfo.systemUptime windowNumber:0 context:nil eventNumber:0 clickCount:1 pressure:1] atStart:NO];
}
// The app draws it itself: on the screen it would cover everything.
static void draw(NSWindow *w, const char *to_file) {
    NSView *v = w.contentView;
    NSBitmapImageRep *page = [NSBitmapImageRep.alloc initWithBitmapDataPlanes:NULL pixelsWide:NSWidth(v.bounds) pixelsHigh:NSHeight(v.bounds) bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
    NSGraphicsContext *to = [NSGraphicsContext graphicsContextWithBitmapImageRep:page];
    CGContextSetRGBFillColor(to.CGContext, 0.6, 0.7, 0.8, 1);
    CGContextFillRect(to.CGContext, v.bounds);
    CGContextSetFillColorWithColor(to.CGContext, w.backgroundColor.CGColor);
    CGContextFillRect(to.CGContext, v.bounds);
    [v layoutSubtreeIfNeeded];
    [v.layer renderInContext:to.CGContext];
    [[page representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:@(to_file) atomically:YES];
}
static void choose(NSWindow *w) {
    double x = 0, y = 0, wide = 0, high = 0;
    NSRect all = NSScreen.screens[0].frame;
    SAY("covers %s, pointer %s\n", w.visible ? "the screen" : "nothing", [w.contentView respondsToSelector:@selector(resetCursorRects)] && objc_getAssociatedObject(w.contentView, sel_registerName("plasmaCursor")) == NSCursor.crosshairCursor ? "crosshair" : "arrow");
    if (is("AREA", "escape")) {
        [NSApp postEvent:[NSEvent keyEventWithType:NSEventTypeKeyDown location:NSZeroPoint modifierFlags:0 timestamp:0 windowNumber:0 context:nil characters:@"\e" charactersIgnoringModifiers:@"\e" isARepeat:NO keyCode:53] atStart:NO];
        return;
    }
    sscanf(getenv("AREA") ?: "", "%lf %lf %lf %lf", &x, &y, &wide, &high);
    x += all.origin.x; y += all.origin.y;
    point(NSEventTypeLeftMouseDown, x, y + high);
    point(NSEventTypeLeftMouseDragged, x + wide / 2, y + high / 2);
    point(NSEventTypeLeftMouseDragged, x + wide, y);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC / 2), dispatch_get_main_queue(), ^{
        if (getenv("VEIL")) draw(w, getenv("VEIL"));
        point(NSEventTypeLeftMouseUp, x + wide, y);
    });
}
static void look(void) {
    static __weak NSWindow *last;
    for (NSWindow *w in NSApp.windows) if ([w isKindOfClass:NSClassFromString(@"PlasmaVeil") ?: Film.class] && NSEqualRects(w.frame, NSScreen.screens[0].frame) && w != last && getenv("AREA")) { last = w; choose(w); break; }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC / 5), dispatch_get_main_queue(), ^{ look(); });
}
// The Stop button that floats over everything is pressed when the app is told with SIGUSR1, the window closed with SIGUSR2,
// and the app hidden with SIGHUP.
static NSButton *button(NSView *v) {
    if ([v isKindOfClass:NSClassFromString(@"PlasmaStop")]) return (NSButton *)v;
    for (NSView *s in v.subviews) { NSButton *b = button(s); if (b) return b; }
    return nil;
}
static void stop(void) {
    for (NSWindow *w in NSApp.windows) { NSButton *b = w.visible ? button(w.contentView) : nil; if (b) { SAY("presses %s\n", b.title.UTF8String); [b performClick:nil]; return; } }
    SAY("no Stop button\n");
}
static dispatch_source_t on(int signal_, void (^then)(void)) {
    signal(signal_, SIG_IGN);
    dispatch_source_t told = dispatch_source_create(DISPATCH_SOURCE_TYPE_SIGNAL, signal_, 0, dispatch_get_main_queue());
    dispatch_source_set_event_handler(told, then);
    dispatch_resume(told);
    return told;
}
__attribute__((constructor)) static void begin(void) {
    static dispatch_source_t stops, closes, hides;
    if (!is("FILM", "real")) {
        method_setImplementation(class_getClassMethod(SCShareableContent.class, @selector(getShareableContentExcludingDesktopWindows:onScreenWindowsOnly:completionHandler:)), (IMP)content);
        method_setImplementation(class_getInstanceMethod(SCContentFilter.class, @selector(initWithDisplay:excludingWindows:)), (IMP)filter);
        method_setImplementation(class_getInstanceMethod(SCStream.class, @selector(initWithFilter:configuration:delegate:)), (IMP)stream);
    }
    stops = on(SIGUSR1, ^{ stop(); });
    closes = on(SIGUSR2, ^{ for (NSWindow *w in NSApp.windows) if (w.toolbar) { SAY("closes\n"); [w close]; } });
    hides = on(SIGHUP, ^{ SAY("hides\n"); [NSApp hide:nil]; });
    dispatch_async(dispatch_get_main_queue(), ^{ look(); });
}
