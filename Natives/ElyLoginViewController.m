#import <WebKit/WebKit.h>
#import "ElyLoginViewController.h"
#import "utils.h"

extern NSString *ELY_OAUTH_REDIRECT_URI;

@interface ElyLoginViewController () <WKNavigationDelegate>

@property (nonatomic) NSURL *startURL;
@property (nonatomic, copy) void (^completion)(NSString *, NSString *);
@property (nonatomic) WKWebView *webView;
@property (nonatomic) BOOL finished;

@end

@implementation ElyLoginViewController

+ (void)presentWithURL:(NSURL *)url
                  from:(UIViewController *)presenter
            completion:(void (^)(NSString *, NSString *))completion
{
    ElyLoginViewController *vc = [[ElyLoginViewController alloc] init];
    vc.startURL = url;
    vc.completion = completion;
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
    [presenter presentViewController:nav animated:YES completion:nil];
}

- (void)viewDidLoad
{
    [super viewDidLoad];

    self.title = localize(@"login.ely.title", nil);
    self.view.backgroundColor = UIColor.systemBackgroundColor;
    self.edgesForExtendedLayout = UIRectEdgeNone;
    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel
                                                                                          target:self
                                                                                          action:@selector(cancelTapped)];

    self.webView = [[WKWebView alloc] initWithFrame:self.view.bounds configuration:[[WKWebViewConfiguration alloc] init]];
    self.webView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.webView.navigationDelegate = self;
    [self.view addSubview:self.webView];
    [self.webView loadRequest:[NSURLRequest requestWithURL:self.startURL]];
}

- (void)cancelTapped
{
    [self finishWithCode:nil errorMessage:nil];
}

- (void)finishWithCode:(NSString *)code errorMessage:(NSString *)errorMessage
{
    if (self.finished) return;
    self.finished = YES;

    void (^completion)(NSString *, NSString *) = self.completion;
    self.completion = nil;

    UIViewController *presented = self.navigationController ?: (UIViewController *)self;
    [presented dismissViewControllerAnimated:YES completion:^{
        if (completion) completion(code, errorMessage);
    }];
}

#pragma mark - WKNavigationDelegate

- (void)webView:(WKWebView *)webView
decidePolicyForNavigationAction:(WKNavigationAction *)navigationAction
decisionHandler:(void (^)(WKNavigationActionPolicy))decisionHandler
{
    NSURL *url = navigationAction.request.URL;
    NSString *redirect = ELY_OAUTH_REDIRECT_URI;

    if (redirect.length > 0 && [url.absoluteString hasPrefix:redirect]) {
        // The redirect target does not need to exist; read the result from its query and stop here.
        decisionHandler(WKNavigationActionPolicyCancel);

        NSString *code = nil;
        NSString *error = nil;
        for (NSURLQueryItem *item in [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO].queryItems) {
            if ([item.name isEqualToString:@"code"]) {
                code = item.value;
            } else if ([item.name isEqualToString:@"error_description"] || [item.name isEqualToString:@"error"]) {
                error = error ?: item.value;
            }
        }

        if (code.length > 0) {
            [self finishWithCode:code errorMessage:nil];
        } else {
            [self finishWithCode:nil errorMessage:error ?: @"Login failed"];
        }
        return;
    }

    decisionHandler(WKNavigationActionPolicyAllow);
}

@end
