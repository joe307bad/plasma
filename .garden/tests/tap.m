// Does in a simulated iPhone what somebody would, for sparebook.robot: nothing outside the app can tap in it. Loaded into
// the app. $TAPS has the steps, a line each, done one after the other: TAB=1 turns to that main view, FIELD:Name=Lamp types
// in the field of that name, PRESS=Save presses the button that is called so, LINE=20:1 does what a line's menu would, by
// the message it sends, and SAY=words says them on stderr, so that a test knows how far it is.
#import <UIKit/UIKit.h>
#import <objc/message.h>

static UIWindow *window(void) {
    for (UIScene *s in UIApplication.sharedApplication.connectedScenes) if ([s isKindOfClass:UIWindowScene.class]) for (UIWindow *w in ((UIWindowScene *)s).windows) if (w.rootViewController) return w;
    return nil;
}
static UIView *find(UIView *v, BOOL (^is)(UIView *)) {
    if (v.isHidden) return nil;
    if (is(v)) return v;
    for (UIView *c in v.subviews) { UIView *f = find(c, is); if (f) return f; }
    return nil;
}
// The button that somebody sees by that name, on the page or in its bar.
static BOOL press(UIViewController *c, NSString *name) {
    UIButton *b = (id)find(c.view, ^BOOL(UIView *v) { return [v isKindOfClass:UIButton.class] && ([((UIButton *)v).configuration.title isEqual:name] || [v.accessibilityLabel isEqual:name]); });
    if (b) { [b sendActionsForControlEvents:UIControlEventPrimaryActionTriggered]; if (b.allControlEvents & UIControlEventTouchUpInside) [b sendActionsForControlEvents:UIControlEventTouchUpInside]; return YES; }
    for (UIBarButtonItem *i in [c.navigationItem.rightBarButtonItems ?: @[] arrayByAddingObjectsFromArray:c.navigationItem.leftBarButtonItems ?: @[]])
        if ([i.title isEqual:name] || [i.accessibilityLabel isEqual:name]) { [UIApplication.sharedApplication sendAction:i.action to:i.target from:i forEvent:nil]; return YES; }
    return NO;
}
static UIViewController *top(void) {
    UIViewController *c = window().rootViewController;
    for (;;) {
        if (c.presentedViewController && !c.presentedViewController.isBeingDismissed) c = c.presentedViewController;
        else if ([c isKindOfClass:UITabBarController.class]) c = ((UITabBarController *)c).selectedViewController;
        else if ([c isKindOfClass:UINavigationController.class]) c = ((UINavigationController *)c).topViewController;
        else return c;
    }
}
static void step(NSArray<NSString *> *all, NSUInteger i) {
    if (i >= all.count) return;
    NSRange eq = [all[i] rangeOfString:@"="];
    NSString *what = [all[i] substringToIndex:eq.location], *with = [all[i] substringFromIndex:eq.location + 1];
    id scene = window().windowScene.delegate;
    BOOL done = YES;
    if ([what isEqual:@"SAY"]) fprintf(stderr, "tap: %s\n", with.UTF8String);
    else if ([what isEqual:@"TAB"]) {
        UITabBarController *t = (id)window().rootViewController;
        t.selectedIndex = with.integerValue;
        [t.delegate tabBarController:t didSelectViewController:t.selectedViewController];
    } else if ([what isEqual:@"PRESS"]) done = press(top(), with);
    else if ([what isEqual:@"LINE"]) {
        NSArray *m = [with componentsSeparatedByString:@":"];
        ((void (*)(id, SEL, id))objc_msgSend)(scene, NSSelectorFromString(@"plasmaPress:"), @(((unsigned long long)[m[0] longLongValue] << 32) | [m[1] longLongValue]));
    } else if ([what hasPrefix:@"FIELD:"]) {
        NSString *name = [what substringFromIndex:6];
        UITextField *f = (id)find(top().view, ^BOOL(UIView *v) { return [v isKindOfClass:UITextField.class] && [v.accessibilityLabel isEqual:name]; });
        f.text = with;
        done = f != nil;
    }
    if (!done) { fprintf(stderr, "tap: there is no %s\n", all[i].UTF8String); return; }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 1.2 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{ step(all, i + 1); });
}
__attribute__((constructor)) static void begin(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{ step([@(getenv("TAPS") ?: "") componentsSeparatedByString:@"\n"], 0); });
}
