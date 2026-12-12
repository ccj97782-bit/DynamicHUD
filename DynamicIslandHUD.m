#import <UIKit/UIKit.h>
#import <objc/message.h>

@interface HUDVC : UIViewController
@end
@implementation HUDVC
- (UIViewController *)appVC {
    for (UIWindowScene *s in [UIApplication sharedApplication].connectedScenes)
        if ([s isKindOfClass:[UIWindowScene class]])
            for (UIWindow *w in s.windows)
                if (![w isKindOfClass:NSClassFromString(@"HUDWin")] && w.rootViewController) return w.rootViewController;
    return nil;
}
- (BOOL)shouldAutorotate { return [self appVC] ? [[self appVC] shouldAutorotate] : NO; }
- (UIInterfaceOrientationMask)supportedInterfaceOrientations { return [self appVC] ? [[self appVC] supportedInterfaceOrientations] : UIInterfaceOrientationMaskPortrait; }
@end

@interface IslandHUD : UIView
@property (nonatomic, strong) UIView *dot, *tgt;
@property (nonatomic, strong) UIButton *bPlay, *bSpd, *bCls;
@property (nonatomic, assign) BOOL open, run;
@property (nonatomic, assign) NSInteger spd;
@property (nonatomic, strong) NSTimer *tmr;
- (void)sync;
@end

@interface HUDWin : UIWindow
@property (nonatomic, weak) IslandHUD *hud;
@end
@implementation HUDWin
- (UIView *)hitTest:(CGPoint)p withEvent:(UIEvent *)e {
    UIView *v = [super hitTest:p withEvent:e];
    return (v == self || v == self.rootViewController.view) ? nil : v;
}
- (void)layoutSubviews { [super layoutSubviews]; [self.hud sync]; }
@end

static HUDWin *win = nil;

static void sendTouch(CGPoint pt, UITouchPhase ph) {
    UIWindow *tw = nil;
    for (UIWindowScene *s in [UIApplication sharedApplication].connectedScenes)
        if ([s isKindOfClass:[UIWindowScene class]])
            for (UIWindow *w in s.windows)
                if (![w isKindOfClass:NSClassFromString(@"HUDWin")] && !w.hidden && w.alpha > 0) { tw = w; break; }
    if (!tw) return;
    UIView *hv = [tw hitTest:pt withEvent:nil] ?: tw;
    static UITouch *t = nil;
    if (ph == UITouchPhaseBegan) {
        t = [[UITouch alloc] init];
        ((void (*)(id, SEL, id))objc_msgSend)(t, NSSelectorFromString(@"setWindow:"), tw);
        ((void (*)(id, SEL, id))objc_msgSend)(t, NSSelectorFromString(@"setView:"), hv);
        ((void (*)(id, SEL, NSUInteger))objc_msgSend)(t, NSSelectorFromString(@"setTapCount:"), 1);
        ((void (*)(id, SEL, CGPoint, BOOL))objc_msgSend)(t, NSSelectorFromString(@"_setLocationInWindow:resetPrevious:"), pt, YES);
    }
    if (!t) return;
    ((void (*)(id, SEL, NSTimeInterval))objc_msgSend)(t, NSSelectorFromString(@"setTimestamp:"), [[NSProcessInfo processInfo] systemUptime]);
    ((void (*)(id, SEL, UITouchPhase))objc_msgSend)(t, NSSelectorFromString(@"setPhase:"), ph);
    UIEvent *ev = ((id (*)(id, SEL))objc_msgSend)([UIApplication sharedApplication], NSSelectorFromString(@"_touchesEvent"));
    if (ev) {
        ((void (*)(id, SEL))objc_msgSend)(ev, NSSelectorFromString(@"_clearTouches"));
        ((void (*)(id, SEL, id, BOOL))objc_msgSend)(ev, NSSelectorFromString(@"_addTouch:forDelayedDelivery:"), t, NO);
        [[UIApplication sharedApplication] sendEvent:ev];
    }
}

@implementation IslandHUD
+ (void)load {
    static dispatch_once_t once;
    dispatch_once(&once, ^{ [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(boot) name:UIApplicationDidBecomeActiveNotification object:nil]; });
}

+ (void)boot {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (win) return;
        UIWindowScene *sc = nil;
        for (UIScene *s in [UIApplication sharedApplication].connectedScenes)
            if (s.activationState == UISceneActivationStateForegroundActive && [s isKindOfClass:[UIWindowScene class]]) { sc = (UIWindowScene *)s; break; }
        win = sc ? [[HUDWin alloc] initWithWindowScene:sc] : [[HUDWin alloc] initWithFrame:[UIScreen mainScreen].bounds];
        win.windowLevel = UIWindowLevelAlert - 1; win.backgroundColor = [UIColor clearColor]; win.hidden = NO;
        HUDVC *vc = [[HUDVC alloc] init]; vc.view.backgroundColor = [UIColor clearColor];
        IslandHUD *hud = [[IslandHUD alloc] init]; win.hud = hud; [vc.view addSubview:hud];

        UIView *t = [[UIView alloc] initWithFrame:CGRectMake(160, 260, 44, 44)];
        t.backgroundColor = [[UIColor systemGreenColor] colorWithAlphaComponent:0.25];
        t.layer.cornerRadius = 22.0; t.layer.borderWidth = 2.0; t.layer.borderColor = [UIColor systemGreenColor].CGColor; t.hidden = YES;
        UILabel *c = [[UILabel alloc] initWithFrame:t.bounds]; c.text = @"🎯"; c.textAlignment = NSTextAlignmentCenter; c.font = [UIFont systemFontOfSize:18];
        [t addSubview:c]; [t addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:hud action:@selector(drag:)]];
        hud.tgt = t; [vc.view addSubview:t];
        win.rootViewController = vc; [hud sync];
    });
}

- (instancetype)init {
    if (self = [super initWithFrame:CGRectMake(0, 0, 126, 34)]) {
        self.backgroundColor = [UIColor blackColor]; self.layer.cornerRadius = 17.0; self.layer.masksToBounds = YES;
        self.dot = [[UIView alloc] initWithFrame:CGRectMake(92, 14.5, 5, 5)];
        self.dot.backgroundColor = [UIColor systemOrangeColor]; self.dot.layer.cornerRadius = 2.5; [self addSubview:self.dot];
        self.bPlay = [self btn:@"▶" bg:[UIColor systemGreenColor] act:@selector(toggle)];
        self.bSpd = [self btn:@"5x/s" bg:[UIColor darkGrayColor] act:@selector(nextSpd)];
        self.bCls = [self btn:@"✕" bg:[UIColor systemRedColor] act:@selector(hide)];
        self.spd = 1;
        [self addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(show)]];
    }
    return self;
}

- (UIButton *)btn:(NSString *)t bg:(UIColor *)c act:(SEL)s {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    [b setTitle:t forState:UIControlStateNormal]; [b setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont boldSystemFontOfSize:13]; b.backgroundColor = c; b.layer.cornerRadius = 14; b.alpha = 0;
    [b addTarget:self action:s forControlEvents:UIControlEventTouchUpInside]; [self addSubview:b]; return b;
}

- (void)drag:(UIPanGestureRecognizer *)g {
    CGPoint tr = [g translationInView:g.view.superview];
    g.view.center = CGPointMake(g.view.center.x + tr.x, g.view.center.y + tr.y);
    [g setTranslation:CGPointZero inView:g.view.superview];
}

- (void)show {
    if (self.open) return;
    self.open = YES; self.tgt.hidden = NO;
    [UIView animateWithDuration:0.35 animations:^{
        self.layer.cornerRadius = 22; self.dot.alpha = 0;
        self.bPlay.frame = CGRectMake(12, 8, 56, 28); self.bSpd.frame = CGRectMake(74, 8, 66, 28); self.bCls.frame = CGRectMake(146, 8, 46, 28);
        self.bPlay.alpha = 1; self.bSpd.alpha = 1; self.bCls.alpha = 1; [self sync];
    }];
}

- (void)hide {
    self.open = NO; if (!self.run) self.tgt.hidden = YES;
    [UIView animateWithDuration:0.35 animations:^{
        self.layer.cornerRadius = 17; self.dot.alpha = 1;
        self.bPlay.alpha = 0; self.bSpd.alpha = 0; self.bCls.alpha = 0; [self sync];
    }];
}

- (void)nextSpd {
    NSArray *l = @[@"1x/s", @"5x/s", @"10x/s", @"20x/s"];
    self.spd = (self.spd + 1) % 4; [self.bSpd setTitle:l[self.spd] forState:UIControlStateNormal];
    if (self.run) { [self stop]; [self start]; }
}

- (void)toggle { self.run ? [self stop] : [self start]; }

- (void)start {
    self.run = YES; self.tgt.hidden = NO;
    [self.bPlay setTitle:@"⏸" forState:UIControlStateNormal]; self.bPlay.backgroundColor = [UIColor systemOrangeColor];
    self.dot.backgroundColor = [UIColor systemGreenColor];
    double r[] = {1.0, 0.2, 0.1, 0.05};
    self.tmr = [NSTimer scheduledTimerWithTimeInterval:r[self.spd] target:self selector:@selector(click) userInfo:nil repeats:YES];
}

- (void)stop {
    self.run = NO; [self.tmr invalidate]; self.tmr = nil;
    [self.bPlay setTitle:@"▶" forState:UIControlStateNormal]; self.bPlay.backgroundColor = [UIColor systemGreenColor];
    self.dot.backgroundColor = [UIColor systemOrangeColor];
    if (!self.open) self.tgt.hidden = YES;
}

- (void)click {
    CGPoint pt = [self.superview convertPoint:self.tgt.center toView:nil];
    sendTouch(pt, UITouchPhaseBegan);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.02 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ sendTouch(pt, UITouchPhaseEnded); });
}

- (void)sync {
    if (!self.window) return;
    CGFloat w = self.window.bounds.size.width, h = self.window.bounds.size.height;
    UIInterfaceOrientation o = self.window.windowScene ? self.window.windowScene.interfaceOrientation : UIInterfaceOrientationPortrait;
    if (w > h && (o == UIInterfaceOrientationPortrait || o == UIInterfaceOrientationPortraitUpsideDown)) o = UIInterfaceOrientationLandscapeRight;
    else if (h > w && (o == UIInterfaceOrientationLandscapeLeft || o == UIInterfaceOrientationLandscapeRight)) o = UIInterfaceOrientationPortrait;
    CGFloat bw = self.open ? 204 : 126, bh = self.open ? 44 : 34, off = 11 + bh / 2.0;
    self.transform = CGAffineTransformIdentity; self.bounds = CGRectMake(0, 0, bw, bh);
    if (o == UIInterfaceOrientationLandscapeLeft) { self.transform = CGAffineTransformMakeRotation(M_PI_2); self.center = CGPointMake(w - off, h / 2.0); }
    else if (o == UIInterfaceOrientationLandscapeRight) { self.transform = CGAffineTransformMakeRotation(-M_PI_2); self.center = CGPointMake(off, h / 2.0); }
    else if (o == UIInterfaceOrientationPortraitUpsideDown) { self.transform = CGAffineTransformMakeRotation(M_PI); self.center = CGPointMake(w / 2.0, h - off); }
    else self.center = CGPointMake(w / 2.0, off);
}
@end
