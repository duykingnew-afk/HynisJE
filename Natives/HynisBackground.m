#import <AVFoundation/AVFoundation.h>
#import "HynisBackground.h"
#import "LauncherPreferences.h"
#import "utils.h"

static NSString * const kPrefVideoPath = @"background.video_path";
static NSString * const kPrefImagePath = @"background.image_path";
static NSString * const kPrefVideoSound = @"background.video_sound";

// A view whose layer is the player layer, so the video always fills the view.
@interface HynisBackgroundVideoView : UIView
@property (nonatomic, readonly) AVPlayerLayer *playerLayer;
@end

@implementation HynisBackgroundVideoView

+ (Class)layerClass {
    return AVPlayerLayer.class;
}

- (AVPlayerLayer *)playerLayer {
    return (AVPlayerLayer *)self.layer;
}

@end

@interface HynisBackground ()
@property (nonatomic, weak) UIView *host;
@property (nonatomic) UIView *container;
@property (nonatomic) UIImageView *imageView;
@property (nonatomic) HynisBackgroundVideoView *videoView;
@property (nonatomic) AVQueuePlayer *player;
@property (nonatomic) AVPlayerLooper *looper;
@property (nonatomic, copy) NSString *loadedVideoPath;
@property (nonatomic) BOOL paused;

- (void)loadVideoAtPath:(NSString *)path;
- (void)unloadVideo;
- (void)applySound:(BOOL)soundOn;
- (void)updatePlayback;
- (void)applicationStateChanged;

+ (void)clearBackgroundFilesExcept:(NSString *)keep;
+ (void)makeViewTreeTransparent:(BOOL)transparent view:(UIView *)view host:(UIView *)host skipped:(UIView *)skipped;
@end

// The stored path for key, or nil when nothing is stored or the file is gone.
static NSString *storedPath(NSString *key) {
    id value = getPrefObject(key);
    if (![value isKindOfClass:NSString.class] || [value length] == 0) return nil;
    return [NSFileManager.defaultManager isReadableFileAtPath:value] ? value : nil;
}

@implementation HynisBackground

#pragma mark - Shared instance

+ (instancetype)shared {
    static HynisBackground *instance;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[HynisBackground alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _container = [[UIView alloc] init];
        _container.userInteractionEnabled = NO;
        _container.hidden = YES;
        _container.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;

        _imageView = [[UIImageView alloc] init];
        _imageView.contentMode = UIViewContentModeScaleAspectFill;
        _imageView.clipsToBounds = YES;
        _imageView.hidden = YES;
        _imageView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [_container addSubview:_imageView];

        _videoView = [[HynisBackgroundVideoView alloc] init];
        _videoView.userInteractionEnabled = NO;
        _videoView.hidden = YES;
        _videoView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _videoView.playerLayer.videoGravity = AVLayerVideoGravityResizeAspectFill;
        [_container addSubview:_videoView];

        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        [center addObserver:self selector:@selector(applicationStateChanged)
                       name:UIApplicationDidBecomeActiveNotification object:nil];
        [center addObserver:self selector:@selector(applicationStateChanged)
                       name:UIApplicationDidEnterBackgroundNotification object:nil];
    }
    return self;
}

#pragma mark - Settings

+ (NSString *)storageDirectory {
    return [NSString stringWithFormat:@"%s/background", getenv("HYNIS_HOME")];
}

+ (NSString *)activeVideoPath {
    return storedPath(kPrefVideoPath);
}

+ (NSString *)activeImagePath {
    return storedPath(kPrefImagePath);
}

+ (BOOL)hasBackground {
    return [self activeVideoPath] != nil || [self activeImagePath] != nil;
}

+ (NSString *)currentBackgroundTitle {
    if ([self activeVideoPath]) return localize(@"background.video", nil);
    if ([self activeImagePath]) return localize(@"background.image", nil);
    return localize(@"background.none", nil);
}

+ (BOOL)videoSoundEnabled {
    return getPrefBool(kPrefVideoSound);
}

+ (void)setVideoSoundEnabled:(BOOL)enabled {
    setPrefBool(kPrefVideoSound, enabled);
    [self reload];
}

// Deletes the stored background files except keep (pass nil to delete all of them).
+ (void)clearBackgroundFilesExcept:(NSString *)keep {
    for (NSString *key in @[kPrefVideoPath, kPrefImagePath]) {
        NSString *path = storedPath(key);
        if (path && ![path isEqualToString:keep]) {
            [NSFileManager.defaultManager removeItemAtPath:path error:nil];
        }
    }
}

+ (void)importFileAtURL:(NSURL *)url isVideo:(BOOL)isVideo completion:(void (^)(BOOL))completion {
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        // Files from the document picker may live outside the app, so they are accessed as security-scoped.
        BOOL scoped = [url startAccessingSecurityScopedResource];
        NSString *extension = url.pathExtension.length > 0 ? url.pathExtension : (isVideo ? @"mp4" : @"img");
        NSString *name = [NSString stringWithFormat:@"%@-%@.%@",
            isVideo ? @"video" : @"image", [[NSUUID UUID] UUIDString], extension];
        NSString *directory = [self storageDirectory];
        [NSFileManager.defaultManager createDirectoryAtPath:directory withIntermediateDirectories:YES attributes:nil error:nil];
        NSString *destination = [directory stringByAppendingPathComponent:name];

        NSError *error = nil;
        BOOL copied = [NSFileManager.defaultManager copyItemAtURL:url toURL:[NSURL fileURLWithPath:destination] error:&error];
        if (scoped) [url stopAccessingSecurityScopedResource];
        if (!copied) {
            NSLog(@"[Background] Could not copy %@: %@", url.path, error);
        }

        dispatch_async(dispatch_get_main_queue(), ^{
            if (copied) {
                // Only one background is active at a time.
                [self clearBackgroundFilesExcept:destination];
                setPrefObject(kPrefVideoPath, isVideo ? destination : @"");
                setPrefObject(kPrefImagePath, isVideo ? @"" : destination);
                [self reload];
            }
            if (completion) completion(copied);
        });
    });
}

+ (void)removeBackground {
    [self clearBackgroundFilesExcept:nil];
    setPrefObject(kPrefVideoPath, @"");
    setPrefObject(kPrefImagePath, @"");
    [self reload];
}

#pragma mark - Showing the background

+ (void)installInView:(UIView *)host {
    HynisBackground *background = self.shared;
    background.host = host;
    background.container.frame = host.bounds;
    // Behind every other subview of host, so the launcher screens are drawn on top of it.
    [host insertSubview:background.container atIndex:0];
    [self reload];
}

+ (void)reload {
    HynisBackground *background = self.shared;
    NSString *videoPath = [self activeVideoPath];
    NSString *imagePath = [self activeImagePath];

    if (videoPath) {
        background.imageView.image = nil;
        background.imageView.hidden = YES;
        background.videoView.hidden = NO;
        [background loadVideoAtPath:videoPath];
    } else if (imagePath) {
        [background unloadVideo];
        background.imageView.image = [UIImage imageWithContentsOfFile:imagePath];
        background.imageView.hidden = NO;
        background.videoView.hidden = YES;
    } else {
        [background unloadVideo];
        background.imageView.image = nil;
        background.imageView.hidden = YES;
        background.videoView.hidden = YES;
    }
    background.container.hidden = (videoPath == nil && imagePath == nil);

    [self applyTransparencyToView:background.host];
    [background updatePlayback];
}

- (void)loadVideoAtPath:(NSString *)path {
    if (self.player && [self.loadedVideoPath isEqualToString:path]) {
        [self applySound:HynisBackground.videoSoundEnabled];
        return;
    }
    [self unloadVideo];

    AVPlayerItem *item = [AVPlayerItem playerItemWithURL:[NSURL fileURLWithPath:path]];
    // The game needs memory, so only a short buffer is kept ahead of playback.
    item.preferredForwardBufferDuration = 2;
    AVQueuePlayer *queue = [[AVQueuePlayer alloc] init];
    queue.allowsExternalPlayback = NO;
    queue.preventsDisplaySleepDuringVideoPlayback = NO;
    // The looper repeats the video from start to end without a gap.
    self.looper = [AVPlayerLooper playerLooperWithPlayer:queue templateItem:item];
    self.player = queue;
    self.loadedVideoPath = path;
    self.videoView.playerLayer.player = queue;
    [self applySound:HynisBackground.videoSoundEnabled];
}

- (void)unloadVideo {
    [self.player pause];
    self.videoView.playerLayer.player = nil;
    self.looper = nil;
    self.player = nil;
    self.loadedVideoPath = nil;
}

- (void)applySound:(BOOL)soundOn {
    if (soundOn) {
        // Ambient and mixing: the video's sound plays under other audio and never takes the session over.
        [AVAudioSession.sharedInstance setCategory:AVAudioSessionCategoryAmbient
                                       withOptions:AVAudioSessionCategoryOptionMixWithOthers
                                             error:nil];
    }
    self.player.muted = !soundOn;
    self.player.volume = soundOn ? 1.0f : 0.0f;
}

// Plays only while the launcher is on screen, the app is active and no game is running.
- (void)updatePlayback {
    BOOL visible = self.host.window != nil;
    BOOL active = UIApplication.sharedApplication.applicationState == UIApplicationStateActive;
    if (self.player && visible && active && !self.paused) {
        [self.player play];
    } else {
        [self.player pause];
    }
}

- (void)applicationStateChanged {
    [self updatePlayback];
}

+ (void)pause {
    HynisBackground *background = self.shared;
    background.paused = YES;
    [background updatePlayback];
}

+ (void)resume {
    HynisBackground *background = self.shared;
    background.paused = NO;
    [background updatePlayback];
}

#pragma mark - Transparency

+ (void)applyTransparencyToView:(UIView *)root {
    HynisBackground *background = self.shared;
    [self makeViewTreeTransparent:[self hasBackground] view:root host:background.host skipped:background.container];
}

+ (void)makeViewTreeTransparent:(BOOL)transparent view:(UIView *)view host:(UIView *)host skipped:(UIView *)skipped {
    if (!view || view == skipped) return;

    if ([view isKindOfClass:UINavigationBar.class]) {
        UINavigationBar *bar = (UINavigationBar *)view;
        UIImage *blank = transparent ? [[UIImage alloc] init] : nil;
        [bar setBackgroundImage:blank forBarMetrics:UIBarMetricsDefault];
        bar.shadowImage = blank;
    } else if ([view isKindOfClass:UIToolbar.class]) {
        UIToolbar *toolbar = (UIToolbar *)view;
        UIImage *blank = transparent ? [[UIImage alloc] init] : nil;
        [toolbar setBackgroundImage:blank forToolbarPosition:UIBarPositionAny barMetrics:UIBarMetricsDefault];
        [toolbar setShadowImage:blank forToolbarPosition:UIBarPositionAny];
    } else if (transparent && view != host) {
        if ([view isKindOfClass:UITableViewCell.class]) {
            view.backgroundColor = UIColor.clearColor;
            if (@available(iOS 14.0, *)) {
                ((UITableViewCell *)view).backgroundConfiguration = UIBackgroundConfiguration.clearConfiguration;
            }
        } else if ([view isKindOfClass:UITableView.class] || [view isKindOfClass:UICollectionView.class]) {
            view.backgroundColor = UIColor.clearColor;
        } else {
            // The root view of a view controller, i.e. a whole screen.
            UIResponder *owner = view.nextResponder;
            if ([owner isKindOfClass:UIViewController.class] && ((UIViewController *)owner).view == view) {
                view.backgroundColor = UIColor.clearColor;
            }
        }
    }

    for (UIView *child in view.subviews) {
        [self makeViewTreeTransparent:transparent view:child host:host skipped:skipped];
    }
}

@end
