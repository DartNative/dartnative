// SaldoaProbe: measures an app from inside, the same way in every framework, with no test runner and no cable.
// Added to a signed copy of each app (addprobe.py). Launch with the environment PROBE="<label>;<step>;<step>..." and it plays the
// steps on a thread of its own, then writes Documents/probe-<label>.bin (a JSON header and the frames it kept). Without it, as when
// Apple's launch test opens the app, it plays what Documents/launches.txt says, "<folder>;<step>;<step>...", and writes
// Documents/<folder>/<time>.bin for each launch. Steps:
//   ready                    wait for a window on screen
//   wait <ms>                | mark <name>    note the processor time, memory and display frames so far
//   tap <x,y>                a finger down for 60 ms | hammer <x,y,period,for>   taps from now on, whatever the app is doing
//   drag <x,y0,y1,ms,hold>   a finger down, moved evenly, held, lifted (hold 0: a fling)
//   rec full | rec strip:<x,w,y,h> | rec off    keep what the system draws of the app, each new picture once, with its time
//   ticks on|off             note the display's frame counters at every refresh
//   serve                    the pages of the loading test, on 127.0.0.1:8787 inside the app; see tool/android/loading/server.py
//   threads                  from now on a mark also has each thread's time, by name
//   quit                     write and leave
#import <UIKit/UIKit.h>
#import <IOSurface/IOSurfaceRef.h>
#import <mach/mach.h>
#import <mach/mach_time.h>
#import <pthread.h>
#import <sys/sysctl.h>
#import <sys/time.h>
#import <sys/resource.h>
#import <dlfcn.h>
#import <arpa/inet.h>
#import <netinet/tcp.h>
#import <poll.h>
#import <sys/socket.h>
#import <stdatomic.h>

extern uint32_t CARenderServerGetFrameCounter(mach_port_t), CARenderServerGetDirtyFrameCount(mach_port_t);
extern long CARenderServerSnapshot(mach_port_t, NSDictionary *);
extern NSString *const kCASnapshotDestination, *const kCASnapshotTransform, *const kCASnapshotSizeWidth, *const kCASnapshotSizeHeight,
  *const kCASnapshotOriginX, *const kCASnapshotOriginY, *const kCASnapshotMode, *const kCASnapshotContextId, *const kCASnapshotDisplayName,
  *const kCASnapshotModeIncludeContextList, *const kCASnapshotContextList;
@interface NSObject (Contexts) + (NSArray *)allContexts; - (uint32_t)contextId; @end
struct rusage_info_v6_ { uint8_t uuid[16]; uint64_t user, system, pkg, inter, pageins, wired, resident, footprint, startt, exitt, cuser, csys, cpkg, cint, cpagein, celapsed, bread, bwritten,
  q[7], billed, serviced, logical, lifetime_max, instructions, cycles, benergy, senergy, interval_max, runnable, flags, uptime, systime2, pinst, pcyc, penergy, pus, psys, pad[14]; };
extern int proc_pid_rusage(int, int, void *);

static double perms; // ms per mach tick
static double now(void) { return mach_absolute_time() * perms; }
static double began; // the process's start, on the same clock
static NSMutableArray *events, *marks, *ticks; static NSMutableArray<NSDictionary *> *recs; static NSMutableData *frames;
static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;
static mach_port_t ours[8]; static int nours;
static _Atomic uint32_t touchContext; static _Atomic int recording, ticking;

static double ownTime(void) { // what the probe's own threads used, ms
  double t = 0;
  for (int i = 0; i < nours; i++) { thread_basic_info_data_t b; mach_msg_type_number_t n = THREAD_BASIC_INFO_COUNT;
    if (!thread_info(ours[i], THREAD_BASIC_INFO, (thread_info_t)&b, &n)) t += (b.user_time.seconds + b.system_time.seconds) * 1e3 + (b.user_time.microseconds + b.system_time.microseconds) / 1e3; }
  return t;
}
static bool byThread;
static NSDictionary *threadTimes(void) { // ms by thread name; threads without one together
  NSMutableDictionary *o = [NSMutableDictionary dictionary]; if (!byThread) return o; thread_act_array_t all; mach_msg_type_number_t n; if (task_threads(mach_task_self(), &all, &n)) return o;
  for (unsigned i = 0; i < n; i++) { thread_extended_info_data_t e; mach_msg_type_number_t k = THREAD_EXTENDED_INFO_COUNT;
    if (!thread_info(all[i], THREAD_EXTENDED_INFO, (thread_info_t)&e, &k)) { NSString *w = e.pth_name[0] ? @(e.pth_name) : i ? @"no name" : @"main"; o[w] = @([o[w] doubleValue] + (e.pth_user_time + e.pth_system_time) / 1e6); }
    mach_port_deallocate(mach_task_self(), all[i]); }
  vm_deallocate(mach_task_self(), (vm_address_t)all, n * sizeof(thread_t)); return o;
}
static void mark(NSString *name) {
  uint64_t raw[96] = {0}; proc_pid_rusage(getpid(), 6, raw); // uuid is two words, then the fields in the header's order
  task_vm_info_data_t v; mach_msg_type_number_t n = TASK_VM_INFO_COUNT; task_info(mach_task_self(), TASK_VM_INFO, (task_info_t)&v, &n);
  NSMutableArray *all = [NSMutableArray array]; for (int i = 2; i < 58; i++) [all addObject:@(raw[i])];
  double t = now(); pthread_mutex_lock(&lock);
  [marks addObject:@{@"name": name, @"t": @(t), @"cpu": @((raw[2] + raw[3]) * perms), @"own": @(ownTime()), @"footprint": @(v.phys_footprint), @"peak": @(v.ledger_phys_footprint_peak),
                     @"frame": @(CARenderServerGetFrameCounter(0)), @"dirty": @(CARenderServerGetDirtyFrameCount(0)), @"raw": all, @"threads": threadTimes()}];
  pthread_mutex_unlock(&lock);
}

// ── touches ──────────────────────────────────────────────────────────────────
typedef CFTypeRef (*Hand)(CFAllocatorRef, uint64_t, uint32_t, uint32_t, uint32_t, uint32_t, uint32_t, double, double, double, double, double, uint8_t, uint8_t, uint32_t);
typedef CFTypeRef (*Finger)(CFAllocatorRef, uint64_t, uint32_t, uint32_t, uint32_t, double, double, double, double, double, uint8_t, uint8_t, uint32_t);
static Hand makeHand; static Finger makeFinger; static void (*append)(CFTypeRef, CFTypeRef, uint32_t); static void (*setInteger)(CFTypeRef, uint32_t, long);
static void (*setFloat)(CFTypeRef, uint32_t, double); static void (*setInfo)(CFTypeRef, uint32_t, bool, bool, CFStringRef, double, float);
static void touch(double x, double y, int phase) { // 0 down, 1 moved, 2 up
  UIApplication *app = UIApplication.sharedApplication; uint32_t context = touchContext; if (!app || !context) return;
  uint8_t on = phase != 2; uint32_t mask = phase == 1 ? 4 : 3; uint64_t t = mach_absolute_time(); uint32_t digitizer = 11 << 16;
  CFTypeRef hand = makeHand(NULL, t, 3, 0, 0, mask, 0, 0, 0, 0, 0, 0, 0, on, 0); setInteger(hand, digitizer | 25, 1);
  CFTypeRef finger = makeFinger(NULL, t, 1, 2, mask, x, y, 0, 0, 0, on, on, 0); setFloat(finger, digitizer | 20, 0.04); setFloat(finger, digitizer | 21, 0.04);
  append(hand, finger, 0); setInfo(hand, context, false, false, NULL, 0, 0);
  ((void (*)(id, SEL, CFTypeRef))[app methodForSelector:NSSelectorFromString(@"_enqueueHIDEvent:")])(app, NSSelectorFromString(@"_enqueueHIDEvent:"), hand);
  CFRelease(finger); CFRelease(hand);
  pthread_mutex_lock(&lock); [events addObject:@[@(t * perms), @(phase), @(x), @(y)]]; pthread_mutex_unlock(&lock);
}
static void findWindow(void) { // on the main thread: the window a finger reaches
  UIWindow *best = nil;
  for (UIScene *s in UIApplication.sharedApplication.connectedScenes) if ([s isKindOfClass:UIWindowScene.class])
    for (UIWindow *w in ((UIWindowScene *)s).windows) if (!w.hidden && w.userInteractionEnabled && [w hitTest:CGPointMake(200, 780) withEvent:nil] && (!best || w.windowLevel >= best.windowLevel)) best = w;
  if (!best) best = UIApplication.sharedApplication.keyWindow;
  if (best) touchContext = [[best valueForKey:@"_contextId"] unsignedIntValue];
  UIApplication.sharedApplication.idleTimerDisabled = YES;
}
static void until(double t) { mach_wait_until((uint64_t)(t / perms)); }

// ── what the system draws ────────────────────────────────────────────────────
static NSString *how; // full | strip:x,w,y,h
static void *filmer(void *_) {
  pthread_setname_np("probe.film"); pthread_set_qos_class_self_np(QOS_CLASS_USER_INTERACTIVE, 0); ours[nours++] = mach_thread_self();
  NSString *is = nil; IOSurfaceRef s = NULL; int W = 0, H = 0, x = 0, y = 0; uint8_t *last = NULL, *cur = NULL; size_t size = 0; bool strip = false; double lastSeen = 0;
  while (1) {
    if (!recording) { is = nil; usleep(1000); continue; }
    @autoreleasepool {
      if (is != how) {
        is = how; strip = [is hasPrefix:@"strip"];
        if (strip) { NSArray *v = [[is substringFromIndex:6] componentsSeparatedByString:@","]; x = [v[0] intValue]; W = [v[1] intValue]; y = [v[2] intValue]; H = [v[3] intValue]; size = H * 2; }
        else { CGSize z = UIScreen.mainScreen.bounds.size; x = y = 0; W = (int)z.width / 4 * 4; H = (int)z.height / 4 * 4; size = W / 4 * H / 4; }
        if (s) CFRelease(s);
        s = IOSurfaceCreate((__bridge CFDictionaryRef)@{(id)kIOSurfaceWidth: @(W), (id)kIOSurfaceHeight: @(H), (id)kIOSurfaceBytesPerElement: @4, (id)kIOSurfacePixelFormat: @((uint32_t)'BGRA')});
        free(last); free(cur); last = calloc(1, size); cur = calloc(1, size); lastSeen = 0;
        [recs addObject:@{@"how": is, @"w": @(strip ? 2 : W / 4), @"h": @(strip ? H : H / 4), @"at": @(now()), @"frames": [NSMutableArray array], @"looks": [NSMutableArray array]}];
      }
      NSMutableArray *list = [NSMutableArray array]; for (id c in [NSClassFromString(@"CAContext") allContexts]) { uint32_t i = [c contextId]; if (i) [list addObject:@{kCASnapshotContextId: @(i)}]; }
      if (!list.count) { usleep(1000); continue; }
      IOSurfaceLock(s, 0, NULL); memset(IOSurfaceGetBaseAddress(s), 0, IOSurfaceGetAllocSize(s)); IOSurfaceUnlock(s, 0, NULL);
      double a = now();
      CARenderServerSnapshot(0, @{kCASnapshotMode: kCASnapshotModeIncludeContextList, kCASnapshotContextList: list, kCASnapshotDisplayName: @"LCD", kCASnapshotDestination: (__bridge id)s,
        kCASnapshotSizeWidth: @(W), kCASnapshotSizeHeight: @(H), kCASnapshotOriginX: @(x), kCASnapshotOriginY: @(y)});
      double b = now();
      IOSurfaceLock(s, kIOSurfaceLockReadOnly, NULL); const uint8_t *p = IOSurfaceGetBaseAddress(s); size_t row = IOSurfaceGetBytesPerRow(s);
      for (int j = 0; j < H; j++) { const uint8_t *q = p + j * row;
        if (strip) { int sum = 0, bare = 0; for (int i = 0; i < W; i++, q += 4) { sum += (q[0] + 2 * q[1] + q[2]) / 4; bare += q[0] > 200 && q[1] < 60 && q[2] > 200; } cur[j * 2] = sum / W; cur[j * 2 + 1] = bare * 255 / W; }
        else if (j % 4 == 0) for (int i = 0; i < W / 4; i++) { // one grey for each four by four points
          int sum = 0; for (int k = 0; k < 4; k++) { const uint8_t *m = q + k * row + i * 16; for (int l = 0; l < 4; l++, m += 4) sum += (m[0] * 29 + m[1] * 150 + m[2] * 77) >> 8; }
          cur[j / 4 * (W / 4) + i] = sum / 16; } }
      IOSurfaceUnlock(s, kIOSurfaceLockReadOnly, NULL);
      pthread_mutex_lock(&lock); NSDictionary *r = recs.lastObject; [r[@"looks"] addObject:@(a)];
      if (!lastSeen || memcmp(last, cur, size)) { [r[@"frames"] addObject:@[@(a), @(b), @(lastSeen), @(frames.length)]]; [frames appendBytes:cur length:size]; memcpy(last, cur, size); }
      lastSeen = a; pthread_mutex_unlock(&lock);
      double next = a + 3; if (now() < next) until(next);
    }
  }
}

// ── the display's refreshes, and its full rate while a finger is down ────────
@interface SaldoaProbeTicker : NSObject @end
@implementation SaldoaProbeTicker
- (void)tick:(CADisplayLink *)l {
  if (!ticking) return;
  pthread_mutex_lock(&lock); [ticks addObject:@[@(l.timestamp * 1e3), @(CARenderServerGetFrameCounter(0)), @(CARenderServerGetDirtyFrameCount(0))]]; pthread_mutex_unlock(&lock);
}
@end
static CADisplayLink *link120;
// A finger on the glass wakes the display, and with it the system's own delivery of events, to 120 a second. A played one does not, so while
// one is down (and after it until "lift") an empty link at that rate stands on the main thread, in every app.
@interface SaldoaProbeFinger : NSObject @end
@implementation SaldoaProbeFinger - (void)tick:(CADisplayLink *)l {} @end
static CADisplayLink *finger120;
static void fingerNear(bool yes) { dispatch_async(dispatch_get_main_queue(), ^{
  if (!finger120) { finger120 = [CADisplayLink displayLinkWithTarget:[SaldoaProbeFinger new] selector:@selector(tick:)]; finger120.preferredFrameRateRange = CAFrameRateRangeMake(120, 120, 120); [finger120 addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes]; }
  finger120.paused = !yes; }); }
static void *ticker(void *_) {
  pthread_setname_np("probe.ticks"); pthread_set_qos_class_self_np(QOS_CLASS_USER_INTERACTIVE, 0); ours[nours++] = mach_thread_self();
  @autoreleasepool { link120 = [CADisplayLink displayLinkWithTarget:[SaldoaProbeTicker new] selector:@selector(tick:)];
    link120.preferredFrameRateRange = CAFrameRateRangeMake(120, 120, 120); link120.paused = YES; [link120 addToRunLoop:NSRunLoop.currentRunLoop forMode:NSRunLoopCommonModes]; [NSRunLoop.currentRunLoop addPort:[NSPort port] forMode:NSRunLoopCommonModes]; }
  while (1) @autoreleasepool { [NSRunLoop.currentRunLoop runMode:NSDefaultRunLoopMode beforeDate:NSDate.distantFuture]; }
}

// ── the main thread's turns, for looking inside a frame (step: turns on) ─────
#import <objc/runtime.h>
static NSMutableArray *turns; static _Atomic int turning; static void (*sendWas)(id, SEL, UIEvent *);
static void note(NSString *what) { if (!turning) return; [turns addObject:@[@(now() - began), what]]; }
static void passEvent(id me, SEL s, UIEvent *e) { note(@"event {"); sendWas(me, s, e); note(@"} event"); }
static void watchTurns(void) {
  turns = [NSMutableArray new]; Method m = class_getInstanceMethod(UIApplication.class, @selector(sendEvent:)); sendWas = (void *)method_getImplementation(m); method_setImplementation(m, (IMP)passEvent);
  for (int k = 0; k < 2; k++) { CFRunLoopObserverRef o = CFRunLoopObserverCreateWithHandler(NULL, kCFRunLoopAllActivities, true, k ? LONG_MAX : LONG_MIN, ^(CFRunLoopObserverRef o, CFRunLoopActivity a) {
      if (a == kCFRunLoopBeforeWaiting) note(k ? @"sleep" : @"idle {"); else if (a == kCFRunLoopAfterWaiting && !k) note(@"wake"); else if (a == kCFRunLoopBeforeTimers && !k) note(@"timers"); else if (a == kCFRunLoopBeforeSources && !k) note(@"sources"); });
    CFRunLoopAddObserver(CFRunLoopGetMain(), o, kCFRunLoopCommonModes); }
  Method c = class_getClassMethod(CATransaction.class, NSSelectorFromString(@"addCommitHandler:forPhase:"));
  if (c) { void (*add)(id, SEL, id, int) = (void *)method_getImplementation(c); __block void (^__weak again)(void); void (^arm)(void) = ^{ // each commit: laid out, drawn, sent
      add(CATransaction.class, method_getName(c), ^{ note(@"commit {"); }, 0); add(CATransaction.class, method_getName(c), ^{ note(@"} commit"); void (^a)(void) = again; if (a) dispatch_async(dispatch_get_main_queue(), a); }, 2); };
    static id keep; keep = [arm copy]; again = keep; arm(); }
}

// ── a sampler of the main thread (step: prof on|off) ─────────────────────────
#import <mach-o/dyld.h>
#import <mach-o/loader.h>
static mach_port_t mainPort; static uintptr_t stackLow, stackHigh; static _Atomic int profiling; static uint64_t *pcs; static size_t npcs; static const size_t maxpcs = 6000000;
#define BARE(p) ((p) & 0x7FFFFFFFFFull)
static void *sampler(void *_) {
  pthread_setname_np("probe.prof"); pthread_set_qos_class_self_np(QOS_CLASS_USER_INTERACTIVE, 0); ours[nours++] = mach_thread_self();
  while (1) {
    if (!profiling) { usleep(500); continue; }
    double t = now(); arm_thread_state64_t r; mach_msg_type_number_t n = ARM_THREAD_STATE64_COUNT; uint64_t stack[160]; int k = 0;
    if (thread_suspend(mainPort) == KERN_SUCCESS) {
      if (!thread_get_state(mainPort, ARM_THREAD_STATE64, (thread_state_t)&r, &n)) {
        stack[k++] = BARE(arm_thread_state64_get_pc(r)); uint64_t lr = BARE(arm_thread_state64_get_lr(r)); uintptr_t fp = BARE(arm_thread_state64_get_fp(r)); stack[k++] = lr;
        while (k < 158 && fp >= stackLow && fp + 16 <= stackHigh && !(fp & 7)) { uint64_t next = BARE(((uint64_t *)fp)[0]), ret = BARE(((uint64_t *)fp)[1]); if (ret) stack[k++] = ret; if (next <= fp) break; fp = next; }
      }
      thread_resume(mainPort);
    }
    if (k > 2 && npcs + k + 2 < maxpcs) { pcs[npcs++] = (uint64_t)((t - began) * 1000) | (1ull << 63); memcpy(pcs + npcs, stack, k * 8); npcs += k; }
    until(t + .25);
  }
}
static int byAddress(const void *a, const void *b) { uint64_t x = *(uint64_t *)a, y = *(uint64_t *)b; return x < y ? -1 : x > y; }
static void writeProfile(NSString *label) {
  // Names for the system's own code, which only the phone knows: exported names, and every Objective-C method's address.
  typedef struct { uint64_t at; Class c; SEL s; bool meta; } M; size_t cap = 1 << 20, nm = 0; M *ms = malloc(cap * sizeof(M)); unsigned nc = 0; Class *cs = objc_copyClassList(&nc);
  for (unsigned i = 0; i < nc; i++) for (int meta = 0; meta < 2; meta++) { unsigned k = 0; Method *l = class_copyMethodList(meta ? object_getClass(cs[i]) : cs[i], &k);
      for (unsigned j = 0; j < k && nm < cap; j++) ms[nm++] = (M){BARE((uint64_t)method_getImplementation(l[j])), cs[i], method_getName(l[j]), meta}; free(l); }
  qsort(ms, nm, sizeof(M), byAddress);
  NSMutableDictionary *names = [NSMutableDictionary new]; NSMutableSet *seen = [NSMutableSet new];
  for (size_t i = 0; i < npcs; i++) if (!(pcs[i] >> 63)) [seen addObject:@(pcs[i])];
  for (NSNumber *a in seen) { uint64_t p = a.unsignedLongLongValue; Dl_info d = {0}; dladdr((void *)p, &d); if (!d.dli_fname) continue;
    const char *lib = strrchr(d.dli_fname, '/'); lib = lib ? lib + 1 : d.dli_fname; bool app = strstr(d.dli_fname, "/Application/") != NULL;
    size_t lo = 0, hi = nm; while (lo < hi) { size_t m = (lo + hi) / 2; if (ms[m].at <= p) lo = m + 1; else hi = m; }
    uint64_t sym = d.dli_saddr ? BARE((uint64_t)d.dli_saddr) : 0; NSString *n = nil;
    if (!app && lo && ms[lo - 1].at >= sym && p - ms[lo - 1].at < 60000) { Dl_info e = {0}; dladdr((void *)ms[lo - 1].at, &e); if (e.dli_fbase == d.dli_fbase) n = [NSString stringWithFormat:@"%c[%s %s]", ms[lo - 1].meta ? '+' : '-', class_getName(ms[lo - 1].c), sel_getName(ms[lo - 1].s)]; }
    if (!n) n = d.dli_sname && !app ? @(d.dli_sname) : [NSString stringWithFormat:@"0x%llx", p - (uint64_t)d.dli_fbase];
    names[a.stringValue] = @[@(lib), n, @(p - (uint64_t)d.dli_fbase)]; }
  NSData *j = [NSJSONSerialization dataWithJSONObject:names options:0 error:nil]; NSMutableData *o = [NSMutableData data]; uint32_t n = (uint32_t)j.length; [o appendBytes:&n length:4]; [o appendData:j]; [o appendBytes:pcs length:npcs * 8];
  [[o compressedDataUsingAlgorithm:NSDataCompressionAlgorithmZlib error:nil] writeToFile:[NSHomeDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"Documents/prof-%@.z", label]] atomically:YES];
}

// ── the loading test's pages (step: serve) ───────────────────────────────────
// The same answers as tool/android/loading/server.py: 16 pages of 600 transactions, 250 ms for each and a second for the first. The server is
// one thread of the probe's, so what it uses is taken off, and the app talks to 127.0.0.1, for which iOS asks nobody's permission.
// Each page leaves a mark 150 ms after its request, when the app is done with the page before.
static NSData *pageBody(int p) {
  static const char *merchants[] = {"Swiggy", "Zomato", "BigBasket", "Amazon", "Flipkart", "Uber", "Ola", "IRCTC", "Airtel", "Jio", "BESCOM", "Netflix", "Spotify", "Apollo", "Decathlon", "Croma", "Blinkit", "Zepto", "MakeMyTrip", "PVR"},
    *categories[] = {"Food and dining", "Groceries", "Shopping", "Transport", "Bills", "Health", "Entertainment", "Transfers"};
  NSMutableData *o = [NSMutableData dataWithCapacity:160000]; char b[512]; int n = snprintf(b, sizeof b, "{\"page\":%d,\"pages\":16,\"transactions\":[", p); [o appendBytes:b length:n];
  for (long i = p * 600; i < (p + 1) * 600; i++) { bool in = i % 9 == 4;
    n = snprintf(b, sizeof b, "%s{\"id\":%ld,\"reference\":\"TXN%010ld\",\"merchant\":\"%s\",\"category\":\"%s\",\"amount\":%ld,\"currency\":\"INR\",\"income\":%s,\"needsReview\":%s,\"time\":\"%ld:%02ld %s\",\"status\":\"posted\",\"account\":{\"bank\":\"HDFC\",\"last4\":\"4821\"},\"note\":null}",
      i % 600 ? "," : "", i, i * 7919 % 10000000000, in ? "Salary credit" : merchants[i * 7 % 20], in ? "Income" : categories[i * 5 % 8], in ? 20000 + i * 7919 % 60000 : -(40 + i * 7919 % 4960), in ? "true" : "false", i % 13 == 6 ? "true" : "false",
      1 + i * 5 % 12, i * 17 % 60, i % 2 ? "am" : "pm"); [o appendBytes:b length:n]; }
  [o appendBytes:"]}" length:2]; return o;
}
static void *server(void *_) {
  pthread_setname_np("probe.serve"); pthread_set_qos_class_self_np(QOS_CLASS_USER_INTERACTIVE, 0); ours[nours++] = mach_thread_self();
  NSMutableArray *bodies = [NSMutableArray array]; for (int p = 0; p < 16; p++) [bodies addObject:pageBody(p)];
  int one = 1, s = socket(AF_INET, SOCK_STREAM, 0); setsockopt(s, SOL_SOCKET, SO_REUSEADDR, &one, 4);
  struct sockaddr_in a = {.sin_family = AF_INET, .sin_port = htons(8787), .sin_addr.s_addr = htonl(INADDR_LOOPBACK)};
  if (bind(s, (struct sockaddr *)&a, sizeof a) || listen(s, 16)) { fprintf(stderr, "PROBE cannot serve: %s\n", strerror(errno)); return NULL; }
  struct pollfd fd[32] = {{s, POLLIN, 0}}; char got[32][4096]; size_t have[32] = {0}; int n = 1;
  while (poll(fd, n, -1) > 0) @autoreleasepool {
    if (fd[0].revents && n < 32) { int c = accept(s, NULL, NULL); if (c >= 0) { setsockopt(c, SOL_SOCKET, SO_NOSIGPIPE, &one, 4); setsockopt(c, IPPROTO_TCP, TCP_NODELAY, &one, 4); have[n] = 0; fd[n++] = (struct pollfd){c, POLLIN, 0}; } }
    for (int i = 1; i < n; i++) { if (!fd[i].revents) continue; fd[i].revents = 0;
      ssize_t r = read(fd[i].fd, got[i] + have[i], sizeof got[i] - 1 - have[i]); if (r <= 0) { close(fd[i].fd); n--; fd[i] = fd[n]; memcpy(got[i], got[n], sizeof got[n]); have[i] = have[n]; i--; continue; }
      have[i] += r; got[i][have[i]] = 0; if (!strstr(got[i], "\r\n\r\n")) continue;
      have[i] = 0; char *q = strstr(got[i], "page="); int p = q ? atoi(q + 5) : 0; if (p < 0 || p > 15) p = 0; double asked = now();
      if (!p) until(asked + 1000 - 100); else until(asked + 150);
      mark([NSString stringWithFormat:@"page %d", p]); until(asked + (p ? 250 : 1000));
      NSData *b = bodies[p]; NSMutableData *o = [[[NSString stringWithFormat:@"HTTP/1.1 200 OK\r\nContent-Type: application/json; charset=utf-8\r\nContent-Length: %lu\r\n\r\n", (unsigned long)b.length] dataUsingEncoding:NSUTF8StringEncoding] mutableCopy]; [o appendData:b];
      for (size_t at = 0; at < o.length;) { ssize_t w = write(fd[i].fd, (char *)o.bytes + at, o.length - at); if (w <= 0) break; at += w; }
      if (p == 15) { until(now() + 400); mark(@"pages done"); } }
  }
  return NULL;
}

static void finish(NSString *label) {
  recording = 0; ticking = 0; profiling = 0; usleep(30000); if (npcs) writeProfile(label);
  pthread_mutex_lock(&lock);
  struct utsname_ { int x; }; NSDictionary *head = @{@"label": label, @"bundle": NSBundle.mainBundle.bundleIdentifier ?: @"", @"began": @(began), @"events": events, @"marks": marks, @"ticks": ticks, @"recs": recs, @"turns": turns ?: @[],
    @"thermal": @(NSProcessInfo.processInfo.thermalState), @"lowpower": @(NSProcessInfo.processInfo.lowPowerModeEnabled), @"screen": @[@(UIScreen.mainScreen.bounds.size.width), @(UIScreen.mainScreen.bounds.size.height)]};
  NSData *j = [NSJSONSerialization dataWithJSONObject:head options:0 error:nil]; NSData *z = [frames compressedDataUsingAlgorithm:NSDataCompressionAlgorithmLZFSE error:nil] ?: [NSData data];
  uint32_t n[3] = {(uint32_t)j.length, (uint32_t)z.length, (uint32_t)frames.length}; NSMutableData *o = [NSMutableData dataWithBytes:n length:12]; [o appendData:j]; [o appendData:z];
  NSString *path = [NSHomeDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:[label containsString:@"/"] ? @"Documents/%@.bin" : @"Documents/probe-%@.bin", label]];
  [NSFileManager.defaultManager createDirectoryAtPath:path.stringByDeletingLastPathComponent withIntermediateDirectories:YES attributes:nil error:nil];
  BOOL ok = [o writeToFile:path atomically:YES]; pthread_mutex_unlock(&lock);
  fprintf(stderr, "PROBE %s %s\n", ok ? "wrote" : "FAILED", label.UTF8String);
}

static void *player(void *arg) {
  pthread_setname_np("probe.play"); pthread_set_qos_class_self_np(QOS_CLASS_USER_INTERACTIVE, 0); ours[nours++] = mach_thread_self();
  NSArray *steps; NSString *label; @autoreleasepool { steps = [(__bridge_transfer NSString *)arg componentsSeparatedByString:@";"]; label = steps[0]; }
  void (^look)(void) = ^{ dispatch_async(dispatch_get_main_queue(), ^{ findWindow(); }); };
  for (NSUInteger i = 1; i < steps.count; i++) @autoreleasepool {
    NSString *step = [steps[i] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet]; NSRange sp = [step rangeOfString:@" "];
    NSString *what = sp.length ? [step substringToIndex:sp.location] : step, *rest = sp.length ? [step substringFromIndex:sp.location + 1] : @"";
    NSArray *v = [rest componentsSeparatedByString:@","]; double (^n)(int) = ^(int k) { return k < (int)v.count ? [v[k] doubleValue] : 0; };
    if ([what isEqual:@"ready"]) { while (!touchContext) { look(); usleep(5000); } }
    else if ([what isEqual:@"wait"]) usleep(n(0) * 1000);
    else if ([what isEqual:@"mark"]) mark(rest);
    else if ([what isEqual:@"threads"]) byThread = true;
    else if ([what isEqual:@"serve"]) { pthread_t t; pthread_create(&t, NULL, server, NULL); }
    else if ([what isEqual:@"prof"]) { if (!pcs) { pcs = malloc(maxpcs * 8); pthread_t t; pthread_create(&t, NULL, sampler, NULL); } profiling = [rest isEqual:@"on"]; }
    else if ([what isEqual:@"turns"]) { if ([rest isEqual:@"on"] && !turns) dispatch_sync(dispatch_get_main_queue(), ^{ watchTurns(); }); turning = [rest isEqual:@"on"]; }
    else if ([what isEqual:@"rec"]) { if ([rest isEqual:@"off"]) recording = 0; else { how = rest; recording = 1; } }
    else if ([what isEqual:@"ticks"]) { ticking = [rest isEqual:@"on"]; link120.paused = !ticking; }
    else if ([what isEqual:@"tap"]) { fingerNear(true); usleep(40000); touch(n(0), n(1), 0); until(now() + 60); touch(n(0), n(1), 2); look(); }
    else if ([what isEqual:@"lift"]) fingerNear(false); // the display may rest again
    else if ([what isEqual:@"hammer"]) { double end = now() + n(3), t = now(); while (now() < end) {
        if (UIApplication.sharedApplication && !touchContext) look();
        touch(n(0), n(1), 0); until(now() + 15); touch(n(0), n(1), 2); t += n(2); until(t); } }
    else if ([what isEqual:@"drag"]) { fingerNear(true); usleep(40000); double x = n(0), a = n(1), b = n(2), ms = n(3), hold = n(4), t0 = now(); touch(x, a, 0);
      for (int k = 1; ; k++) { double t = k * 1000.0 / 120; if (t >= ms) break; until(t0 + t); touch(x, a + (b - a) * t / ms, 1); }
      until(t0 + ms); touch(x, b, 1); if (hold) until(t0 + ms + hold); touch(x, b, 2); }
    else if ([what isEqual:@"quit"]) { finish(label); usleep(50000); _exit(0); }
  }
  finish(label); return NULL;
}

__attribute__((constructor)) static void start(void) {
  const char *plan = getenv("PROBE");
  if (!plan) { NSString *all = [NSString stringWithContentsOfFile:[NSHomeDirectory() stringByAppendingPathComponent:@"Documents/launches.txt"] encoding:NSUTF8StringEncoding error:nil]; NSRange cut = [all rangeOfString:@";"];
    if (!cut.length) return;
    plan = strdup([NSString stringWithFormat:@"%@/%lld%@", [all substringToIndex:cut.location], (long long)(NSDate.date.timeIntervalSince1970 * 1000), [all substringFromIndex:cut.location]].UTF8String); }
  mach_timebase_info_data_t tb; mach_timebase_info(&tb); perms = tb.numer / (double)tb.denom / 1e6;
  struct kinfo_proc k; size_t z = sizeof k; int mib[] = {CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()}; sysctl(mib, 4, &k, &z, NULL, 0);
  struct timeval w; gettimeofday(&w, NULL); began = now() - ((w.tv_sec - k.kp_proc.p_starttime.tv_sec) * 1e3 + (w.tv_usec - k.kp_proc.p_starttime.tv_usec) / 1e3);
  events = [NSMutableArray new]; marks = [NSMutableArray new]; ticks = [NSMutableArray new]; recs = [NSMutableArray new]; frames = [NSMutableData new];
  void *io = dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_NOW), *bb = dlopen("/System/Library/PrivateFrameworks/BackBoardServices.framework/BackBoardServices", RTLD_NOW);
  makeHand = dlsym(io, "IOHIDEventCreateDigitizerEvent"); makeFinger = dlsym(io, "IOHIDEventCreateDigitizerFingerEvent"); append = dlsym(io, "IOHIDEventAppendEvent");
  setInteger = dlsym(io, "IOHIDEventSetIntegerValue"); setFloat = dlsym(io, "IOHIDEventSetFloatValue"); setInfo = dlsym(bb, "BKSHIDEventSetDigitizerInfo");
  mainPort = mach_thread_self(); stackHigh = (uintptr_t)pthread_get_stackaddr_np(pthread_self()); stackLow = stackHigh - pthread_get_stacksize_np(pthread_self());
  mark(@"loaded");
  pthread_t t; pthread_create(&t, NULL, ticker, NULL); pthread_create(&t, NULL, filmer, NULL); pthread_create(&t, NULL, player, (void *)CFBridgingRetain(@(plan)));
}
