#import <UIKit/UIKit.h>

// The launcher background: a looping video (with its sound, unless turned off) or a still image shown behind
// the launcher screens. The chosen file is copied into the launcher folder, so it keeps working after the
// original is moved or deleted.
@interface HynisBackground : NSObject

// Puts the background behind the subviews of host. Call this when the launcher screen is created.
+ (void)installInView:(UIView *)host;
// Applies the saved settings again, after a background was chosen, removed or changed.
+ (void)reload;
// Makes table views, cells, bars and controller root views of a launcher screen see-through while a background
// is set. Does nothing when no background is set, except resetting bars.
+ (void)applyTransparencyToView:(UIView *)root;
// Stops playback while a game is running, and resumes it afterwards.
+ (void)pause;
+ (void)resume;

+ (BOOL)hasBackground;
+ (NSString *)currentBackgroundTitle;
+ (BOOL)videoSoundEnabled;
+ (void)setVideoSoundEnabled:(BOOL)enabled;
// Copies a picked file into the launcher folder and makes it the active background.
+ (void)importFileAtURL:(NSURL *)url isVideo:(BOOL)isVideo completion:(void (^)(BOOL success))completion;
+ (void)removeBackground;

@end
