// Puts the keyboard in the first text field of the page that shows, for long.robot, and says where the page's scroll
// view and the keyboard are then. Loaded into the app in a simulator, as nothing outside it can tap. $TYPE_AFTER is how
// many seconds after the app's start. With $TYPE_WORDS the field gets them, with the cursor after the first letter, and
// a second after the page has another field, or after $TYPE_REPORT seconds without one, it says what has the keyboard then.
#import <UIKit/UIKit.h>

static UIView *find(UIView *v, Class c) {
    if ([v isKindOfClass:c] && v.window) return v;
    for (UIView *s in v.subviews) { UIView *f = find(s, c); if (f) return f; }
    return nil;
}
static UIWindow *window(void) {
    for (UIScene *s in UIApplication.sharedApplication.connectedScenes) if ([s isKindOfClass:UIWindowScene.class]) for (UIWindow *w in ((UIWindowScene *)s).windows) if (w.rootViewController) return w;
    return nil;
}
static UIView *page(void) {
    UIViewController *c = window().rootViewController;
    if ([c isKindOfClass:UITabBarController.class]) c = ((UITabBarController *)c).selectedViewController;
    return ((UINavigationController *)c).topViewController.view;
}
static void say(NSString *when, CGRect keys) {
    UIView *s = find(page(), UIScrollView.class);
    CGRect r = [s convertRect:s.bounds toView:nil];
    fprintf(stderr, "typing: %s, page ends at %.0f, keyboard begins at %.0f, screen is %.0f\n", when.UTF8String, CGRectGetMaxY(r), CGRectGetMinY(keys), window().bounds.size.height);
}

__attribute__((constructor)) static void begin(void) {
    double after = atof(getenv("TYPE_AFTER") ?: "3");
    [NSNotificationCenter.defaultCenter addObserverForName:UIKeyboardDidShowNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *n) {
        CGRect keys = [n.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{ say(@"with the keyboard", keys); });
    }];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, after * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        say(@"without", CGRectMake(0, window().bounds.size.height, 0, 0));
        fprintf(stderr, "typing: %s\n", [find(page(), UITextField.class) becomeFirstResponder] ? "a field has the keyboard" : "no field");
        if (!getenv("TYPE_WORDS")) return;
        UITextField *f = (id)find(page(), UITextField.class);
        [f insertText:@(getenv("TYPE_WORDS"))];
        UITextPosition *p = [f positionFromPosition:f.beginningOfDocument offset:1];
        f.selectedTextRange = [f textRangeFromPosition:p toPosition:p];
        // A second after the page has another field, or once TYPE_REPORT seconds are over: how long an app takes to open differs.
        NSString *hint = f.placeholder;
        double end = NSDate.timeIntervalSinceReferenceDate + atof(getenv("TYPE_REPORT") ?: "4");
        static void (^look)(void);
        void (^report)(void) = ^{
            UITextField *g = (id)find(page(), UITextField.class);
            fprintf(stderr, "typing: %s field, hint %s, words %s, keyboard %s, cursor %ld\n", g == f ? "the same" : "another", g.placeholder.UTF8String, g.text.UTF8String, g.isFirstResponder ? "yes" : "no",
                    (long)[g offsetFromPosition:g.beginningOfDocument toPosition:g.selectedTextRange.start ?: g.beginningOfDocument]);
        };
        look = ^{
            BOOL new = ![((UITextField *)find(page(), UITextField.class)).placeholder isEqual:hint];
            if (new || NSDate.timeIntervalSinceReferenceDate > end) { dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), report); return; }
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC / 4), dispatch_get_main_queue(), look);
        };
        look();
    });
}
