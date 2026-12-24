#import "MenuBarConcealment.h"
#import <dlfcn.h>

// Private classes from MenuBarClientCore, looked up at run time.
@interface MBAssessmentModeConfiguration : NSObject
- (instancetype)initWithAllowedSystemItems:(NSArray<NSNumber *> *)items
                  allowedBundleIdentifiers:(NSArray<NSString *> *)bundleIDs;
@end
@interface MBAssessmentModeAssertion : NSObject
- (void)activateWithConfiguration:(id)configuration completionHandler:(void (^)(id error))handler;
- (void)invalidate;
@end

static Class ConfigurationClass, AssertionClass;

@implementation MenuBarConcealment {
    MBAssessmentModeAssertion *_assertion;
}

+ (void)initialize {
    if (self != MenuBarConcealment.class) return;
    dlopen("/System/Library/PrivateFrameworks/MenuBarClientCore.framework/MenuBarClientCore", RTLD_NOW);
    ConfigurationClass = NSClassFromString(@"MBAssessmentModeConfiguration");
    AssertionClass = NSClassFromString(@"MBAssessmentModeAssertion");
}

+ (BOOL)isAvailable {
    return [ConfigurationClass instancesRespondToSelector:
                @selector(initWithAllowedSystemItems:allowedBundleIdentifiers:)]
        && [AssertionClass instancesRespondToSelector:@selector(activateWithConfiguration:completionHandler:)]
        && [AssertionClass instancesRespondToSelector:@selector(invalidate)];
}

- (void)activateAllowing:(NSArray<NSString *> *)bundleIDs completion:(void (^)(NSString *))completion {
    if (!MenuBarConcealment.isAvailable) {
        completion(@"This version of macOS doesn't support hiding menu bar icons this way.");
        return;
    }
    // 0–8 are Apple's own items (Wi-Fi, battery, clock, …); all stay visible.
    NSArray *systemItems = @[@0, @1, @2, @3, @4, @5, @6, @7, @8];
    @try {
        id configuration = [(MBAssessmentModeConfiguration *)[ConfigurationClass alloc]
            initWithAllowedSystemItems:systemItems allowedBundleIdentifiers:bundleIDs];
        _assertion = [[AssertionClass alloc] init];
        [_assertion activateWithConfiguration:configuration completionHandler:^(id error) {
            completion(error ? [error description] : nil);
        }];
    } @catch (NSException *e) {
        completion(e.reason ?: e.name);
    }
}

- (void)invalidate {
    [_assertion invalidate];
    _assertion = nil;
}

@end
