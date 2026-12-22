// SNOWFIELD – iOS-App: startet das komplette Spiel (game/index.html) im Vollbild in einer WKWebView.
#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>
#import <AVFoundation/AVFoundation.h>
#import <CommonCrypto/CommonDigest.h>

@interface GameViewController : UIViewController <WKUIDelegate, WKNavigationDelegate>
@property (nonatomic, strong) WKWebView *web;
@property (nonatomic, strong) NSURL *gameDir;          // daraus läuft das Spiel gerade
@property (nonatomic, strong) NSDictionary *pending;   // gefundene neue Version
@property (nonatomic) BOOL busy;
@property (nonatomic) NSTimeInterval lastCheck;
- (void)checkForUpdate;
@end

/* ---------- Updater: neue Spielversion von GitHub ---------- */
static NSString *const kRaw = @"https://raw.githubusercontent.com/amax8707-collab/ps1-classic/";
static NSString *const kActive = @"spielCommit";
static NSString *const kManifest = @"game-version.json";

static NSString *SHA256Hex(NSData *d) {
    unsigned char h[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(d.bytes, (CC_LONG)d.length, h);
    NSMutableString *s = [NSMutableString string];
    for (int i = 0; i < CC_SHA256_DIGEST_LENGTH; i++) [s appendFormat:@"%02x", h[i]];
    return s;
}
// Nur eine vollständige, saubere Versionsdatei annehmen
static NSDictionary *ParseManifest(NSData *d) {
    if (!d || d.length > 1000000) return nil;
    NSDictionary *m = [NSJSONSerialization JSONObjectWithData:d options:0 error:nil];
    if (![m isKindOfClass:NSDictionary.class]) return nil;
    NSString *c = m[@"commit"]; NSDictionary *f = m[@"files"];
    if (![m[@"build"] isKindOfClass:NSNumber.class] || ![c isKindOfClass:NSString.class] || ![f isKindOfClass:NSDictionary.class]) return nil;
    if ([c rangeOfString:@"^[0-9a-f]{40}$" options:NSRegularExpressionSearch].location == NSNotFound || !f[@"index.html"]) return nil;
    for (NSString *k in f) {
        BOOL ok = [k isEqualToString:@"index.html"] || [k hasPrefix:@"vendor/"] || [k hasPrefix:@"news/"];
        if (!ok || [k containsString:@".."] || ![f[k] isKindOfClass:NSDictionary.class] || ![f[k][@"sha256"] isKindOfClass:NSString.class]) return nil;
    }
    return m;
}
static NSDictionary *ManifestIn(NSURL *dir) {
    return dir ? ParseManifest([NSData dataWithContentsOfURL:[dir URLByAppendingPathComponent:kManifest]]) : nil;
}
static NSURL *UpdateBase(void) {
    NSFileManager *fm = NSFileManager.defaultManager;
    NSURL *u = [[fm URLForDirectory:NSApplicationSupportDirectory inDomain:NSUserDomainMask appropriateForURL:nil create:YES error:nil] URLByAppendingPathComponent:@"spiel" isDirectory:YES];
    [fm createDirectoryAtURL:u withIntermediateDirectories:YES attributes:nil error:nil];
    [u setResourceValue:@YES forKey:NSURLIsExcludedFromBackupKey error:nil];
    return u;
}
// Geladene Version nehmen, wenn sie neuer ist als die in der App mitgelieferte
static NSURL *CurrentGameDir(void) {
    NSURL *bundled = [NSBundle.mainBundle URLForResource:@"game" withExtension:nil];
    NSString *c = [NSUserDefaults.standardUserDefaults stringForKey:kActive];
    if (c.length) {
        NSURL *d = [UpdateBase() URLByAppendingPathComponent:c isDirectory:YES];
        NSDictionary *m = ManifestIn(d);
        if (m && [NSFileManager.defaultManager fileExistsAtPath:[d URLByAppendingPathComponent:@"index.html"].path]
            && [m[@"build"] longLongValue] > [ManifestIn(bundled)[@"build"] longLongValue]) return d;
    }
    return bundled;
}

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
    [self loadGame];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(checkForUpdate) name:UIApplicationDidBecomeActiveNotification object:nil];
    // Wurde ein Update während einer Runde gefunden, erst im Menü fragen
    [NSTimer scheduledTimerWithTimeInterval:15 repeats:YES block:^(NSTimer *t){ [self offerUpdate]; }];
}

- (void)loadGame {
    self.gameDir = CurrentGameDir();
    NSURL *index = [self.gameDir URLByAppendingPathComponent:@"index.html"];
    if (self.gameDir && [NSFileManager.defaultManager fileExistsAtPath:index.path]) {
        [self.web loadFileURL:index allowingReadAccessToURL:self.gameDir];
    } else {
        [self.web loadHTMLString:@"<body style='background:#000;color:#fff;font:20px -apple-system;padding:40px'>Spieldateien fehlen (game/index.html).</body>" baseURL:nil];
    }
}

- (NSURLSession *)session {
    static NSURLSession *s; static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSURLSessionConfiguration *c = NSURLSessionConfiguration.ephemeralSessionConfiguration;
        c.requestCachePolicy = NSURLRequestReloadIgnoringLocalCacheData; c.timeoutIntervalForRequest = 30;
        s = [NSURLSession sessionWithConfiguration:c];
    });
    return s;
}

- (void)checkForUpdate {
    NSTimeInterval now = NSDate.date.timeIntervalSince1970;
    if (self.busy || self.pending || now - self.lastCheck < 300) return;
    self.lastCheck = now;
    NSURL *u = [NSURL URLWithString:[NSString stringWithFormat:@"%@main/%@?t=%.0f", kRaw, kManifest, now]];
    [[self.session dataTaskWithURL:u completionHandler:^(NSData *d, NSURLResponse *r, NSError *e) {
        NSDictionary *m = (!e && [(NSHTTPURLResponse *)r statusCode] == 200) ? ParseManifest(d) : nil;
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!m) { self.lastCheck = 0; return; } // offline: beim nächsten Öffnen erneut versuchen
            if ([m[@"build"] longLongValue] > [ManifestIn(self.gameDir)[@"build"] longLongValue]) { self.pending = m; [self offerUpdate]; }
        });
    }] resume];
}

- (void)offerUpdate {
    if (!self.pending || self.busy || self.presentedViewController || !self.view.window) return;
    // Nie mitten in einer Runde stören
    [self.web evaluateJavaScript:@"(function(){try{return mode==='menu'?1:0}catch(e){return 1}})()" completionHandler:^(id v, NSError *e) {
        if (!self.pending || self.busy || self.presentedViewController) return;
        if (!e && [v respondsToSelector:@selector(intValue)] && [v intValue] == 0) return;
        if (NSProcessInfo.processInfo.environment[@"SNOWFIELD_AUTOUPDATE"]) { [self installUpdate]; return; } // nur für automatische Tests
        UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Update verfügbar" message:@"Es gibt eine neue Version von SNOWFIELD." preferredStyle:UIAlertControllerStyleAlert];
        [a addAction:[UIAlertAction actionWithTitle:@"Später" style:UIAlertActionStyleCancel handler:^(UIAlertAction *x){ self.pending = nil; }]];
        UIAlertAction *go = [UIAlertAction actionWithTitle:@"Jetzt aktualisieren" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){ [self installUpdate]; }];
        [a addAction:go]; a.preferredAction = go;
        [self presentViewController:a animated:YES completion:nil];
    }];
}

- (void)installUpdate {
    NSDictionary *m = self.pending; if (!m || self.busy) return;
    self.busy = YES;
    UIAlertController *p = [UIAlertController alertControllerWithTitle:@"Update wird geladen" message:@"Bitte kurz warten …" preferredStyle:UIAlertControllerStyleAlert];
    void (^start)(void) = ^{
        NSURL *from = self.gameDir;
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
            BOOL ok = [self download:m from:from progress:^(NSUInteger i, NSUInteger n) {
                dispatch_async(dispatch_get_main_queue(), ^{ p.message = [NSString stringWithFormat:@"Datei %lu von %lu", (unsigned long)i, (unsigned long)n]; });
            }];
            dispatch_async(dispatch_get_main_queue(), ^{
                self.busy = NO; self.pending = nil;
                [p dismissViewControllerAnimated:YES completion:^{
                    if (ok) { [self loadGame]; return; }
                    UIAlertController *f = [UIAlertController alertControllerWithTitle:@"Update nicht geladen" message:@"Prüfe deine Internetverbindung und öffne die App noch einmal. Du kannst mit der bisherigen Version weiterspielen." preferredStyle:UIAlertControllerStyleAlert];
                    [f addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
                    [self presentViewController:f animated:YES completion:nil];
                }];
            });
        });
    };
    [self presentViewController:p animated:YES completion:start];
}

// Erst alles in einen neuen Ordner laden und prüfen, dann umschalten: Bricht es ab, bleibt die alte Version unberührt
- (BOOL)download:(NSDictionary *)m from:(NSURL *)from progress:(void (^)(NSUInteger, NSUInteger))progress {
    NSFileManager *fm = NSFileManager.defaultManager; NSURL *base = UpdateBase(); NSString *commit = m[@"commit"];
    NSURL *tmp = [base URLByAppendingPathComponent:@"neu" isDirectory:YES], *dst = [base URLByAppendingPathComponent:commit isDirectory:YES];
    [fm removeItemAtURL:tmp error:nil];
    NSDictionary *files = m[@"files"], *old = ManifestIn(from)[@"files"]; NSUInteger i = 0;
    for (NSString *path in files) {
        progress(++i, files.count);
        NSURL *out = [tmp URLByAppendingPathComponent:path]; NSString *sha = files[path][@"sha256"];
        [fm createDirectoryAtURL:out.URLByDeletingLastPathComponent withIntermediateDirectories:YES attributes:nil error:nil];
        NSData *data = nil;
        if ([old[path][@"sha256"] isEqual:sha]) data = [NSData dataWithContentsOfURL:[from URLByAppendingPathComponent:path]];
        if (!data || ![SHA256Hex(data) isEqualToString:sha]) {
            NSString *enc = [path stringByAddingPercentEncodingWithAllowedCharacters:NSCharacterSet.URLPathAllowedCharacterSet];
            NSURL *u = [NSURL URLWithString:[NSString stringWithFormat:@"%@%@/%@", kRaw, commit, enc]];
            __block NSData *got = nil; dispatch_semaphore_t sem = dispatch_semaphore_create(0);
            [[self.session dataTaskWithURL:u completionHandler:^(NSData *d, NSURLResponse *r, NSError *e) {
                if (!e && [(NSHTTPURLResponse *)r statusCode] == 200) got = d;
                dispatch_semaphore_signal(sem);
            }] resume];
            dispatch_semaphore_wait(sem, DISPATCH_TIME_FOREVER);
            data = got;
            if (!data || ![SHA256Hex(data) isEqualToString:sha]) return NO;
        }
        if (![data writeToURL:out options:NSDataWritingAtomic error:nil]) return NO;
    }
    NSData *mj = [NSJSONSerialization dataWithJSONObject:m options:0 error:nil];
    if (![mj writeToURL:[tmp URLByAppendingPathComponent:kManifest] atomically:YES]) return NO;
    [fm removeItemAtURL:dst error:nil];
    if (![fm moveItemAtURL:tmp toURL:dst error:nil]) return NO;
    [NSUserDefaults.standardUserDefaults setObject:commit forKey:kActive];
    for (NSURL *u in [fm contentsOfDirectoryAtURL:base includingPropertiesForKeys:nil options:0 error:nil])
        if (![u.lastPathComponent isEqualToString:commit]) [fm removeItemAtURL:u error:nil];
    NSLog(@"SNOWFIELD Update installiert: %@", commit);
    return YES;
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
