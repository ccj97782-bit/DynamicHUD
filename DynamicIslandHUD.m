#import <UIKit/UIKit.h>

@interface DynamicIslandView : UIView
@property (nonatomic, strong) UILabel *infoLabel;
@property (nonatomic, assign) BOOL isExpanded;
@end

@implementation DynamicIslandView

- (instancetype)init {
    CGFloat screenWidth = [UIScreen mainScreen].bounds.size.width;
    CGFloat width = 126.0;
    CGFloat height = 34.0;
    self = [super initWithFrame:CGRectMake((screenWidth - width) / 2.0, 48.0, width, height)];
    if (self) {
        self.backgroundColor = [UIColor blackColor];
        self.layer.cornerRadius = height / 2.0;
        self.layer.masksToBounds = YES;
        self.layer.borderWidth = 0.6;
        self.layer.borderColor = [UIColor colorWithWhite:0.25 alpha:0.8].CGColor;
        self.isExpanded = NO;

        self.infoLabel = [[UILabel alloc] initWithFrame:self.bounds];
        self.infoLabel.textColor = [UIColor whiteColor];
        self.infoLabel.font = [UIFont boldSystemFontOfSize:12.0];
        self.infoLabel.textAlignment = NSTextAlignmentCenter;
        [self addSubview:self.infoLabel];

        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(toggleSize)];
        [self addGestureRecognizer:tap];

        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
        [self addGestureRecognizer:pan];

        [UIDevice currentDevice].batteryMonitoringEnabled = YES;
        [self updateInfo];
        [NSTimer scheduledTimerWithTimeInterval:1.0 target:self selector:@selector(updateInfo) userInfo:nil repeats:YES];
    }
    return self;
}

- (void)updateInfo {
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    [formatter setDateFormat:@"HH:mm"];
    NSString *timeStr = [formatter stringFromDate:[NSDate date]];

    float bat = [UIDevice currentDevice].batteryLevel * 100;
    int batInt = (bat < 0) ? 100 : (int)bat;
    BOOL charging = ([UIDevice currentDevice].batteryState == UIDeviceBatteryStateCharging);

    if (self.isExpanded) {
        self.infoLabel.text = [NSString stringWithFormat:@"%@  •  Pin %d%%%@", timeStr, batInt, charging ? @" ⚡" : @""];
    } else {
        self.infoLabel.text = [NSString stringWithFormat:@"%@ | %d%%", timeStr, batInt];
    }
}

- (void)toggleSize {
    self.isExpanded = !self.isExpanded;
    CGFloat newWidth = self.isExpanded ? 210.0 : 126.0;
    CGFloat newHeight = self.isExpanded ? 42.0 : 34.0;
    CGPoint center = self.center;

    [UIView animateWithDuration:0.35 delay:0 usingSpringWithDamping:0.7 initialSpringVelocity:0.5 options:0 animations:^{
        self.bounds = CGRectMake(0, 0, newWidth, newHeight);
        self.center = center;
        self.layer.cornerRadius = newHeight / 2.0;
        self.infoLabel.frame = self.bounds;
    } completion:nil];
    [self updateInfo];
}

- (void)handlePan:(UIPanGestureRecognizer *)gesture {
    CGPoint translation = [gesture translationInView:self.superview];
    self.center = CGPointMake(self.center.x + translation.x, self.center.y + translation.y);
    [gesture setTranslation:CGPointZero inView:self.superview];
}

@end

static UIWindow *hudWindow = nil;

static void setupDynamicIsland(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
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
        DynamicIslandView *island = [[DynamicIslandView alloc] init];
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
