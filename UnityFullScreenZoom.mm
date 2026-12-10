#import <UIKit/UIKit.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <substrate.h>

static void (*OriginalViewDidLayoutSubviews)(id, SEL);

static UIView *FindUnityView(UIView *view) {
    if (!view) return nil;
    NSString *name = NSStringFromClass([view class]);
    if ([name isEqualToString:@"UnityView"] || [name hasPrefix:@"UnityView"]) {
        return view;
    }
    for (UIView *child in view.subviews) {
        UIView *found = FindUnityView(child);
        if (found) return found;
    }
    return nil;
}

static void SetFullScreenZoom(id self) {
    UIViewController *controller = (UIViewController *)self;
    UIView *root = controller.view;
    UIView *unity = FindUnityView(root);
    if (!unity) unity = root;

    CGRect screenBounds = [UIScreen mainScreen].bounds;
    CGFloat zoom = 1.08; // léger zoom pour recouvrir les bandes noires

    // Utiliser les bounds/center plutôt que frame avec une transform active.
    unity.transform = CGAffineTransformIdentity;
    unity.bounds = (CGRect){CGPointZero, screenBounds.size};
    unity.center = CGPointMake(CGRectGetMidX(screenBounds), CGRectGetMidY(screenBounds));
    unity.transform = CGAffineTransformMakeScale(zoom, zoom);
    unity.clipsToBounds = NO;
}

static void HookedViewDidLayoutSubviews(id self, SEL selector) {
    if (OriginalViewDidLayoutSubviews) {
        OriginalViewDidLayoutSubviews(self, selector);
    }
    SetFullScreenZoom(self);
}

__attribute__((constructor))
static void UnityFullScreenZoomInit(void) {
    Class cls = objc_getClass("UnityViewControllerBase");
    if (!cls) return;
    MSHookMessageEx(cls,
                    @selector(viewDidLayoutSubviews),
                    (IMP)HookedViewDidLayoutSubviews,
                    (IMP *)&OriginalViewDidLayoutSubviews);
}
