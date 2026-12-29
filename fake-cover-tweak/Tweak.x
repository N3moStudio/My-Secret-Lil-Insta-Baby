#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "FakeCover-Swift.h"

// Self-contained cover for a sideloaded Instagram (no CydiaSubstrate needed):
//  * Cover = overlay UIWindow at UIWindowLevelStatusBar - 1, so it sits above
//    every Instagram window while the real status bar stays visible above it.
//    Its root is a UIHostingController running the SwiftUI Notes UI in NotesUI/.
//  * Every unlock path ends in the onUnlock block - triple-tap the "Notes"
//    title, hold the top-right compose corner for 1.2 s, or the optional secret
//    phrase / hidden gesture from Folders > Settings - which hides the cover
//    and gives key status back to Instagram.
//  * Shake = runtime override of -[UIViewController motionEnded:withEvent:].
//  * Logos is only used for %ctor. No %hook blocks exist, so the dylib has no
//    substrate dependency and loads from @executable_path/FakeCover.dylib.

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

// Frontmost (or any) connected window scene; nil while none exists yet.
static UIWindowScene *FakeCoverScene(void) {
    UIWindowScene *fallback = nil;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) continue;
        UIWindowScene *windowScene = (UIWindowScene *)scene;
        if (windowScene.activationState == UISceneActivationStateForegroundActive) return windowScene;
        if (!fallback) fallback = windowScene;
    }
    return fallback;
}

// The visible non-cover window Instagram is using, preferring the key window.
static UIWindow *FakeCoverHostWindow(UIWindowScene *scene) {
    UIWindow *best = nil;
    for (UIWindow *window in scene.windows) {
        if (window == gCoverWindow || window.hidden || window.alpha <= 0.01) continue;
        if (window.isKeyWindow) return window;
        if (!best || window.windowLevel > best.windowLevel) best = window;
    }
    return best;
}

// Hides the cover and returns key status to Instagram. Nothing is torn down
// here; FakeCoverPresent installs a fresh cover next time.
static void FakeCoverDismiss(void) {
    UIWindow *cover = gCoverWindow;
    if (!cover || cover.hidden) return;

    UIWindowScene *scene = cover.windowScene;
    cover.hidden = YES;

    UIWindow *host = gHostWindow;
    if (!host || host.hidden || host.windowScene != scene) host = FakeCoverHostWindow(scene);
    if (host) [host makeKeyAndVisible];
    gHostWindow = nil;
}

static void FakeCoverPresent(UIWindowScene *scene) {
    UIWindow *host = FakeCoverHostWindow(scene);
    if (host) gHostWindow = host;

    if (!gCoverWindow || gCoverWindow.windowScene != scene) {
        if (gCoverWindow) {
            gCoverWindow.hidden = YES;
            gCoverWindow.rootViewController = nil;
            gCoverWindow = nil;
        }
        UIWindow *window = [[UIWindow alloc] initWithWindowScene:scene];
        // UIWindowLevelNormal (0) < this window < UIWindowLevelStatusBar (1000).
        window.windowLevel = UIWindowLevelStatusBar - 1.0;
        window.backgroundColor = UIColor.systemBackgroundColor;
        gCoverWindow = window;
    }

    // Fresh SwiftUI cover per presentation. onUnlock arrives on the main
    // actor; hop one main-queue turn so SwiftUI finishes its state update
    // before the window hides and Instagram becomes key again.
    __weak UIWindow *weakCover = gCoverWindow;
    UIViewController *cover = [FakeCoverNotesBridge makeCoverViewControllerWithOnUnlock:^{
        dispatch_async(dispatch_get_main_queue(), ^{
            if (weakCover == gCoverWindow) FakeCoverDismiss();
        });
    }];
    gCoverWindow.rootViewController = cover;
    gCoverWindow.hidden = NO;
    [gCoverWindow makeKeyAndVisible];
}

// Shows the cover. Idempotent: an already visible cover keeps its SwiftUI
// state (so shaking while covered does not reset the user's place).
static void FakeCoverShow(void) {
    UIWindowScene *scene = FakeCoverScene();
    if (!scene) return;
    if (gCoverWindow && !gCoverWindow.hidden && gCoverWindow.windowScene == scene) {
        [gCoverWindow makeKeyAndVisible];
        return;
    }
    FakeCoverPresent(scene);
}

// Launch: try at ~0.25 s, then every 0.1 s for up to 5 more seconds.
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
    if (gOrigMotionEnded) ((FakeCoverMotionEndedIMP)gOrigMotionEnded)(self, _cmd, motion, event);
    if (motion == UIEventSubtypeMotionShake) FakeCoverRunOnMain(^{ FakeCoverShow(); });
}

// Override on UIViewController itself (not UIResponder) so unrelated classes
// are untouched.
static void FakeCoverInstallShakeHook(void) {
    Class cls = [UIViewController class];
    SEL sel = @selector(motionEnded:withEvent:);
    Method method = class_getInstanceMethod(cls, sel);
    if (!method) return;
    IMP replacement = (IMP)FakeCoverMotionEnded;
    gOrigMotionEnded = (IMP)method_getImplementation(method);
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

    // Synchronous on the main thread, so the Notes cover is already up when
    // iOS takes the app-switcher snapshot.
    [center addObserverForName:UIApplicationWillResignActiveNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        FakeCoverRunOnMain(^{ FakeCoverShow(); });
    }];
    [center addObserverForName:UIApplicationDidEnterBackgroundNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        FakeCoverRunOnMain(^{ FakeCoverShow(); });
    }];

    // If another window becomes key while the cover is up, take key status
    // back so the cover keeps control of the status bar and keyboard.
    [center addObserverForName:UIWindowDidBecomeKeyNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        UIWindow *window = note.object;
        FakeCoverRunOnMain(^{
            UIWindow *cover = gCoverWindow;
            if (!cover || cover.hidden || window == cover || window.windowScene != cover.windowScene) return;
            [cover makeKeyAndVisible];
        });
    }];
}
