#import "HynisTheme.h"

// A color that is picked per appearance when it is used, so the launcher follows the system light or dark mode.
static UIColor *HynisDynamicColor(UIColor *light, UIColor *dark) {
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traits) {
        return traits.userInterfaceStyle == UIUserInterfaceStyleDark ? dark : light;
    }];
}

@implementation HynisTheme

+ (UIColor *)backgroundColor {
    return HynisDynamicColor([UIColor colorWithRed:0.949 green:0.949 blue:0.957 alpha:1.0],
                             [UIColor colorWithRed:0.039 green:0.039 blue:0.047 alpha:1.0]);
}

+ (UIColor *)sidebarColor {
    return HynisDynamicColor([UIColor colorWithRed:0.969 green:0.969 blue:0.973 alpha:1.0],
                             [UIColor colorWithRed:0.051 green:0.051 blue:0.059 alpha:1.0]);
}

+ (UIColor *)topBarColor {
    return HynisDynamicColor([UIColor colorWithRed:0.973 green:0.973 blue:0.976 alpha:1.0],
                             [UIColor colorWithRed:0.055 green:0.055 blue:0.063 alpha:1.0]);
}

+ (UIColor *)separatorColor {
    return HynisDynamicColor([UIColor colorWithRed:0.780 green:0.780 blue:0.800 alpha:1.0],
                             [UIColor colorWithRed:0.220 green:0.220 blue:0.227 alpha:1.0]);
}

+ (UIColor *)primaryTextColor {
    return HynisDynamicColor(UIColor.blackColor, UIColor.whiteColor);
}

+ (UIColor *)accentColor {
    return HynisDynamicColor(UIColor.blackColor, UIColor.whiteColor);
}

+ (UIColor *)accentForegroundColor {
    return HynisDynamicColor(UIColor.whiteColor, UIColor.blackColor);
}

#pragma mark - Bars

+ (void)styleNavigationBar:(UINavigationBar *)bar transparent:(BOOL)transparent {
    UINavigationBarAppearance *appearance = [[UINavigationBarAppearance alloc] init];
    if (transparent) {
        [appearance configureWithTransparentBackground];
    } else {
        [appearance configureWithOpaqueBackground];
        appearance.backgroundColor = [self topBarColor];
    }
    NSDictionary *titleAttributes = @{NSForegroundColorAttributeName: [self primaryTextColor]};
    appearance.titleTextAttributes = titleAttributes;
    appearance.largeTitleTextAttributes = titleAttributes;
    appearance.shadowColor = transparent ? UIColor.clearColor : [[self separatorColor] colorWithAlphaComponent:0.6];

    bar.standardAppearance = appearance;
    bar.compactAppearance = appearance;
    if (@available(iOS 15.0, *)) {
        bar.scrollEdgeAppearance = appearance;
    }
    bar.tintColor = [self accentColor];
}

+ (void)styleToolbar:(UIToolbar *)toolbar transparent:(BOOL)transparent {
    UIToolbarAppearance *appearance = [[UIToolbarAppearance alloc] init];
    if (transparent) {
        [appearance configureWithTransparentBackground];
    } else {
        [appearance configureWithOpaqueBackground];
        appearance.backgroundColor = [self topBarColor];
    }
    appearance.shadowColor = transparent ? UIColor.clearColor : [[self separatorColor] colorWithAlphaComponent:0.6];

    toolbar.standardAppearance = appearance;
    if (@available(iOS 15.0, *)) {
        toolbar.scrollEdgeAppearance = appearance;
    }
    // The progress bar in the toolbar follows this tint too.
    toolbar.tintColor = [self accentColor];
}

@end
