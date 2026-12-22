// SNOWFIELD – iOS-App: startet das komplette Spiel (game/index.html) im Vollbild in einer WKWebView.
#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>
#import <AVFoundation/AVFoundation.h>

@interface GameViewController : UIViewController <WKUIDelegate, WKNavigationDelegate>
@property (nonatomic, strong) WKWebView *web;
@end

@implementation GameViewController

- (void)loadView {
    WKWebViewConfiguration *cfg = [WKWebViewConfiguration new];
    cfg.allowsInlineMediaPlayback = YES;
    cfg.mediaTypesRequiringUserActionForPlayback = WKAudiovisualMediaTypeNone;
    cfg.websiteDataStore = [WKWebsiteDataStore defaultDataStore]; // Spielstand + Anmeldung bleiben gespeichert
    // Lokale Spieldateien dürfen sich gegenseitig laden (vendor/*.js)
    @try { [cfg.preferences setValue:@YES forKey:@"allowFileAccessFromFileURLs"]; } @catch (NSException *e) {}
    @try { [cfg setValue:@YES forKey:@"allowUniversalAccessFromFileURLs"]; } @catch (NSException *e) {}

    // Die App ist schon im Vollbild: Vollbild-Anfragen des Spiels still bestätigen (sonst erscheint ein Hinweis)
    NSString *js = @"window.SNOWFIELD_APP=true;(function(){var r=document.documentElement;if(!r.requestFullscreen&&!r.webkitRequestFullscreen){r.requestFullscreen=function(){return Promise.resolve()};}})();";
    [cfg.userContentController addUserScript:[[WKUserScript alloc] initWithSource:js injectionTime:WKUserScriptInjectionTimeAtDocumentStart forMainFrameOnly:YES]];
    WKWebView *w = [[WKWebView alloc] initWithFrame:CGRectZero configuration:cfg];
    w.opaque = NO;
    w.backgroundColor = UIColor.blackColor;
    w.scrollView.backgroundColor = UIColor.blackColor;
    w.scrollView.scrollEnabled = NO;
    w.scrollView.bounces = NO;
    w.scrollView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    w.allowsBackForwardNavigationGestures = NO;
    w.allowsLinkPreview = NO;
    if (@available(iOS 16.4, *)) { w.inspectable = YES; } // Fehlersuche über Safari > Entwickler
    w.UIDelegate = self;
    w.navigationDelegate = self;
    self.web = w;
    self.view = w;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    NSURL *dir = [[NSBundle mainBundle] URLForResource:@"game" withExtension:nil];
    NSURL *index = [dir URLByAppendingPathComponent:@"index.html"];
    if (dir && [[NSFileManager defaultManager] fileExistsAtPath:index.path]) {
        [self.web loadFileURL:index allowingReadAccessToURL:dir];
    } else {
        [self.web loadHTMLString:@"<body style='background:#000;color:#fff;font:20px -apple-system;padding:40px'>Spieldateien fehlen (game/index.html).</body>" baseURL:nil];
    }
}

// Vollbild: keine Statusleiste, Home-Balken ausblenden, Wischgesten am Rand nicht sofort auslösen
- (BOOL)prefersStatusBarHidden { return YES; }
- (BOOL)prefersHomeIndicatorAutoHidden { return YES; }
- (UIRectEdge)preferredScreenEdgesDeferringSystemGestures { return UIRectEdgeAll; }
- (UIInterfaceOrientationMask)supportedInterfaceOrientations { return UIInterfaceOrientationMaskLandscape; }
- (UIInterfaceOrientation)preferredInterfaceOrientationForPresentation { return UIInterfaceOrientationLandscapeRight; }

// Wenn iOS die Web-Ansicht im Hintergrund beendet: neu laden statt schwarzem Bild
- (void)webViewWebContentProcessDidTerminate:(WKWebView *)webView { [webView reload]; }

// Links mit target=_blank (z. B. Bot-Hosting, Hilfe) im Safari öffnen
- (WKWebView *)webView:(WKWebView *)webView createWebViewWithConfiguration:(WKWebViewConfiguration *)configuration
   forNavigationAction:(WKNavigationAction *)navigationAction windowFeatures:(WKWindowFeatures *)windowFeatures {
    NSURL *u = navigationAction.request.URL;
    if (u) [[UIApplication sharedApplication] openURL:u options:@{} completionHandler:nil];
    return nil;
}

// Seitenwechsel nach außen (http/https im Hauptfenster) ebenfalls im Safari öffnen, damit das Spiel nicht verschwindet
- (void)webView:(WKWebView *)webView decidePolicyForNavigationAction:(WKNavigationAction *)a decisionHandler:(void (^)(WKNavigationActionPolicy))h {
    NSURL *u = a.request.URL; NSString *s = u.scheme.lowercaseString;
    BOOL main = a.targetFrame == nil || a.targetFrame.isMainFrame;
    if (main && a.navigationType == WKNavigationTypeLinkActivated && ([s isEqualToString:@"http"] || [s isEqualToString:@"https"])) {
        [[UIApplication sharedApplication] openURL:u options:@{} completionHandler:nil];
        h(WKNavigationActionPolicyCancel); return;
    }
    h(WKNavigationActionPolicyAllow);
}

// alert / confirm / prompt aus dem Spiel als iOS-Dialoge
- (void)webView:(WKWebView *)webView runJavaScriptAlertPanelWithMessage:(NSString *)message initiatedByFrame:(WKFrameInfo *)frame completionHandler:(void (^)(void))done {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:nil message:message preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){ done(); }]];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)webView:(WKWebView *)webView runJavaScriptConfirmPanelWithMessage:(NSString *)message initiatedByFrame:(WKFrameInfo *)frame completionHandler:(void (^)(BOOL))done {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:nil message:message preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Abbrechen" style:UIAlertActionStyleCancel handler:^(UIAlertAction *x){ done(NO); }]];
    [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){ done(YES); }]];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)webView:(WKWebView *)webView runJavaScriptTextInputPanelWithPrompt:(NSString *)prompt defaultText:(NSString *)text initiatedByFrame:(WKFrameInfo *)frame completionHandler:(void (^)(NSString *))done {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:nil message:prompt preferredStyle:UIAlertControllerStyleAlert];
    [a addTextFieldWithConfigurationHandler:^(UITextField *f){ f.text = text; }];
    [a addAction:[UIAlertAction actionWithTitle:@"Abbrechen" style:UIAlertActionStyleCancel handler:^(UIAlertAction *x){ done(nil); }]];
    [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){ done(a.textFields.firstObject.text); }]];
    [self presentViewController:a animated:YES completion:nil];
}
@end

@interface AppDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation AppDelegate
- (BOOL)application:(UIApplication *)app didFinishLaunchingWithOptions:(NSDictionary *)opts {
    // Ton auch bei stummgeschaltetem iPhone abspielen, andere Musik darf weiterlaufen
    [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayback withOptions:AVAudioSessionCategoryOptionMixWithOthers error:nil];
    [[AVAudioSession sharedInstance] setActive:YES error:nil];
    [UIApplication sharedApplication].idleTimerDisabled = YES; // Bildschirm geht beim Spielen nicht aus
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.backgroundColor = UIColor.blackColor;
    self.window.rootViewController = [GameViewController new];
    [self.window makeKeyAndVisible];
    return YES;
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([AppDelegate class]));
    }
}
