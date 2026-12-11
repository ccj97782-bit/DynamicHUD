#import <UIKit/UIKit.h>
#import <MediaPlayer/MediaPlayer.h>
#import <objc/runtime.h>

static UIEdgeInsets (*orig_safeArea)(id, SEL);
static UIEdgeInsets hook_safeArea(UIViewController *self, SEL _cmd) {
    UIEdgeInsets s = orig_safeArea(self, _cmd);
    if (self.view.window && ![NSStringFromClass([self.view.window class]) isEqualToString:@"HUDWin"]) {
        if (self.view.bounds.size.width > self.view.bounds.size.height) {
            if (s.left < 14.0) s.left = 14.0;
            if (s.right < 14.0) s.right = 14.0;
        } else if (s.top < 12.0) s.top = 12.0;
    }
    return s;
}

@interface HUDWin : UIWindow
@end
@implementation HUDWin
- (UIView *)hitTest:(CGPoint)p withEvent:(UIEvent *)e {
    UIView *v = [super hitTest:p withEvent:e];
    return (v == self || v == self.rootViewController.view) ? nil : v;
}
@end

@interface IslandHUD : UIView
@property (nonatomic, strong) UILabel *lbl1, *lbl2;
@property (nonatomic, strong) UIImageView *icon;
@property (nonatomic, assign) BOOL open;
@property (nonatomic, strong) NSTimer *tmr;
@end

static HUDWin *win = nil;

@implementation IslandHUD
+ (void)load {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        Method m = class_getInstanceMethod([UIViewController class], @selector(additionalSafeAreaInsets));
        if (m) {
            orig_safeArea = (UIEdgeInsets (*)(id, SEL))method_getImplementation(m);
            method_setImplementation(m, (IMP)hook_safeArea);
        }
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(boot) name:UIApplicationDidBecomeActiveNotification object:nil];
    });
}

+ (void)boot {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (win) return;
        UIWindowScene *sc = nil;
        for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
            if (s.activationState == UISceneActivationStateForegroundActive && [s isKindOfClass:[UIWindowScene class]]) { sc = (UIWindowScene *)s; break; }
        }
        win = sc ? [[HUDWin alloc] initWithWindowScene:sc] : [[HUDWin alloc] initWithFrame:[UIScreen mainScreen].bounds];
        win.windowLevel = UIWindowLevelAlert - 1;
        win.backgroundColor = [UIColor clearColor];
        win.hidden = NO;
        UIViewController *vc = [[UIViewController alloc] init];
        vc.view.backgroundColor = [UIColor clearColor];
        [vc.view addSubview:[[IslandHUD alloc] init]];
        win.rootViewController = vc;
    });
}

- (instancetype)init {
    if (self = [super initWithFrame:CGRectMake(0, 0, 168.0, 32.0)]) {
        self.backgroundColor = [UIColor blackColor];
        self.layer.cornerRadius = 16.0;
        UIColor *g = [UIColor colorWithRed:0.19 green:0.82 blue:0.35 alpha:1.0];
        self.layer.borderWidth = 0.85;
        self.layer.borderColor = [g colorWithAlphaComponent:0.65].CGColor;
        self.layer.shadowColor = g.CGColor;
        self.layer.shadowOffset = CGSizeZero;
        self.layer.shadowRadius = 4.5;
        self.layer.shadowOpacity = 0.55;

        UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:14.0 weight:UIImageSymbolWeightBold];
        UIImage *img = [UIImage systemImageNamed:@"personalhotspot" withConfiguration:cfg] ?: [UIImage systemImageNamed:@"link" withConfiguration:cfg];
        self.icon = [[UIImageView alloc] initWithImage:img];
        self.icon.tintColor = g;
        self.icon.contentMode = UIViewContentModeScaleAspectFit;
        self.icon.frame = CGRectMake(12.0, 7.0, 20.0, 18.0);
        [self addSubview:self.icon];

        self.lbl1 = [[UILabel alloc] init];
        self.lbl1.textColor = [UIColor whiteColor];
        self.lbl1.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightSemibold];
        self.lbl1.alpha = 0;
        [self addSubview:self.lbl1];

        self.lbl2 = [[UILabel alloc] init];
        self.lbl2.textColor = g;
        self.lbl2.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightBold];
        self.lbl2.textAlignment = NSTextAlignmentRight;
        self.lbl2.alpha = 0;
        [self addSubview:self.lbl2];

        [self addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tap)]];
        [UIDevice currentDevice].batteryMonitoringEnabled = YES;
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(chg) name:UIDeviceBatteryStateDidChangeNotification object:nil];
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(sync) name:UIDeviceOrientationDidChangeNotification object:nil];
    }
    return self;
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    [self sync];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.15 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ [self sync]; });
}

- (void)sync {
    if (!self.window) return;
    UIInterfaceOrientation o = self.window.windowScene ? self.window.windowScene.interfaceOrientation : UIInterfaceOrientationPortrait;
    self.window.frame = [UIScreen mainScreen].bounds;
    CGFloat w = self.window.bounds.size.width, h = self.window.bounds.size.height;
    if (w > h && (o == UIInterfaceOrientationPortrait || o == UIInterfaceOrientationPortraitUpsideDown)) {
        o = ([UIDevice currentDevice].orientation == UIDeviceOrientationLandscapeRight) ? UIInterfaceOrientationLandscapeLeft : UIInterfaceOrientationLandscapeRight;
    }
    CGFloat bw = self.open ? 260.0 : 168.0, bh = self.open ? 44.0 : 32.0, off = 10.0 + bh / 2.0;
    self.transform = CGAffineTransformIdentity;
    self.bounds = CGRectMake(0, 0, bw, bh);
    if (o == UIInterfaceOrientationLandscapeLeft) { self.transform = CGAffineTransformMakeRotation(M_PI_2); self.center = CGPointMake(w - off, h / 2.0); }
    else if (o == UIInterfaceOrientationLandscapeRight) { self.transform = CGAffineTransformMakeRotation(-M_PI_2); self.center = CGPointMake(off, h / 2.0); }
    else if (o == UIInterfaceOrientationPortraitUpsideDown) { self.transform = CGAffineTransformMakeRotation(M_PI); self.center = CGPointMake(w / 2.0, h - off); }
    else { self.center = CGPointMake(w / 2.0, off); }
}

- (void)chg {
    if ([UIDevice currentDevice].batteryState == UIDeviceBatteryStateCharging) {
        int b = (int)([UIDevice currentDevice].batteryLevel * 100);
        [self show:@"Đang sạc" r:[NSString stringWithFormat:@"%d%% ⚡", b < 0 ? 100 : b] c:[UIColor systemGreenColor]];
    }
}

- (void)tap {
    if (self.open) { [self hide]; return; }
    NSDateFormatter *f = [[NSDateFormatter alloc] init]; [f setDateFormat:@"HH:mm"];
    int b = (int)([UIDevice currentDevice].batteryLevel * 100);
    MPMediaItem *m = [[MPMusicPlayerController systemMusicPlayer] nowPlayingItem];
    NSString *l = m.title.length > 0 ? [NSString stringWithFormat:@"🎵 %@", m.title] : [NSString stringWithFormat:@"🕒 %@", [f stringFromDate:[NSDate date]]];
    [self show:l r:[NSString stringWithFormat:@"%d%%", b < 0 ? 100 : b] c:[UIColor whiteColor]];
}

- (void)show:(NSString *)l r:(NSString *)r c:(UIColor *)c {
    [self.tmr invalidate]; self.open = YES;
    self.lbl1.text = l; self.lbl2.text = r; self.lbl2.textColor = c;
    [UIView animateWithDuration:0.4 delay:0 usingSpringWithDamping:0.7 initialSpringVelocity:0.6 options:0 animations:^{
        self.layer.cornerRadius = 22.0; self.icon.alpha = 0;
        self.lbl1.frame = CGRectMake(20, 0, 160, 44); self.lbl2.frame = CGRectMake(182, 0, 58, 44);
        self.lbl1.alpha = 1; self.lbl2.alpha = 1;
        [self sync];
    } completion:nil];
    self.tmr = [NSTimer scheduledTimerWithTimeInterval:3.5 target:self selector:@selector(hide) userInfo:nil repeats:NO];
}

- (void)hide {
    [self.tmr invalidate]; self.open = NO;
    [UIView animateWithDuration:0.4 delay:0 usingSpringWithDamping:0.75 initialSpringVelocity:0.4 options:0 animations:^{
        self.layer.cornerRadius = 16.0; self.icon.alpha = 1;
        self.lbl1.alpha = 0; self.lbl2.alpha = 0;
        [self sync];
    } completion:nil];
}
@end
