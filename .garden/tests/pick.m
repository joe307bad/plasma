// Answers the system's own picker for files.robot once it is up, as a person's choice would: nothing outside the app can
// tap in it, and it is a process of its own. Loaded into the app in a simulator. $PICK has the files, a line each; it
// waits until the test writes "go" in the file $PICK_TOLD, so that the picker can be photographed however long it takes to
// come. A number in there is how far down the page goes then. Without that
// file it waits $PICK_AFTER seconds. An empty $PICK is somebody who thinks better of it.
// From Photos, a file in a folder named Later takes three seconds to come, as from iCloud, and one in Gone never does.
#import <UIKit/UIKit.h>
#import <PhotosUI/PhotosUI.h>

// What Photos hands over, as far as it is asked here. The provider is the system's own.
@interface Found : NSObject
@property NSItemProvider *itemProvider;
@end
@implementation Found
@end

static NSItemProvider *provider(NSURL *u) {
    NSString *in = u.URLByDeletingLastPathComponent.lastPathComponent;
    if (![in isEqual:@"Later"] && ![in isEqual:@"Gone"]) return [[NSItemProvider alloc] initWithContentsOfURL:u];
    NSItemProvider *p = NSItemProvider.new;
    [p registerFileRepresentationForTypeIdentifier:@"public.png" fileOptions:0 visibility:NSItemProviderRepresentationVisibilityAll loadHandler:^NSProgress *(void (^done)(NSURL *, BOOL, NSError *)) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC), dispatch_get_global_queue(0, 0), ^{
            fprintf(stderr, "pick: %s now\n", in.UTF8String);
            if ([in isEqual:@"Gone"]) done(nil, NO, [NSError errorWithDomain:NSCocoaErrorDomain code:NSFileNoSuchFileError userInfo:nil]);
            else done(u, NO, nil);
        });
        return nil;
    }];
    return p;
}

static void answer(UIViewController *up, NSArray<NSURL *> *files) {
    if ([up isKindOfClass:PHPickerViewController.class]) {
        NSMutableArray *all = NSMutableArray.array;
        for (NSURL *u in files) { Found *f = Found.new; f.itemProvider = provider(u); [all addObject:f]; }
        PHPickerViewController *p = (id)up;
        fprintf(stderr, "pick: Photos, %lu\n", all.count);
        if (p.configuration.selection == PHPickerConfigurationSelectionOrdered) fprintf(stderr, "pick: numbered\n");
        [p.delegate picker:p didFinishPicking:all];
    } else {
        UIDocumentPickerViewController *p = (id)up;
        fprintf(stderr, "pick: Files, %lu\n", files.count);
        if (files.count) [p.delegate documentPicker:p didPickDocumentsAtURLs:files];
        [p dismissViewControllerAnimated:YES completion:nil];
    }
}

static NSString *told(void) { return [NSString stringWithContentsOfFile:@(getenv("PICK_TOLD") ?: "") encoding:NSUTF8StringEncoding error:nil] ?: @""; }

// The page is the largest thing that scrolls.
static UIScrollView *page(UIView *v) {
    UIScrollView *best = [v isKindOfClass:UIScrollView.class] && !v.hidden ? (id)v : nil;
    for (UIView *u in v.subviews) {
        UIScrollView *in = page(u);
        if (in && (!best || in.contentSize.height > best.contentSize.height)) best = in;
    }
    return best;
}
static void down(NSString *last) {
    NSString *now = told();
    if (now.integerValue > 0 && ![now isEqual:last]) for (UIScene *s in UIApplication.sharedApplication.connectedScenes) if ([s isKindOfClass:UIWindowScene.class]) {
        UIScrollView *p = page(((UIWindowScene *)s).keyWindow);
        CGFloat most = p.contentSize.height - p.bounds.size.height + p.adjustedContentInset.bottom;
        [p setContentOffset:CGPointMake(0, MIN(now.integerValue, MAX(most, 0))) animated:NO];
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC / 5), dispatch_get_main_queue(), ^{ down(now); });
}
static void wait_for_go(UIViewController *up, NSArray<NSURL *> *files) {
    if ([told() isEqual:@"go"]) { answer(up, files); down(@""); return; }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC / 5), dispatch_get_main_queue(), ^{ wait_for_go(up, files); });
}

static void look(void) {
    for (UIScene *s in UIApplication.sharedApplication.connectedScenes) if ([s isKindOfClass:UIWindowScene.class]) for (UIWindow *w in ((UIWindowScene *)s).windows) {
        UIViewController *up = w.rootViewController.presentedViewController;
        if (![up isKindOfClass:PHPickerViewController.class] && ![up isKindOfClass:UIDocumentPickerViewController.class]) continue;
        fprintf(stderr, "pick: up\n");
        NSMutableArray *files = NSMutableArray.array;
        for (NSString *p in [@(getenv("PICK") ?: "") componentsSeparatedByString:@"\n"]) if (p.length) [files addObject:[NSURL fileURLWithPath:p]];
        if (getenv("PICK_TOLD")) wait_for_go(up, files);
        else dispatch_after(dispatch_time(DISPATCH_TIME_NOW, atof(getenv("PICK_AFTER") ?: "1") * NSEC_PER_SEC), dispatch_get_main_queue(), ^{ answer(up, files); });
        return;
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC / 5), dispatch_get_main_queue(), ^{ look(); });
}
__attribute__((constructor)) static void begin(void) { dispatch_async(dispatch_get_main_queue(), ^{ look(); }); }
