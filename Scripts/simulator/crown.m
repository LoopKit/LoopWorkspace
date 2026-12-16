// Turns a watch Simulator's Digital Crown from the Mac, with the event Simulator.app sends when the
// pointer scrolls over the crown. Built and run by simlink.sh.
//
//   crown <udid> <points> [steps] [seconds]
//
// <points> is a scroll distance, as from a Mac scroll wheel; positive scrolls down (and raises a
// crown-driven value). It is sent as <steps> events spread over <seconds>.
#import <Foundation/Foundation.h>
#import <dlfcn.h>
#import <objc/message.h>

int main(int argc, char **argv) {
    @autoreleasepool {
        if (argc < 3) { fprintf(stderr, "usage: crown <udid> <points> [steps] [seconds]\n"); return 2; }
        NSString *udid = @(argv[1]).uppercaseString;
        double points = atof(argv[2]);
        int steps = argc > 3 ? MAX(atoi(argv[3]), 1) : 1;
        double seconds = argc > 4 ? atof(argv[4]) : 0;

        NSString *dev = @"/Applications/Xcode.app/Contents/Developer";
        FILE *p = popen("xcode-select -p", "r");
        char buf[1024];
        if (p && fgets(buf, sizeof buf, p)) dev = [@(buf) stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if (p) pclose(p);

        if (!dlopen("/Library/Developer/PrivateFrameworks/CoreSimulator.framework/CoreSimulator", RTLD_NOW)) { fprintf(stderr, "%s\n", dlerror()); return 1; }
        NSString *sk = [dev stringByAppendingPathComponent:@"../SharedFrameworks/SimulatorKit.framework/SimulatorKit"];
        void *h = dlopen(sk.fileSystemRepresentation, RTLD_NOW);
        if (!h) { fprintf(stderr, "%s\n", dlerror()); return 1; }
        void *(*crownEvent)(double) = dlsym(h, "IndigoHIDMessageForDigitalCrownEvent");
        if (!crownEvent) { fprintf(stderr, "no IndigoHIDMessageForDigitalCrownEvent in SimulatorKit\n"); return 1; }

        NSError *err = nil;
        id ctx = ((id (*)(id, SEL, id, NSError **))objc_msgSend)(NSClassFromString(@"SimServiceContext"),
            NSSelectorFromString(@"sharedServiceContextForDeveloperDir:error:"), dev, &err);
        id set = ((id (*)(id, SEL, NSError **))objc_msgSend)(ctx, NSSelectorFromString(@"defaultDeviceSetWithError:"), &err);
        id device = nil;
        for (id d in [set valueForKey:@"devices"])
            if ([[[d valueForKey:@"UDID"] UUIDString] isEqualToString:udid]) device = d;
        if (!device) { fprintf(stderr, "no Simulator %s\n", argv[1]); return 1; }

        id client = ((id (*)(id, SEL, id, NSError **))objc_msgSend)(
            [NSClassFromString(@"_TtC12SimulatorKit24SimDeviceLegacyHIDClient") alloc],
            NSSelectorFromString(@"initWithDevice:error:"), device, &err);
        if (!client) { fprintf(stderr, "HID client: %s\n", err.description.UTF8String); return 1; }

        dispatch_queue_t q = dispatch_queue_create("crown", DISPATCH_QUEUE_SERIAL);
        dispatch_semaphore_t sent = dispatch_semaphore_create(0);
        __block int failed = 0;
        for (int i = 0; i < steps; i++) {
            ((void (*)(id, SEL, void *, BOOL, id, id))objc_msgSend)(client,
                NSSelectorFromString(@"sendWithMessage:freeWhenDone:completionQueue:completion:"), crownEvent(points / steps), YES, q,
                ^(NSError *e) {
                    if (e) { failed = 1; fprintf(stderr, "send: %s\n", e.description.UTF8String); }
                    dispatch_semaphore_signal(sent);
                });
            dispatch_semaphore_wait(sent, DISPATCH_TIME_FOREVER);
            if (i + 1 < steps) usleep((useconds_t)(seconds / steps * 1e6));
        }
        return failed;
    }
}
