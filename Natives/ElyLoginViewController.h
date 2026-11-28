#import <UIKit/UIKit.h>

// Shows the Ely.by OAuth page in a web view. When the browser reaches the configured
// redirect URI, the authorization code (or an error message) is passed to completion.
// completion is called with nil/nil when the user cancels.
@interface ElyLoginViewController : UIViewController

+ (void)presentWithURL:(NSURL *)url
                  from:(UIViewController *)presenter
            completion:(void (^)(NSString * _Nullable code, NSString * _Nullable errorMessage))completion;

@end
