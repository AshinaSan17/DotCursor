#import <Cocoa/Cocoa.h>
#import <dlfcn.h>
#include <sys/sysctl.h>
// Private WindowServer cursor entry points. Keep all ABI handling in this bridge.
static inline int dcConnection(void) {
    int (*f)(void) = dlsym(RTLD_DEFAULT, "CGSMainConnectionID");
    return f ? f() : 0;
}
static inline bool dcAvailable(void) {
    return dlsym(RTLD_DEFAULT, "CGSCopyRegisteredCursorImages") &&
           dlsym(RTLD_DEFAULT, "CGSRegisterCursorWithImages") &&
           dlsym(RTLD_DEFAULT, "CoreCursorCopyImages") && dcConnection();
}
static inline NSString *dcSession(void) {
    char uuid[128] = {0};
    size_t len = sizeof(uuid);
    if (sysctlbyname("kern.bootsessionuuid", uuid, &len, NULL, 0))
        return @"";
    NSDictionary *info = CFBridgingRelease(CGSessionCopyCurrentDictionary());
    return [NSString stringWithFormat:@"%s/%@", uuid, info[@"kCGSSessionIDKey"] ?: @0];
}
static inline NSArray *dcImages(const char *key, int coreID, CGSize *size, CGPoint *pt,
                                NSUInteger *count, double *delay) {
    int (*copyNamed)(int, const char *, CGSize *, CGPoint *, NSUInteger *, CGFloat *,
                     CFArrayRef *) = dlsym(RTLD_DEFAULT, "CGSCopyRegisteredCursorImages");
    int (*copyCore)(int, int, CFArrayRef *, CGSize *, CGPoint *, NSUInteger *, CGFloat *) =
        dlsym(RTLD_DEFAULT, "CoreCursorCopyImages");
    CFArrayRef images = NULL;
    int cid = dcConnection();
    if (!cid || !copyNamed || !copyCore)
        return nil;
    int result = copyNamed(cid, key, size, pt, count, delay, &images);
    if (result && coreID >= 0 && coreID < 44 && !images)
        result = copyCore(cid, coreID, &images, size, pt, count, delay);
    if (result || !images)
        return nil;
    return CFBridgingRelease(images);
}
static inline int dcSubmit(const char *key, bool global, CGSize size, CGPoint pt, NSUInteger n,
                           double delay, NSArray *images) {
    int (*set)(int, const char *, bool, bool, CGSize, CGPoint, NSUInteger, CGFloat, CFArrayRef,
               int *) = dlsym(RTLD_DEFAULT, "CGSRegisterCursorWithImages");
    int cid = dcConnection(), seed = 0;
    if (!cid || !set || !key)
        return -1;
    return set(cid, key, global, global, size, pt, n, delay, (__bridge CFArrayRef)images, &seed);
}
static inline void dcRefresh(void) {
    int (*f)(int, int) = dlsym(RTLD_DEFAULT, "CGSSetSystemDefinedCursor");
    if (f && dcConnection())
        f(dcConnection(), 0);
}
