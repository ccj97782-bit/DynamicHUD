#import <UIKit/UIKit.h>
#import <MediaPlayer/MediaPlayer.h>

@interface PassthroughWindow : UIWindow
@end

@implementation PassthroughWindow
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hitView = [super hitTest:point withEvent:event];
    if (hitView == self || hitView == self.rootViewController.view) {
        return nil;
    }
    return hitView;
}
@end

@interface RealDynamicIsland : UIView
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *rightLabel;
@property (nonatomic, strong) UIView *cameraLens;
@property (nonatomic, strong) UIView *orangeDot;
@property (nonatomic, assign) BOOL isExpanded;
@property (nonatomic, strong) NSTimer *collapseTimer;
@end

@implementation RealDynamicIsland

- (instancetype)init {
    self = [super initWithFrame:CGRectMake(0, 0, 126.0, 37.33)];
    if (self) {
        self.backgroundColor = [UIColor blackColor];
        self.layer.cornerRadius = 37.33 / 2.0;
        self.layer.masksToBounds = YES;
        self.isExpanded = NO;

        CGFloat width = 126.0;
        CGFloat height = 37.33;

        self.cameraLens = [[UIView alloc] initWithFrame:CGRectMake(width - 25.0, (height - 12.0) / 2.0, 12.0, 12.0)];
        self.cameraLens.backgroundColor = [UIColor colorWithRed:0.06 green:0.08 blue:0.16 alpha:1.0];
        self.cameraLens.layer.cornerRadius = 6.0;
        self.cameraLens.layer.borderWidth = 1.0;
        self.cameraLens.layer.borderColor = [UIColor colorWithWhite:0.15 alpha:0.6].CGColor;
        [self addSubview:self.cameraLens];

        self.orangeDot = [[UIView alloc] initWithFrame:CGRectMake(width - 37.0, (height - 5.5) / 2.0, 5.5, 5.5)];
        self.orangeDot.backgroundColor = [UIColor systemOrangeColor];
        self.orangeDot.layer.cornerRadius = 2.75;
        [self addSubview:self.orangeDot];

        self.titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        self.titleLabel.textColor = [UIColor whiteColor];
        self.titleLabel.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightSemibold];
        self.titleLabel.alpha = 0.0;
        [self addSubview:self.titleLabel];

        self.rightLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        self.rightLabel.textColor = [UIColor systemGreenColor];
        self.rightLabel.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightBold];
        self.rightLabel.textAlignment = NSTextAlignmentRight;
        self.rightLabel.alpha = 0.0;
        [self addSubview:self.rightLabel];

        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleTap)];
        [self addGestureRecognizer:tap];

        [UIDevice currentDevice].batteryMonitoringEnabled = YES;
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(batteryChanged) name:UIDeviceBatteryStateDidChangeNotification object:nil];
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(scheduleSync) name:UIDeviceOrientationDidChangeNotification object:nil];
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(scheduleSync) name:UIApplicationDidChangeStatusBarOrientationNotification object:nil];
    }
    return self;
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    [self syncPhysicalNotchPosition];
    [self scheduleSync];
}

- (void)scheduleSync {
    [self syncPhysicalNotchPosition];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.15 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self syncPhysicalNotchPosition];
    });
}

- (void)syncPhysicalNotchPosition {
    if (!self.window) return;
    UIWindowScene *scene = self.window.windowScene;
    UIInterfaceOrientation orientation = scene ? scene.interfaceOrientation : UIInterfaceOrientationPortrait;

    self.window.frame = [UIScreen mainScreen].bounds;
    CGFloat screenW = self.window.bounds.size.width;
    CGFloat screenH = self.window.bounds.size.height;

    if (screenW > screenH && (orientation == UIInterfaceOrientationPortrait || orientation == UIInterfaceOrientationPortraitUpsideDown)) {
        UIDeviceOrientation devOri = [UIDevice currentDevice].orientation;
        orientation = (devOri == UIDeviceOrientationLandscapeRight) ? UIInterfaceOrientationLandscapeLeft : UIInterfaceOrientationLandscapeRight;
    }

    CGFloat width = self.isExpanded ? 260.0 : 126.0;
    CGFloat height = self.isExpanded ? 46.0 : 37.33;
    CGFloat notchOffset = 11.33 + height / 2.0;

    self.transform = CGAffineTransformIdentity;
    self.bounds = CGRectMake(0, 0, width, height);

    if (orientation == UIInterfaceOrientationLandscapeLeft) {
        self.transform = CGAffineTransformMakeRotation(M_PI_2);
        self.center = CGPointMake(screenW - notchOffset, screenH / 2.0);
    } else if (orientation == UIInterfaceOrientationLandscapeRight) {
        self.transform = CGAffineTransformMakeRotation(-M_PI_2);
        self.center = CGPointMake(notchOffset, screenH / 2.0);
    } else if (orientation == UIInterfaceOrientationPortraitUpsideDown) {
        self.transform = CGAffineTransformMakeRotation(M_PI);
        self.center = CGPointMake(screenW / 2.0, screenH - notchOffset);
    } else {
        self.center = CGPointMake(screenW / 2.0, notchOffset);
    }
}

- (void)batteryChanged {
    if ([UIDevice currentDevice].batteryState == UIDeviceBatteryStateCharging) {
        float bat = [UIDevice currentDevice].batteryLevel * 100;
        int batInt = (bat < 0) ? 100 : (int)bat;
        [self expandWithTitle:@"Đang sạc" rightText:[NSString stringWithFormat:@"%d%% ⚡", batInt] color:[UIColor systemGreenColor] autoCollapse:3.5];
    }
}

- (void)handleTap {
    if (self.isExpanded) {
        [self collapse];
    } else {
        NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
        [formatter setDateFormat:@"HH:mm"];
        NSString *timeStr = [formatter stringFromDate:[NSDate date]];

        float bat = [UIDevice currentDevice].batteryLevel * 100;
        int batInt = (bat < 0) ? 100 : (int)bat;

        MPMediaItem *nowPlaying = [[MPMusicPlayerController systemMusicPlayer] nowPlayingItem];
        NSString *leftText = nowPlaying.title.length > 0 ? [NSString stringWithFormat:@"🎵 %@", nowPlaying.title] : [NSString stringWithFormat:@"🕒 %@", timeStr];
        NSString *rightText = [NSString stringWithFormat:@"%d%%", batInt];

        [self expandWithTitle:leftText rightText:rightText color:[UIColor whiteColor] autoCollapse:4.0];
    }
}

- (void)expandWithTitle:(NSString *)title rightText:(NSString *)rightText color:(UIColor *)color autoCollapse:(NSTimeInterval)delay {
    [self.collapseTimer invalidate];
    self.isExpanded = YES;

    CGFloat newWidth = 260.0;
    CGFloat newHeight = 46.0;

    self.titleLabel.text = title;
    self.rightLabel.text = rightText;
    self.rightLabel.textColor = color;

    [UIView animateWithDuration:0.42 delay:0 usingSpringWithDamping:0.68 initialSpringVelocity:0.6 options:0 animations:^{
        self.bounds = CGRectMake(0, 0, newWidth, newHeight);
        self.layer.cornerRadius = newHeight / 2.0;
        self.cameraLens.alpha = 0.0;
        self.orangeDot.alpha = 0.0;

        self.titleLabel.frame = CGRectMake(20.0, 0, 160.0, newHeight);
        self.rightLabel.frame = CGRectMake(newWidth - 78.0, 0, 58.0, newHeight);
        self.titleLabel.alpha = 1.0;
        self.rightLabel.alpha = 1.0;
        [self syncPhysicalNotchPosition];
    } completion:nil];

    if (delay > 0) {
        self.collapseTimer = [NSTimer scheduledTimerWithTimeInterval:delay target:self selector:@selector(collapse) userInfo:nil repeats:NO];
    }
}

- (void)collapse {
    [self.collapseTimer invalidate];
    self.isExpanded = NO;

    CGFloat width = 126.0;
    CGFloat height = 37.33;

    [UIView animateWithDuration:0.4 delay:0 usingSpringWithDamping:0.75 initialSpringVelocity:0.4 options:0 animations:^{
        self.bounds = CGRectMake(0, 0, width, height);
        self.layer.cornerRadius = height / 2.0;
        self.cameraLens.frame = CGRectMake(width - 25.0, (height - 12.0) / 2.0, 12.0, 12.0);
        self.orangeDot.frame = CGRectMake(width - 37.0, (height - 5.5) / 2.0, 5.5, 5.5);
        self.cameraLens.alpha = 1.0;
        self.orangeDot.alpha = 1.0;
        self.titleLabel.alpha = 0.0;
        self.rightLabel.alpha = 0.0;
        [self syncPhysicalNotchPosition];
    } completion:nil];
}

@end

static PassthroughWindow *hudWindow = nil;

static void setupDynamicIsland(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (hudWindow) return;
        UIWindowScene *activeScene = nil;
        for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
            if (scene.activationState == UISceneActivationStateForegroundActive && [scene isKindOfClass:[UIWindowScene class]]) {
                activeScene = (UIWindowScene *)scene;
                break;
            }
        }
        if (activeScene) {
            hudWindow = [[PassthroughWindow alloc] initWithWindowScene:activeScene];
        } else {
            hudWindow = [[PassthroughWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
        }
        hudWindow.windowLevel = UIWindowLevelAlert - 1;
        hudWindow.backgroundColor = [UIColor clearColor];
        hudWindow.hidden = NO;

        UIViewController *vc = [[UIViewController alloc] init];
        vc.view.backgroundColor = [UIColor clearColor];
        RealDynamicIsland *island = [[RealDynamicIsland alloc] init];
        [vc.view addSubview:island];

        hudWindow.rootViewController = vc;
        [island syncPhysicalNotchPosition];
    });
}

__attribute__((constructor)) static void initialize(void) {
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *note) {
        setupDynamicIsland();
