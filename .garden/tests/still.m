// Has the app find Reduce Motion on, which stays as it is in System Settings.
#import <AppKit/AppKit.h>
#import <objc/runtime.h>

__attribute__((constructor)) static void begin(void) {
    method_setImplementation(class_getInstanceMethod(NSWorkspace.class, @selector(accessibilityDisplayShouldReduceMotion)), imp_implementationWithBlock(^(id w) { return YES; }));
}
