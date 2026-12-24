#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Wraps macOS 27's undocumented "assessment mode" menu bar allowlist: while one of these
/// is active, only the named apps' icons (and Apple's own) are drawn. macOS drops it by
/// itself if this process exits, so icons can't get stuck hidden.
@interface MenuBarConcealment : NSObject
@property (class, readonly) BOOL isAvailable;
- (void)activateAllowing:(NSArray<NSString *> *)bundleIDs
              completion:(void (^)(NSString *_Nullable error))completion NS_SWIFT_NAME(activate(allowing:completion:));
- (void)invalidate;
@end

NS_ASSUME_NONNULL_END
