// Answers the system's own picker for files.robot once it is up, as a person's choice would: nothing outside the app can
// tap in it, and it is a process of its own. Loaded into the app in a simulator. $PICK has the files, a line each; it
// waits $PICK_AFTER seconds, so that the picker can be photographed. An empty $PICK is somebody who thinks better of it.
#import <UIKit/UIKit.h>
#import <PhotosUI/PhotosUI.h>

// What Photos hands over, as far as it is asked here. The provider is the system's own.
@interface Found : NSObject
@property NSItemProvider *itemProvider;
@end
@implementation Found
@end

static void answer(UIViewController *up, NSArray<NSURL *> *files) {
    if ([up isKindOfClass:PHPickerViewController.class]) {
        NSMutableArray *all = NSMutableArray.array;
        for (NSURL *u in files) { Found *f = Found.new; f.itemProvider = [[NSItemProvider alloc] initWithContentsOfURL:u]; [all addObject:f]; }
        PHPickerViewController *p = (id)up;
        fprintf(stderr, "pick: Photos, %lu\n", all.count);
        [p.delegate picker:p didFinishPicking:all];
    } else {
        UIDocumentPickerViewController *p = (id)up;
        fprintf(stderr, "pick: Files, %lu\n", files.count);
        if (files.count) [p.delegate documentPicker:p didPickDocumentsAtURLs:files];
        [p dismissViewControllerAnimated:YES completion:nil];
    }
}

static void look(void) {
    for (UIScene *s in UIApplication.sharedApplication.connectedScenes) if ([s isKindOfClass:UIWindowScene.class]) for (UIWindow *w in ((UIWindowScene *)s).windows) {
        UIViewController *up = w.rootViewController.presentedViewController;
        if (![up isKindOfClass:PHPickerViewController.class] && ![up isKindOfClass:UIDocumentPickerViewController.class]) continue;
        fprintf(stderr, "pick: up\n");
        NSMutableArray *files = NSMutableArray.array;
        for (NSString *p in [@(getenv("PICK") ?: "") componentsSeparatedByString:@"\n"]) if (p.length) [files addObject:[NSURL fileURLWithPath:p]];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, atof(getenv("PICK_AFTER") ?: "1") * NSEC_PER_SEC), dispatch_get_main_queue(), ^{ answer(up, files); });
        return;
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC / 5), dispatch_get_main_queue(), ^{ look(); });
}
__attribute__((constructor)) static void begin(void) { dispatch_async(dispatch_get_main_queue(), ^{ look(); }); }
