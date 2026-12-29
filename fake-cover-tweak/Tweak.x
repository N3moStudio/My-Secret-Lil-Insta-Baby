#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "FakeNotesViewController.h"

// Sideloaded apps run on stock iOS, where CydiaSubstrate/MobileSubstrate does
// not exist. This tweak is therefore self-contained:
//
//   * The cover is a dedicated overlay UIWindow at a level just below the
//     status bar. It sits above every normal Instagram window (so existing
//     modals, alerts or root-view-controller swaps cannot hide it), but the
//     real status bar stays visible above the cover, just like in Notes.
//     Its root is a UINavigationController whose root is
//     FakeNotesViewController.
//   * The shake gesture is handled by adding an override of
//     -[UIViewController motionEnded:withEvent:] to UIViewController at
//     runtime, so UIResponder and unrelated classes are left untouched.
//   * Logos is only used for the %ctor entry point. No %hook blocks exist, so
//     Logos does not emit a CydiaSubstrate dependency and the built dylib
//     loads from @executable_path/FakeCover.dylib with no extra libraries.

static UIWindow *gCoverWindow = nil;
static __weak UIWindow *gHostWindow = nil;
static IMP gOrigMotionEnded = NULL;

typedef void (*FakeCoverMotionEndedIMP)(__unsafe_unretained id, SEL, UIEventSubtype, UIEvent *);

static void FakeCoverRunOnMain(dispatch_block_t block) {
    if (NSThread.isMainThread) {
        block();
    } else {
        dispatch_async(dispatch_get_main_queue(), block);
    }
}

// Returns the UIWindowScene that is currently frontmost (foreground active),
// or any connected window scene as a fallback while the app is launching.
static UIWindowScene *FakeCoverScene(void) {
    UIWindowScene *fallback = nil;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) continue;
        UIWindowScene *windowScene = (UIWindowScene *)scene;
        if (windowScene.activationState == UISceneActivationStateForegroundActive) {
            return windowScene;
        }
        if (!fallback) fallback = windowScene;
    }
    return fallback;
}

// Finds the visible, non-cover window Instagram is using, preferring the key
// window. Returns nil if Instagram has not created its window yet.
static UIWindow *FakeCoverHostWindow(UIWindowScene *scene) {
    UIWindow *best = nil;
    for (UIWindow *window in scene.windows) {
        if (window == gCoverWindow) continue;
        if (window.hidden || window.alpha <= 0.01) continue;
        if (window.isKeyWindow) return window;
        if (!best || window.windowLevel > best.windowLevel) best = window;
    }
    return best;
}

// Hides the cover and gives key-window status back to Instagram so the real
// app is revealed immediately (and can use the keyboard again). The hidden
// window keeps its Notes screen until the next cover; FakeCoverPresent always
// installs a fresh one, so nothing is torn down inside the unlock callback.
static void FakeCoverDismiss(void) {
    UIWindow *cover = gCoverWindow;
    if (!cover || cover.hidden) return;

    UIWindowScene *scene = cover.windowScene;
    cover.hidden = YES;

    UIWindow *host = gHostWindow;
    if (!host || host.hidden || host.windowScene != scene) {
        host = FakeCoverHostWindow(scene);
    }
    if (host) {
        [host makeKeyAndVisible];
    }
    gHostWindow = nil;
}

static void FakeCoverPresent(UIWindowScene *scene) {
    UIWindow *host = FakeCoverHostWindow(scene);
    if (host) {
        gHostWindow = host;
    }

    if (!gCoverWindow || gCoverWindow.windowScene != scene) {
        if (gCoverWindow) {
            gCoverWindow.hidden = YES;
            gCoverWindow.rootViewController = nil;
            gCoverWindow = nil;
        }
        UIWindow *window = [[UIWindow alloc] initWithWindowScene:scene];
        // UIWindowLevelNormal (0) < this window < UIWindowLevelStatusBar (1000):
        // it covers Instagram's windows while the real status bar stays on top.
        window.windowLevel = UIWindowLevelStatusBar - 1.0;
        window.backgroundColor = UIColor.systemGroupedBackgroundColor;
        gCoverWindow = window;
    }

    FakeNotesViewController *notes = [[FakeNotesViewController alloc] initWithStyle:UITableViewStyleInsetGrouped];
    notes.onUnlock = ^{
        FakeCoverDismiss();
    };

    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:notes];
    gCoverWindow.rootViewController = nav;
    gCoverWindow.hidden = NO;
    [gCoverWindow makeKeyAndVisible];
}

// Shows the Notes cover. Safe to call repeatedly: if the cover is already on
// screen, the existing Notes screen is kept as-is (so a shake while covered
// does not reset the user's place) and the cover window is simply kept key.
static void FakeCoverShow(void) {
    UIWindowScene *scene = FakeCoverScene();
    if (!scene) return;

    if (gCoverWindow && !gCoverWindow.hidden && gCoverWindow.windowScene == scene) {
        [gCoverWindow makeKeyAndVisible];
        return;
    }

    FakeCoverPresent(scene);
}

// On launch, the first window/scene can take a moment to appear. Try at the
// normal ~0.25s mark, then retry every 0.1s for up to 5 more seconds.
static void FakeCoverShowWithRetries(NSUInteger remainingAttempts) {
    FakeCoverRunOnMain(^{
        FakeCoverShow();
        BOOL covered = (gCoverWindow != nil && !gCoverWindow.hidden);
        if (!covered && remainingAttempts > 0) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                FakeCoverShowWithRetries(remainingAttempts - 1);
            });
        }
    });
}

static void FakeCoverMotionEnded(__unsafe_unretained id self, SEL _cmd, UIEventSubtype motion, UIEvent *event) {
    if (gOrigMotionEnded) {
        ((FakeCoverMotionEndedIMP)gOrigMotionEnded)(self, _cmd, motion, event);
    }
    if (motion == UIEventSubtypeMotionShake) {
        FakeCoverRunOnMain(^{
            FakeCoverShow();
        });
    }
}

static void FakeCoverInstallShakeHook(void) {
    Class cls = [UIViewController class];
    SEL sel = @selector(motionEnded:withEvent:);
    Method method = class_getInstanceMethod(cls, sel);
    if (!method) return;

    IMP replacement = (IMP)FakeCoverMotionEnded;
    gOrigMotionEnded = (IMP)method_getImplementation(method);

    // If UIViewController inherits the method from UIResponder, add an
    // override to UIViewController instead of patching UIResponder itself.
    if (!class_addMethod(cls, sel, replacement, method_getTypeEncoding(method))) {
        Method own = class_getInstanceMethod(cls, sel);
        gOrigMotionEnded = (IMP)method_setImplementation(own, replacement);
    }
}

%ctor {
    FakeCoverInstallShakeHook();

    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];

    [center addObserverForName:UIApplicationDidFinishLaunchingNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            FakeCoverShowWithRetries(50);
        });
    }];

    // Runs synchronously on the main thread, so the Notes cover is on screen
    // before iOS takes the app-switcher snapshot.
    [center addObserverForName:UIApplicationWillResignActiveNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        FakeCoverRunOnMain(^{
            FakeCoverShow();
        });
    }];

    // Second safety net in case the app is backgrounded without a preceding
    // resign-active notification.
    [center addObserverForName:UIApplicationDidEnterBackgroundNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        FakeCoverRunOnMain(^{
            FakeCoverShow();
        });
    }];

    // If Instagram (or anything else in the app) makes another window key while
    // the cover is up, take key status back so the cover keeps control of the
    // status bar and keyboard. Making the cover key again does not re-post for
    // this window, so this cannot loop.
    [center addObserverForName:UIWindowDidBecomeKeyNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        UIWindow *window = note.object;
        FakeCoverRunOnMain(^{
            UIWindow *cover = gCoverWindow;
            if (!cover || cover.hidden) return;
            if (window == cover) return;
            if (window.windowScene != cover.windowScene) return;
            [cover makeKeyAndVisible];
        });
    }];
}
