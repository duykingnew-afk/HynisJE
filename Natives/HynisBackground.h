#import <UIKit/UIKit.h>

// The launcher background: a looping video (with its sound, unless turned off) or a still image shown behind
// the launcher screens. The chosen file is copied into the launcher folder, so it keeps working after the
// original is moved or deleted.
@interface HynisBackground : NSObject

// Puts the background behind the subviews of host. Call this when the launcher screen is created.
+ (void)installInView:(UIView *)host;
// Applies the saved settings again, after a background was chosen, removed or changed.
+ (void)reload;
// Styles the bars, table views and controller root views under root. While a background is set they are
// see-through; otherwise they get the Witch theme colors. Call it again when the background changes.
+ (void)applyTransparencyToView:(UIView *)root;
// The same for one screen, using its own navigation stack. Sheets presented over the launcher stay opaque.
+ (void)applyTransparencyToScreen:(UIViewController *)screen;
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
