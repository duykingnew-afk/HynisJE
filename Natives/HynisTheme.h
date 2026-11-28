#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

// The colors of the Witch launcher look. Each one switches between light and dark with the system appearance.
@interface HynisTheme : NSObject

// Background of the launcher screens.
+ (UIColor *)backgroundColor;
// Background of plain lists, such as the sidebar.
+ (UIColor *)sidebarColor;
// Background of navigation bars and toolbars, when no launcher background is set.
+ (UIColor *)topBarColor;
+ (UIColor *)separatorColor;
+ (UIColor *)primaryTextColor;
// Monochrome accent, as in Witch: black in light mode, white in dark mode.
+ (UIColor *)accentColor;
// Text and icons drawn on top of accentColor.
+ (UIColor *)accentForegroundColor;

// Styles a navigation bar or toolbar. A transparent one lets the launcher background show through.
+ (void)styleNavigationBar:(UINavigationBar *)bar transparent:(BOOL)transparent;
+ (void)styleToolbar:(UIToolbar *)toolbar transparent:(BOOL)transparent;

@end

NS_ASSUME_NONNULL_END
