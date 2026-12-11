#import <UIKit/UIKit.h>
#import <MediaPlayer/MediaPlayer.h>

@interface HUDVC : UIViewController
@end

@implementation HUDVC
// Lấy đúng quyền xoay của app/game đang chạy bên dưới, không tự ý làm xoay thanh trạng thái (giờ, wifi, pin)
- (UIViewController *)mainAppVC {
    for (UIWindowScene *sc in [UIApplication sharedApplication].connectedScenes) {
        if ([sc isKindOfClass:[UIWindowScene class]]) {
            for (UIWindow *w in sc.windows) {
                if (![w isKindOfClass:NSClassFromString(@"HUDWin")] && w.rootViewController) {
                    return w.rootViewController;
                }
            }
        }
    }
    return nil;
}
- (BOOL)shouldAutorotate {
    UIViewController *vc = [self mainAppVC];
    return vc ? [vc shouldAutorotate] : NO;
}
- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
    UIViewController *vc = [self mainAppVC];
    return vc ? [vc supportedInterfaceOrientations] : UIInterfaceOrientationMaskPortrait;
}
@end

@interface IslandHUD : UIView
@property (nonatomic, strong) UILabel *lbl1, *lbl2;
@property (nonatomic, strong) UIView *dot;
@property (nonatomic, assign) BOOL open;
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
- (void)layoutSubviews {
    [super layoutSubviews];
    [self.hud sync];
}
@end

static HUDWin *win = nil;

@implementation IslandHUD
+ (void)load {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(boot) name:UIApplicationDidBecomeActiveNotification object:nil];
    });
}

+ (void)boot {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (win) return;
        UIWindowScene *sc = nil;
        for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
            if (s.activationState == UISceneActivationStateForegroundActive && [s isKindOfClass:[UIWindowScene class]]) { sc = (UIWindowScene *)s; break; }
        }
        win = sc ? [[HUDWin alloc] initWithWindowScene:sc] : [[HUDWin alloc] initWithFrame:[UIScreen mainScreen].bounds];
        win.windowLevel = UIWindowLevelAlert - 1;
        win.backgroundColor = [UIColor clearColor];
        win.hidden = NO;
        HUDVC *vc = [[HUDVC alloc] init];
        vc.view.backgroundColor = [UIColor clearColor];
        IslandHUD *hud = [[IslandHUD alloc] init];
        win.hud = hud;
        [vc.view addSubview:hud];
        win.rootViewController = vc;
        [hud sync];
    });
}

- (instancetype)init {
    if (self = [super initWithFrame:CGRectMake(0, 0, 126.0, 34.0)]) {
        self.backgroundColor = [UIColor blackColor];
        self.layer.cornerRadius = 17.0;
        self.layer.masksToBounds = YES;

        self.dot = [[UIView alloc] initWithFrame:CGRectMake(92.0, 14.5, 5.0, 5.0)];
        self.dot.backgroundColor = [UIColor systemOrangeColor];
        self.dot.layer.cornerRadius = 2.5;
        [self addSubview:self.dot];

        self.lbl1 = [[UILabel alloc] init];
        self.lbl1.textColor = [UIColor whiteColor];
        self.lbl1.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightSemibold];
        self.lbl1.alpha = 0;
        [self addSubview:self.lbl1];

        self.lbl2 = [[UILabel alloc] init];
        self.lbl2.textColor = [UIColor systemGreenColor];
        self.lbl2.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightBold];
        self.lbl2.textAlignment = NSTextAlignmentRight;
        self.lbl2.alpha = 0;
        [self addSubview:self.lbl2];

        [self addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tap)]];
        [UIDevice currentDevice].batteryMonitoringEnabled = YES;
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(chg) name:UIDeviceBatteryStateDidChangeNotification object:nil];
    }
    return self;
}

- (void)sync {
    if (!self.window) return;
    CGFloat w = self.window.bounds.size.width;
    CGFloat h = self.window.bounds.size.height;
    UIInterfaceOrientation o = self.window.windowScene ? self.window.windowScene.interfaceOrientation : UIInterfaceOrientationPortrait;

    if (w > h && (o == UIInterfaceOrientationPortrait || o == UIInterfaceOrientationPortraitUpsideDown)) {
        o = UIInterfaceOrientationLandscapeRight;
    } else if (h > w && (o == UIInterfaceOrientationLandscapeLeft || o == UIInterfaceOrientationLandscapeRight)) {
        o = UIInterfaceOrientationPortrait;
    }

    CGFloat bw = self.open ? 250.0 : 126.0, bh = self.open ? 42.0 : 34.0, off = 11.0 + bh / 2.0;
    self.transform = CGAffineTransformIdentity;
    self.bounds = CGRectMake(0, 0, bw, bh);

    if (o == UIInterfaceOrientationLandscapeLeft) {
        self.transform = CGAffineTransformMakeRotation(M_PI_2);
        self.center = CGPointMake(w - off, h / 2.0);
    } else if (o == UIInterfaceOrientationLandscapeRight) {
        self.transform = CGAffineTransformMakeRotation(-M_PI_2);
        self.center = CGPointMake(off, h / 2.0);
    } else if (o == UIInterfaceOrientationPortraitUpsideDown) {
        self.transform = CGAffineTransformMakeRotation(M_PI);
        self.center = CGPointMake(w / 2.0, h - off);
    } else {
        self.center = CGPointMake(w / 2.0, off);
    }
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
        self.layer.cornerRadius = 21.0; self.dot.alpha = 0;
        self.lbl1.frame = CGRectMake(18, 0, 155, 42); self.lbl2.frame = CGRectMake(175, 0, 57, 42);
        self.lbl1.alpha = 1; self.lbl2.alpha = 1;
        [self sync];
    } completion:nil];
    self.tmr = [NSTimer scheduledTimerWithTimeInterval:3.5 target:self selector:@selector(hide) userInfo:nil repeats:NO];
}

- (void)hide {
    [self.tmr invalidate]; self.open = NO;
    [UIView animateWithDuration:0.4 delay:0 usingSpringWithDamping:0.75 initialSpringVelocity:0.4 options:0 animations:^{
        self.layer.cornerRadius = 17.0; self.dot.alpha = 1;
        self.lbl1.alpha = 0; self.lbl2.alpha = 0;
        [self sync];
    } completion:nil];
}
@end
