// Puts a letter together in the filter field of a simulated iPhone's page, as a Japanese keyboard does, and then presses
// something else before it is there, for everyone-iphone.robot. Loaded into the app, as nothing outside it can do that.
// $LETTER is what is put together, and $PRESS the title of the button. What the field has before and after is said.
#import <UIKit/UIKit.h>

static UIView *find(UIView *v, BOOL (^is)(UIView *)) {
    if (is(v)) return v;
    for (UIView *s in v.subviews) { UIView *f = find(s, is); if (f) return f; }
    return nil;
}
static UIWindow *window(void) {
    for (UIScene *s in UIApplication.sharedApplication.connectedScenes) if ([s isKindOfClass:UIWindowScene.class]) for (UIWindow *w in ((UIWindowScene *)s).windows) if (w.rootViewController) return w;
    return nil;
}
static UITextField *field(void) { return (id)find(window(), ^BOOL(UIView *v) { return [v isKindOfClass:UISearchTextField.class] && v.window; }); }
static void say(const char *when) {
    UITextField *f = field();
    fprintf(stderr, "letter: %s, words %s, put together %s, keyboard %s\n", when, f.text.UTF8String, f.markedTextRange ? "yes" : "no", f.isFirstResponder ? "yes" : "no");
}
static void after(double s, void (^what)(void)) { dispatch_after(dispatch_time(DISPATCH_TIME_NOW, s * NSEC_PER_SEC), dispatch_get_main_queue(), what); }

__attribute__((constructor)) static void begin(void) {
    after(4, ^{
        UITextField *f = field();
        [f becomeFirstResponder];
        NSString *letter = @(getenv("LETTER"));
        [f setMarkedText:letter selectedRange:NSMakeRange(letter.length, 0)];
        after(1, ^{
            say("before");
            NSString *title = @(getenv("PRESS"));
            UIButton *b = (id)find(window(), ^BOOL(UIView *v) { return [v isKindOfClass:UIButton.class] && [((UIButton *)v).configuration.title isEqual:title]; });
            [b sendActionsForControlEvents:UIControlEventTouchUpInside];
            after(2, ^{ say(b ? "after" : "no such button"); });
        });
    });
}
