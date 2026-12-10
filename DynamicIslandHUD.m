#import <UIKit/UIKit.h>
#import <MediaPlayer/MediaPlayer.h>

@interface RealDynamicIsland : UIView
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *rightLabel;
@property (nonatomic, strong) UIView *cameraLens;
@property (nonatomic, assign) BOOL isExpanded;
@property (nonatomic, strong) NSTimer *collapseTimer;
@end

@implementation RealDynamicIsland

- (instancetype)init {
    CGFloat screenWidth = [UIScreen mainScreen].bounds.size.width;
    CGFloat width = 125.0;
    CGFloat height = 36.0;
    self = [super initWithFrame:CGRectMake((screenWidth - width) / 2.0, 44.0, width, height)];
    if (self) {
        self.backgroundColor = [UIColor blackColor];
        self.layer.cornerRadius = height / 2.0;
        self.layer.masksToBounds = YES;
        self.isExpanded = NO;

        // Ống kính camera giả lập tinh tế bên phải khi ở trạng thái đen tuyền
        self.cameraLens = [[UIView alloc] initWithFrame:CGRectMake(width - 26.0, (height - 12.0) / 2.0, 12.0, 12.0)];
        self.cameraLens.backgroundColor = [UIColor colorWithRed:0.06 green:0.08 blue:0.16 alpha:1.0];
        self.cameraLens.layer.cornerRadius = 6.0;
        self.cameraLens.layer.borderWidth = 1.0;
        self.cameraLens.layer.borderColor = [UIColor colorWithWhite:0.15 alpha:0.6].CGColor;
        [self addSubview:self.cameraLens];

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

        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
        [self addGestureRecognizer:pan];

        [UIDevice currentDevice].batteryMonitoringEnabled = YES;
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(batteryChanged) name:UIDeviceBatteryStateDidChangeNotification object:nil];
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(orientationChanged) name:UIDeviceOrientationDidChangeNotification object:nil];
    }
    return self;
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

    CGFloat newWidth = 250.0;
    CGFloat newHeight = 44.0;
    CGPoint center = self.center;

    self.titleLabel.text = title;
    self.rightLabel.text = rightText;
    self.rightLabel.textColor = color;

    [UIView animateWithDuration:0.42 delay:0 usingSpringWithDamping:0.68 initialSpringVelocity:0.6 options:0 animations:^{
        self.bounds = CGRectMake(0, 0, newWidth, newHeight);
        self.center = center;
        self.layer.cornerRadius = newHeight / 2.0;
        self.cameraLens.alpha = 0.0;

        self.titleLabel.frame = CGRectMake(18.0, 0, 155.0, newHeight);
        self.rightLabel.frame = CGRectMake(newWidth - 75.0, 0, 58.0, newHeight);
        self.titleLabel.alpha = 1.0;
        self.rightLabel.alpha = 1.0;
    } completion:nil];

    if (delay > 0) {
        self.collapseTimer = [NSTimer scheduledTimerWithTimeInterval:delay target:self selector:@selector(collapse) userInfo:nil repeats:NO];
    }
}

- (void)collapse {
    [self.collapseTimer invalidate];
    self.isExpanded = NO;

    CGFloat width = 125.0;
    CGFloat height = 36.0;
    CGPoint center = self.center;

    [UIView animateWithDuration:0.4 delay:0 usingSpringWithDamping:0.75 initialSpringVelocity:0.4 options:0 animations:^{
        self.bounds = CGRectMake(0, 0, width, height);
        self.center = center;
        self.layer.cornerRadius = height / 2.0;
        self.cameraLens.frame = CGRectMake(width - 26.0, (height - 12.0) / 2.0, 12.0, 12.0);
        self.cameraLens.alpha = 1.0;
        self.titleLabel.alpha = 0.0;
        self.rightLabel.alpha = 0.0;
    } completion:nil];
}

- (void)handlePan:(UIPanGestureRecognizer *)gesture {
    CGPoint translation = [gesture translationInView:self.superview];
    self.center = CGPointMake(self.center.x + translation.x, self.center.y + translation.y);
    [gesture setTranslation:CGPointZero inView:self.superview];
}

- (void)orientationChanged {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        CGFloat screenWidth = [UIScreen mainScreen].bounds.size.width;
        CGFloat screenHeight = [UIScreen mainScreen].bounds.size.height;
        BOOL isLandscape = screenWidth > screenHeight;
        CGFloat topY = isLandscape ? 24.0 : 62.0;
        [UIView animateWithDuration:0.3 animations:^{
            self.center = CGPointMake(screenWidth / 2.0, topY);
        }];
    });
}

@end

static UIWindow *hudWindow = nil;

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
            hudWindow = [[UIWindow alloc] initWithWindowScene:activeScene];
        } else {
            hudWindow = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
        }
        hudWindow.windowLevel = UIWindowLevelAlert + 100;
        hudWindow.backgroundColor = [UIColor clearColor];
        hudWindow.userInteractionEnabled = YES;

        UIViewController *vc = [[UIViewController alloc] init];
        vc.view.backgroundColor = [UIColor clearColor];
        RealDynamicIsland *island = [[RealDynamicIsland alloc] init];
        [vc.view addSubview:island];

        hudWindow.rootViewController = vc;
        [hudWindow makeKeyAndVisible];
    });
}

__attribute__((constructor)) static void initialize(void) {
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *note) {
        setupDynamicIsland();
    }];
}
