#import <Foundation/Foundation.h>
#import <Metal/Metal.h>
#import <CoreGraphics/CoreGraphics.h>
#import <objc/runtime.h>

typedef id (*InitDevIMP)(id, SEL, id<MTLDevice>);
typedef id (*InitFrameDevIMP)(id, SEL, CGRect, id<MTLDevice>);
typedef void (*SetDevIMP)(id, SEL, id<MTLDevice>);
typedef id<MTLDevice> (*PrefDevIMP)(id, SEL);
typedef void (*SetFmtIMP)(id, SEL, NSUInteger);

static InitDevIMP g_orig_loader_init = NULL;
static InitFrameDevIMP g_orig_mtkview_init = NULL;
static SetDevIMP g_orig_mtkview_setdev = NULL;
static PrefDevIMP g_orig_mtkview_prefdev = NULL;
static SetDevIMP g_orig_layer_setdev = NULL;
static PrefDevIMP g_orig_layer_prefdev = NULL;
static SetFmtIMP g_orig_view_setfmt = NULL;
static SetFmtIMP g_orig_layer_setfmt = NULL;
static SetFmtIMP g_orig_desc_setfmt = NULL;
static SetFmtIMP g_orig_pipe_setfmt = NULL;

static id<MTLDevice> fallback_dev(void) { return MTLCreateSystemDefaultDevice(); }
static NSUInteger fix_fmt(NSUInteger fmt) { return (fmt == 94) ? 80 : fmt; }

static id hook_loader_init(id s, SEL c, id<MTLDevice> d) { return g_orig_loader_init(s, c, d ? d : fallback_dev()); }
static id hook_mtkview_init(id s, SEL c, CGRect f, id<MTLDevice> d) { return g_orig_mtkview_init(s, c, f, d ? d : fallback_dev()); }
static void hook_mtkview_setdev(id s, SEL c, id<MTLDevice> d) { g_orig_mtkview_setdev(s, c, d ? d : fallback_dev()); }
static id<MTLDevice> hook_mtkview_prefdev(id s, SEL c) { id<MTLDevice> d = g_orig_mtkview_prefdev(s, c); return d ? d : fallback_dev(); }
static void hook_layer_setdev(id s, SEL c, id<MTLDevice> d) { g_orig_layer_setdev(s, c, d ? d : fallback_dev()); }
static id<MTLDevice> hook_layer_prefdev(id s, SEL c) { id<MTLDevice> d = g_orig_layer_prefdev(s, c); return d ? d : fallback_dev(); }

static void hook_view_setfmt(id s, SEL c, NSUInteger fmt) { g_orig_view_setfmt(s, c, fix_fmt(fmt)); }
static void hook_layer_setfmt(id s, SEL c, NSUInteger fmt) { g_orig_layer_setfmt(s, c, fix_fmt(fmt)); }
static void hook_desc_setfmt(id s, SEL c, NSUInteger fmt) { g_orig_desc_setfmt(s, c, fix_fmt(fmt)); }
static void hook_pipe_setfmt(id s, SEL c, NSUInteger fmt) { g_orig_pipe_setfmt(s, c, fix_fmt(fmt)); }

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
        Method m4 = class_getInstanceMethod(viewCls, NSSelectorFromString(@"setColorPixelFormat:"));
        if (m4) { g_orig_view_setfmt = (SetFmtIMP)method_getImplementation(m4); method_setImplementation(m4, (IMP)hook_view_setfmt); }
    }
    Class layerCls = NSClassFromString(@"CAMetalLayer");
    if (layerCls) {
        Method m1 = class_getInstanceMethod(layerCls, NSSelectorFromString(@"setDevice:"));
        if (m1) { g_orig_layer_setdev = (SetDevIMP)method_getImplementation(m1); method_setImplementation(m1, (IMP)hook_layer_setdev); }
        Method m2 = class_getInstanceMethod(layerCls, NSSelectorFromString(@"preferredDevice"));
        if (m2) { g_orig_layer_prefdev = (PrefDevIMP)method_getImplementation(m2); method_setImplementation(m2, (IMP)hook_layer_prefdev); }
        Method m3 = class_getInstanceMethod(layerCls, NSSelectorFromString(@"setPixelFormat:"));
        if (m3) { g_orig_layer_setfmt = (SetFmtIMP)method_getImplementation(m3); method_setImplementation(m3, (IMP)hook_layer_setfmt); }
    }
    Class descCls = NSClassFromString(@"MTLTextureDescriptorInternal");
    if (!descCls) descCls = NSClassFromString(@"MTLTextureDescriptor");
    if (descCls) {
        Method m = class_getInstanceMethod(descCls, NSSelectorFromString(@"setPixelFormat:"));
        if (m) { g_orig_desc_setfmt = (SetFmtIMP)method_getImplementation(m); method_setImplementation(m, (IMP)hook_desc_setfmt); }
    }
    Class pipeCls = NSClassFromString(@"MTLRenderPipelineColorAttachmentDescriptorInternal");
    if (!pipeCls) pipeCls = NSClassFromString(@"MTLRenderPipelineColorAttachmentDescriptor");
    if (pipeCls) {
        Method m = class_getInstanceMethod(pipeCls, NSSelectorFromString(@"setPixelFormat:"));
        if (m) { g_orig_pipe_setfmt = (SetFmtIMP)method_getImplementation(m); method_setImplementation(m, (IMP)hook_pipe_setfmt); }
    }
}
