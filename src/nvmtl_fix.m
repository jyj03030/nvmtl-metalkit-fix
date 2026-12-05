#import <Foundation/Foundation.h>
#import <Metal/Metal.h>
#import <CoreGraphics/CoreGraphics.h>
#import <objc/runtime.h>

typedef id (*InitDevIMP)(id, SEL, id<MTLDevice>);
typedef id (*InitFrameDevIMP)(id, SEL, CGRect, id<MTLDevice>);
typedef void (*SetDevIMP)(id, SEL, id<MTLDevice>);
typedef id<MTLDevice> (*PrefDevIMP)(id, SEL);

static InitDevIMP g_orig_loader_init = NULL;
static InitFrameDevIMP g_orig_mtkview_init = NULL;
static SetDevIMP g_orig_mtkview_setdev = NULL;
static PrefDevIMP g_orig_mtkview_prefdev = NULL;
static SetDevIMP g_orig_layer_setdev = NULL;
static PrefDevIMP g_orig_layer_prefdev = NULL;

static id<MTLDevice> fallback_dev(const char *tag) {
    id<MTLDevice> d = MTLCreateSystemDefaultDevice();
    return d;
}

static id hook_loader_init(id self, SEL _cmd, id<MTLDevice> dev) {
    if (!dev) dev = fallback_dev("MTKTextureLoader initWithDevice");
    return g_orig_loader_init(self, _cmd, dev);
}

static id hook_mtkview_init(id self, SEL _cmd, CGRect frame, id<MTLDevice> dev) {
    if (!dev) dev = fallback_dev("MTKView initWithFrame:device");
    return g_orig_mtkview_init(self, _cmd, frame, dev);
}

static void hook_mtkview_setdev(id self, SEL _cmd, id<MTLDevice> dev) {
    if (!dev) dev = fallback_dev("MTKView setDevice");
    g_orig_mtkview_setdev(self, _cmd, dev);
}

static id<MTLDevice> hook_mtkview_prefdev(id self, SEL _cmd) {
    id<MTLDevice> dev = g_orig_mtkview_prefdev(self, _cmd);
    if (!dev) dev = fallback_dev("MTKView preferredDevice");
    return dev;
}

static void hook_layer_setdev(id self, SEL _cmd, id<MTLDevice> dev) {
    if (!dev) dev = fallback_dev("CAMetalLayer setDevice");
    g_orig_layer_setdev(self, _cmd, dev);
}

static id<MTLDevice> hook_layer_prefdev(id self, SEL _cmd) {
    id<MTLDevice> dev = g_orig_layer_prefdev(self, _cmd);
    if (!dev) dev = fallback_dev("CAMetalLayer preferredDevice");
    return dev;
}

__attribute__((constructor))
static void nvmtl_fix_init(void) {
    Class loaderCls = NSClassFromString(@"MTKTextureLoader");
    if (loaderCls) {
        Method m = class_getInstanceMethod(loaderCls, NSSelectorFromString(@"initWithDevice:"));
        if (m) { g_orig_loader_init = (InitDevIMP)method_getImplementation(m); method_setImplementation(m, (IMP)hook_loader_init); }
    }
    Class viewCls = NSClassFromString(@"MTKView");
    if (viewCls) {
        Method m1 = class_getInstanceMethod(viewCls, NSSelectorFromString(@"initWithFrame:device:"));
        if (m1) { g_orig_mtkview_init = (InitFrameDevIMP)method_getImplementation(m1); method_setImplementation(m1, (IMP)hook_mtkview_init); }
        Method m2 = class_getInstanceMethod(viewCls, NSSelectorFromString(@"setDevice:"));
        if (m2) { g_orig_mtkview_setdev = (SetDevIMP)method_getImplementation(m2); method_setImplementation(m2, (IMP)hook_mtkview_setdev); }
        Method m3 = class_getInstanceMethod(viewCls, NSSelectorFromString(@"preferredDevice"));
        if (m3) { g_orig_mtkview_prefdev = (PrefDevIMP)method_getImplementation(m3); method_setImplementation(m3, (IMP)hook_mtkview_prefdev); }
    }
    Class layerCls = NSClassFromString(@"CAMetalLayer");
    if (layerCls) {
        Method m1 = class_getInstanceMethod(layerCls, NSSelectorFromString(@"setDevice:"));
        if (m1) { g_orig_layer_setdev = (SetDevIMP)method_getImplementation(m1); method_setImplementation(m1, (IMP)hook_layer_setdev); }
        Method m2 = class_getInstanceMethod(layerCls, NSSelectorFromString(@"preferredDevice"));
        if (m2) { g_orig_layer_prefdev = (PrefDevIMP)method_getImplementation(m2); method_setImplementation(m2, (IMP)hook_layer_prefdev); }
    }
}
