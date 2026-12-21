// Original FarmForge single-scene adapter for the Godot 4.5.2 export, CC0-1.0.
// Godot's existing service creates/owns the window; attach it to UIKit's scene.
#import <UIKit/UIKit.h>

@interface GDTApplicationDelegate : NSObject <UIApplicationDelegate>
@property(class, readonly, strong) NSArray<NSObject<UIApplicationDelegate> *> *services;
@end

@interface FarmForgeSceneDelegate : NSObject <UIWindowSceneDelegate>
@property(nonatomic, strong) UIWindow *window;
@end

@implementation FarmForgeSceneDelegate
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
    if (![scene isKindOfClass:[UIWindowScene class]]) return;
    for (NSObject<UIApplicationDelegate> *service in GDTApplicationDelegate.services) {
        if (![service respondsToSelector:@selector(window)]) continue;
        UIWindow *window = service.window;
        if (window == nil) continue;
        self.window = window;
        window.windowScene = (UIWindowScene *)scene;
        window.frame = ((UIWindowScene *)scene).coordinateSpace.bounds;
        [window makeKeyAndVisible];
        break;
    }
    NSAssert(self.window != nil, @"Godot did not create its application window");
}
- (void)sceneDidBecomeActive:(UIScene *)scene {
    id<UIApplicationDelegate> delegate = UIApplication.sharedApplication.delegate;
    if ([delegate respondsToSelector:@selector(applicationDidBecomeActive:)])
        [delegate applicationDidBecomeActive:UIApplication.sharedApplication];
}
- (void)sceneWillResignActive:(UIScene *)scene {
    id<UIApplicationDelegate> delegate = UIApplication.sharedApplication.delegate;
    if ([delegate respondsToSelector:@selector(applicationWillResignActive:)])
        [delegate applicationWillResignActive:UIApplication.sharedApplication];
}
- (void)sceneWillEnterForeground:(UIScene *)scene {
    id<UIApplicationDelegate> delegate = UIApplication.sharedApplication.delegate;
    if ([delegate respondsToSelector:@selector(applicationWillEnterForeground:)])
        [delegate applicationWillEnterForeground:UIApplication.sharedApplication];
}
- (void)sceneDidEnterBackground:(UIScene *)scene {
    id<UIApplicationDelegate> delegate = UIApplication.sharedApplication.delegate;
    if ([delegate respondsToSelector:@selector(applicationDidEnterBackground:)])
        [delegate applicationDidEnterBackground:UIApplication.sharedApplication];
}
@end
