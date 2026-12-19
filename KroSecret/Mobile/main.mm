// KroSecret • Dev @krofullpower
#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>
#import <AVFAudio/AVFAudio.h>
#import <AVFoundation/AVFoundation.h>
#import "Room.h"
#include "Preview.hpp"

@interface Console : UIViewController <WKNavigationDelegate, WKScriptMessageHandler>
@end
@implementation Console {
    WKWebView *_web;
    NSURL *_entry;
    kro::Bus _bus;
    kro::Patch _patch;
    Room *_room;
    Social *_social;
    NSNumber *_ticket;
    NSString *_service, *_title;
    BOOL _online, _locked, _asking, _checking, _speaker;
    unsigned _counter, _muteRequest;
    AVAudioEngine *_capture, *_modeEngine;
    NSString *_invitation;
    BOOL _voiceProcessing;
    unsigned _meterTicks, _lastCycles, _stalled;
    NSMutableData *_sample;
    double _rate;
    NSTimer *_meter, *_previewTimer;
    AVAudioEngine *_player;
    std::shared_ptr<kro::Preview> _preview;
    NSNumber *_previewID;
}
- (UIStatusBarStyle)preferredStatusBarStyle {
    return UIStatusBarStyleLightContent;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:.05 green:.24 blue:.73 alpha:1];
    WKWebViewConfiguration *cfg = [WKWebViewConfiguration new];
    cfg.websiteDataStore = WKWebsiteDataStore.nonPersistentDataStore;
    cfg.mediaTypesRequiringUserActionForPlayback = WKAudiovisualMediaTypeNone;
    [cfg.userContentController addScriptMessageHandler:self name:@"consoleBus"];
    _web = [[WKWebView alloc] initWithFrame:self.view.bounds configuration:cfg];
    _web.navigationDelegate = self;
    _web.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _web.scrollView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    _web.scrollView.bounces = NO;
    _web.opaque = NO;
    [self.view addSubview:_web];
    _entry = [NSBundle.mainBundle URLForResource:@"index" withExtension:@"html" subdirectory:@"Web"];
    [_web loadFileURL:_entry allowingReadAccessToURL:_entry.URLByDeletingLastPathComponent];
    __weak Console *weak = self;
    _social = [[Social alloc] initWithSink:^(NSDictionary *m) {
        [weak event:m];
    }];
    [NSNotificationCenter.defaultCenter addObserver:self
                                           selector:@selector(didReturn:)
                                               name:UIApplicationDidBecomeActiveNotification
                                             object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self
                                           selector:@selector(interrupted:)
                                               name:AVAudioSessionInterruptionNotification
                                             object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self
                                           selector:@selector(background:)
                                               name:UIApplicationDidEnterBackgroundNotification
                                             object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self
                                           selector:@selector(changed:)
                                               name:AVAudioSessionRouteChangeNotification
                                             object:nil];
}
- (void)webView:(WKWebView *)web
    decidePolicyForNavigationAction:(WKNavigationAction *)a
                    decisionHandler:(void (^)(WKNavigationActionPolicy))decision {
    decision((a.targetFrame.isMainFrame && a.request.URL.isFileURL &&
              [a.request.URL.path isEqual:_entry.path])
                 ? WKNavigationActionPolicyAllow
                 : WKNavigationActionPolicyCancel);
}
- (void)webViewWebContentProcessDidTerminate:(WKWebView *)web {
    [self leave];
    [self finishSample:NO];
    [self stopModeEngine];
    [self stopPreview];
    [web reload];
}
- (void)display:(NSDictionary *)m {
    [_web callAsyncJavaScript:@"window.receive(msg)"
                    arguments:@{@"msg" : m}
                      inFrame:nil
               inContentWorld:WKContentWorld.pageWorld
            completionHandler:nil];
}
- (void)note:(NSString *)text {
    [self display:@{@"event" : @"notice", @"text" : text}];
}
- (void)interrupted:(NSNotification *)msg {
    if ([msg.userInfo[AVAudioSessionInterruptionTypeKey] unsignedIntegerValue] !=
        AVAudioSessionInterruptionTypeBegan)
        return;
    dispatch_async(dispatch_get_main_queue(), ^{
        [self leave];
        [self finishSample:NO];
        [self stopPreview];
        [self stopModeEngine];
        [self reportMode];
    });
}
- (void)changed:(NSNotification *)msg {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (self->_ticket) {
            BOOL speaker = NO;
            for (AVAudioSessionPortDescription *port in AVAudioSession.sharedInstance.currentRoute.outputs)
                speaker |= [port.portType isEqualToString:AVAudioSessionPortBuiltInSpeaker];
            self->_speaker = speaker;
            [self display:@{@"event" : @"speaker", @"value" : @(speaker)}];
        }
        if ([msg.userInfo[AVAudioSessionRouteChangeReasonKey] unsignedIntegerValue] !=
            AVAudioSessionRouteChangeReasonOldDeviceUnavailable)
            return;
        [self mute:YES];
        [self finishSample:NO];
        [self stopPreview];
        [self stopModeEngine];
        [self reportMode];
    });
}
- (void)background:(NSNotification *)msg {
    [self stopPreview];
    [self stopModeEngine];
    [self finishSample:NO];
    if (_ticket && !_online)
        [self leave];
    [self display:@{@"event" : @"background"}];
}
- (void)permission:(void (^)(void))go {
    if (_asking || _checking || _ticket || _modeEngine)
        return;
    [self stopPreview];
    _asking = YES;
    [AVAudioSession.sharedInstance requestRecordPermission:^(BOOL granted) {
        dispatch_async(dispatch_get_main_queue(), ^{
            self->_asking = NO;
            if (!granted) {
                [self note:@"اسمح بالمايك من إعدادات الآيفون ثم جرّب مجددًا."];
                return;
            }
            if (UIApplication.sharedApplication.applicationState == UIApplicationStateBackground)
                return;
            go();
        });
    }];
}
- (BOOL)activate:(BOOL)call {
    AVAudioSession *s = AVAudioSession.sharedInstance;
    NSError *err = nil;
    if (![s setCategory:AVAudioSessionCategoryPlayAndRecord
                   mode:call ? AVAudioSessionModeVoiceChat : AVAudioSessionModeDefault
                options:AVAudioSessionCategoryOptionAllowBluetoothHFP
                  error:&err])
        return NO;
    [s setPreferredSampleRate:48000 error:nil];
    return [s setActive:YES error:&err];
}
- (void)speaker:(BOOL)enabled {
    NSError *err = nil;
    AVAudioSessionPortOverride port =
        enabled ? AVAudioSessionPortOverrideSpeaker : AVAudioSessionPortOverrideNone;
    if (![AVAudioSession.sharedInstance overrideOutputAudioPort:port error:&err]) {
        [self note:@"تعذّر تغيير مخرج الصوت."];
        return;
    }
    _speaker = enabled;
    [self display:@{@"event" : @"speaker", @"value" : @(_speaker)}];
}
// Apple's mic preference belongs to the user and may differ from what a route supports.
- (void)reportMode {
    [self display:@{
        @"event" : @"micMode",
        @"preferred" : @((int)AVCaptureDevice.preferredMicrophoneMode),
        @"active" : @((int)AVCaptureDevice.activeMicrophoneMode),
        @"running" : @((BOOL)(_modeEngine || (_checking && _voiceProcessing) || _online))
    }];
}
- (void)stopModeEngine {
    if (!_modeEngine)
        return;
    [_modeEngine stop];
    [_modeEngine.inputNode removeTapOnBus:0];
    _modeEngine = nil;
    [AVAudioSession.sharedInstance setActive:NO
                                 withOptions:AVAudioSessionSetActiveOptionNotifyOthersOnDeactivation
                                       error:nil];
    [self reportMode];
}
- (void)didReturn:(NSNotification *)notification {
    [self reportMode];
    if (_modeEngine)
        [self stopModeEngine];
}
- (void)showModes {
    if (_online || _checking || _modeEngine) {
        [self reportMode];
        [AVCaptureDevice showSystemUserInterface:AVCaptureSystemUserInterfaceMicrophoneModes];
        return;
    }
    if (_ticket) {
        [self note:@"انتظر اكتمال الاتصال."];
        return;
    }
    // Start a disposable Voice I/O path when the phone isn't already on a call.
    // Its input is discarded and never added to an audition or to a network stream.
    [self permission:^{
        if (![self activate:YES]) {
            [self note:@"تعذّر فتح المايك."];
            return;
        }
        AVAudioEngine *engine = [AVAudioEngine new];
        AVAudioInputNode *input = engine.inputNode;
        NSError *err = nil;
        if (![input setVoiceProcessingEnabled:YES error:&err] ||
            ![input outputFormatForBus:0].channelCount) {
            [AVAudioSession.sharedInstance setActive:NO error:nil];
            [self note:@"جرّب مايك الآيفون. المسار الحالي لا يدعم معالجة الصوت."];
            return;
        }
        [input installTapOnBus:0
                    bufferSize:1024
                        format:nil
                         block:^(AVAudioPCMBuffer *b, AVAudioTime *t){
                         }];
        self->_modeEngine = engine;
        if (![engine startAndReturnError:&err]) {
            [self stopModeEngine];
            [self note:@"تعذّر تشغيل نمط المايك."];
            return;
        }
        [self reportMode];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC / 4), dispatch_get_main_queue(), ^{
            if (self->_modeEngine == engine &&
                UIApplication.sharedApplication.applicationState == UIApplicationStateActive)
                [AVCaptureDevice showSystemUserInterface:AVCaptureSystemUserInterfaceMicrophoneModes];
        });
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 25 * NSEC_PER_SEC), dispatch_get_main_queue(),
                       ^{
                           if (self->_modeEngine == engine)
                               [self stopModeEngine];
                       });
    }];
}
- (void)stopPreview {
    if (!_previewID)
        return;
    NSNumber *token = _previewID;
    _previewID = nil;
    [_previewTimer invalidate];
    _previewTimer = nil;
    [_player stop];
    _player = nil;
    _preview.reset();
    [AVAudioSession.sharedInstance setActive:NO
                                 withOptions:AVAudioSessionSetActiveOptionNotifyOthersOnDeactivation
                                       error:nil];
    [self display:@{@"event": @"previewEnd", @"id": token}];
}
- (BOOL)startPreview:(NSDictionary *)m {
    [self stopPreview];
    int rate = [m[@"rate"] intValue];
    NSString *encoded = m[@"audio"];
    if (_ticket || _checking || _asking || _modeEngine || rate < 8000 || rate > 96000 ||
        ![encoded isKindOfClass:NSString.class] || encoded.length > 2600000)
        return NO;
    NSData *data = [[NSData alloc] initWithBase64EncodedString:encoded options:0];
    if (!data.length || data.length % sizeof(float) || data.length > 5 * rate * sizeof(float))
        return NO;
    AVAudioSession *session = AVAudioSession.sharedInstance;
    if (![session setCategory:AVAudioSessionCategoryPlayback mode:AVAudioSessionModeDefault
                      options:0 error:nil] || ![session setActive:YES error:nil])
        return NO;
    _previewID = m[@"id"];
    auto state = std::make_shared<kro::Preview>(data.bytes, data.length / sizeof(float), rate,
                                               [m[@"dry"] boolValue], [m[@"loop"] boolValue]);
    state->sound.set(_patch);
    _preview = state;
    _player = [AVAudioEngine new];
    AVAudioFormat *format = [[AVAudioFormat alloc] initStandardFormatWithSampleRate:rate channels:1];
    AVAudioSourceNode *source = [[AVAudioSourceNode alloc] initWithFormat:format renderBlock:
        ^OSStatus(BOOL *silent, const AudioTimeStamp *time, AVAudioFrameCount frames, AudioBufferList *output) {
            state->render(static_cast<float *>(output->mBuffers[0].mData), (int)frames);
            *silent = NO;
            return 0;
        }];
    [_player attachNode:source];
    [_player connect:source to:_player.mainMixerNode format:format];
    if (![_player startAndReturnError:nil]) {
        [self stopPreview];
        return NO;
    }
    __weak Console *weak = self;
    _previewTimer = [NSTimer scheduledTimerWithTimeInterval:.08 repeats:YES block:^(NSTimer *timer) {
        Console *owner = weak;
        if (!owner || timer != owner->_previewTimer) {
            [timer invalidate];
            return;
        }
        if (state->done || !owner->_player.isRunning) {
            [owner stopPreview];
            return;
        }
        [owner display:@{@"event": @"previewLevel", @"id": owner->_previewID,
                         @"peak": @(state->sound.peak.exchange(0))}];
    }];
    return YES;
}
- (void)beginSample {
    if (![self activate:YES]) {
        [self note:@"تعذّر فتح المايك."];
        return;
    }
    _capture = [AVAudioEngine new];
    AVAudioInputNode *input = _capture.inputNode;
    _voiceProcessing = [input setVoiceProcessingEnabled:YES error:nil];
    AVAudioFormat *fmt = [input outputFormatForBus:0];
    _rate = fmt.sampleRate;
    if (_rate < 8000 || _rate > 96000 || fmt.channelCount == 0 ||
        fmt.commonFormat != AVAudioPCMFormatFloat32) {
        _capture = nil;
        [AVAudioSession.sharedInstance setActive:NO error:nil];
        [self note:@"مسار الصوت الحالي غير متاح. جرّب مايك الآيفون."];
        return;
    }
    _checking = YES;
    NSMutableData *clip = [NSMutableData dataWithCapacity:(NSUInteger)(_rate * 5 * sizeof(float))];
    _sample = clip;
    NSUInteger cap = (NSUInteger)(_rate * 5 * sizeof(float));
    [input installTapOnBus:0
                bufferSize:1024
                    format:fmt
                     block:^(AVAudioPCMBuffer *b, AVAudioTime *t) {
                         if (!b.floatChannelData)
                             return;
                         @synchronized(clip) {
                             NSUInteger n = MIN(cap - clip.length, b.frameLength * sizeof(float));
                             if (n)
                                 [clip appendBytes:b.floatChannelData[0] length:n];
                         }
                     }];
    NSError *err = nil;
    if (![_capture startAndReturnError:&err]) {
        [self finishSample:NO];
        [self note:@"تعذّر تسجيل العيّنة."];
        return;
    }
    [self display:@{@"event" : @"recording"}];
    [self reportMode];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 5 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        if (self->_sample == clip)
            [self finishSample:YES];
    });
}
- (void)finishSample:(BOOL)keep {
    if (!_checking)
        return;
    _checking = NO;
    [self reportMode];
    [_capture stop];
    [_capture.inputNode removeTapOnBus:0];
    _capture = nil;
    NSMutableData *data = _sample;
    _sample = nil;
    [AVAudioSession.sharedInstance setActive:NO
                                 withOptions:AVAudioSessionSetActiveOptionNotifyOthersOnDeactivation
                                       error:nil];
    @synchronized(data) {
        if (keep && data.length > 512) {
            [self display:@{
                @"event" : @"sample",
                @"audio" : [data base64EncodedStringWithOptions:0],
                @"rate" : @(_rate)
            }];
        } else
            [self display:@{@"event" : @"cancelled"}];
        [data setLength:0];
    }
}
- (void)startTelegram {
    NSDictionary *pair = [TeleHost credentials];
    if (pair) {
        __weak Console *weak = self;
        [TeleHost launch:^(NSDictionary *data) {
            [weak event:data];
        }];
        [TeleHost
            send:@{@"action" : @"start", @"apiID" : pair[@"apiID"], @"apiHash" : pair[@"apiHash"]}];
        return;
    }
    UIAlertController *a =
        [UIAlertController alertControllerWithTitle:@"إعداد تيليجرام"
                                            message:@"أدخل بيانات تطبيقك من my.telegram.org/apps. تُحفظ "
                                                    @"على الآيفون في Keychain. لا تضع رمز الدخول هنا."
                                     preferredStyle:UIAlertControllerStyleAlert];
    [a addTextFieldWithConfigurationHandler:^(UITextField *f) {
        f.placeholder = @"API ID";
        f.keyboardType = UIKeyboardTypeNumberPad;
    }];
    [a addTextFieldWithConfigurationHandler:^(UITextField *f) {
        f.placeholder = @"API Hash";
        f.secureTextEntry = YES;
        f.autocorrectionType = UITextAutocorrectionTypeNo;
        f.autocapitalizationType = UITextAutocapitalizationTypeNone;
    }];
    __weak UIAlertController *weak = a;
    [a addAction:[UIAlertAction actionWithTitle:@"إلغاء"
                                          style:UIAlertActionStyleCancel
                                        handler:^(UIAlertAction *x) {
                                            [self display:@{
                                                @"event" : @"auth",
                                                @"service" : @"tg",
                                                @"step" : @"off"
                                            }];
                                        }]];
    [a addAction:[UIAlertAction
                     actionWithTitle:@"حفظ ومتابعة"
                               style:UIAlertActionStyleDefault
                             handler:^(UIAlertAction *x) {
                                 NSString *number = weak.textFields[0].text;
                                 NSString *hash = weak.textFields[1].text;
                                 const char *raw = hash.UTF8String;
                                 const char *digits = number.UTF8String;
                                 if (!raw || !digits || number.integerValue < 1 ||
                                     number.integerValue > 2147483647 ||
                                     strspn(digits, "0123456789") != number.length ||
                                     hash.length != 32 || strspn(raw, "0123456789abcdefABCDEF") != 32) {
                                     [self note:@"راجع API ID وAPI Hash من صفحة تطبيق تيليجرام."];
                                     return;
                                 }
                                 if (![TeleHost configure:@{@"apiID" : number, @"apiHash" : hash}]) {
                                     [self note:@"تعذّر الحفظ في Keychain."];
                                     return;
                                 }
                                 [self startTelegram];
                             }]];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)prompt:(NSString *)step note:(NSString *)note {
    BOOL lobby = [step isEqual:@"lobby"];
    NSString *title = (@{
        @"phone" : @"رقم تيليجرام",
        @"code" : @"رمز تيليجرام",
        @"password" : @"التحقق بخطوتين",
        @"lobby" : @"رمز روم التطبيق"
    })[step];
    UIAlertController *a = [UIAlertController
        alertControllerWithTitle:title
                         message:note
                                     ?: (lobby
                                             ? @"استعمل رمزًا مشتركًا من 8 أحرف أو أكثر. هذا الروم داخل "
                                               @"KroSecret."
                                             : @"تُرسل البيانات إلى تيليجرام عبر جلسة محلية على جهازك.")
                                     preferredStyle:UIAlertControllerStyleAlert];
    [a addTextFieldWithConfigurationHandler:^(UITextField *f) {
        f.autocorrectionType = UITextAutocorrectionTypeNo;
        f.autocapitalizationType = UITextAutocapitalizationTypeNone;
        if ([step isEqual:@"phone"]) {
            f.keyboardType = UIKeyboardTypePhonePad;
            f.placeholder = @"+964";
        } else if ([step isEqual:@"code"]) {
            f.keyboardType = UIKeyboardTypeNumberPad;
            f.textContentType = UITextContentTypeOneTimeCode;
        }
        f.secureTextEntry = ![step isEqual:@"phone"];
    }];
    __weak UIAlertController *weak = a;
    [a addAction:[UIAlertAction actionWithTitle:@"إلغاء"
                                          style:UIAlertActionStyleCancel
                                        handler:^(UIAlertAction *x) {
                                            if (!lobby)
                                                [self display:@{
                                                    @"event" : @"auth",
                                                    @"service" : @"tg",
                                                    @"step" : @"off"
                                                }];
                                        }]];
    [a addAction:[UIAlertAction
                     actionWithTitle:lobby ? @"صعود" : @"متابعة"
                               style:UIAlertActionStyleDefault
                             handler:^(UIAlertAction *x) {
                                 UITextField *f = weak.textFields.firstObject;
                                 NSString *text = f.text ?: @"";
                                 f.text = @"";
                                 if (lobby) {
                                     if (text.length < 8 || text.length > 96) {
                                         [self note:@"اكتب رمزًا من 8 إلى 96 حرفًا."];
                                         return;
                                     }
                                     [self join:@"dc" key:text title:@"Discord · KroSecret"];
                                 } else
                                     [TeleHost
                                         send:@{@"action" : @"auth", @"step" : step, @"value" : text}];
                             }]];
    [self presentViewController:a animated:YES completion:nil];
}
- (void)join:(NSString *)platform key:(NSString *)key title:(NSString *)title {
    [self permission:^{
        if (![self activate:YES]) {
            [self note:@"تعذّر إعداد الصوت للمكالمة."];
            return;
        }
        NSNumber *ticket = @(++self->_counter);
        self->_ticket = ticket;
        self->_speaker = NO;
        self->_title = title;
        self->_service = platform;
        self->_invitation = [platform isEqual:@"dc"] ? [key copy] : nil;
        self->_bus = std::make_shared<kro::Sound>();
        self->_bus->set(self->_patch);
        [self display:@{@"event" : @"joining", @"name" : title, @"service" : platform}];
        __weak Console *weak = self;
        if ([platform isEqual:@"tg"]) {
            self->_room = [[Room alloc] initWithSound:self->_bus
                                                 sink:^(NSDictionary *m) {
                                                     [weak event:m];
                                                 }];
            [self->_room connect:key token:ticket];
        } else
            [self->_social enter:key sound:self->_bus token:ticket];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 36 * NSEC_PER_SEC), dispatch_get_main_queue(),
                       ^{
                           if ([ticket isEqual:self->_ticket] && !self->_online) {
                               [self leave];
                               [self note:@"انتهت مهلة الاتصال."];
                           }
                       });
    }];
}
// The call timer checks callback progress, never amplitude (silence is valid).
- (void)checkCapture {
    if (!_bus || _bus->mute.load() || !_online || _locked) {
        _stalled = 0;
        return;
    }
    unsigned tick = _bus->cycles.load();
    if (tick != _lastCycles) {
        _lastCycles = tick;
        _stalled = 0;
        return;
    }
    if (++_stalled == 25 && _room) {
        [self activate:YES];
        [_room recoverCapture];
    } else if (_stalled == 50) {
        [self note:@"لم تصل عينات المايك إلى المؤثرات. تحقّق من مدخل الصوت وأعد فتح المايك."];
    }
}
- (void)mute:(BOOL)flag {
    if (!_online)
        return;
    if (flag)
        _bus->lock();
    if (_room) {
        if (flag)
            [_room mute:YES];
        [TeleHost send:@{
            @"action" : @"mute",
            @"id" : _ticket,
            @"muted" : @(flag),
            @"request" : @(++_muteRequest)
        }];
    } else
        [_social mute:flag];
    _stalled = 0;
    [self display:@{@"event" : @"muted", @"value" : @(_bus->mute.load()), @"locked" : @(_locked)}];
}
- (void)leave {
    if (!_ticket)
        return;
    _bus->lock();
    NSNumber *token = _ticket;
    _ticket = nil;
    _online = NO;
    _locked = NO;
    _speaker = NO;
    [AVAudioSession.sharedInstance overrideOutputAudioPort:AVAudioSessionPortOverrideNone error:nil];
    [_meter invalidate];
    _meter = nil;
    if (_room) {
        [_room stop];
        _room = nil;
        [TeleHost send:@{@"action" : @"leave", @"id" : token}];
    } else
        [_social leave];
    _service = _title = nil;
    _invitation = nil;
    [self reportMode];
    _bus.reset();
    [AVAudioSession.sharedInstance setActive:NO
                                 withOptions:AVAudioSessionSetActiveOptionNotifyOthersOnDeactivation
                                       error:nil];
    [self display:@{@"event" : @"left"}];
}
- (void)event:(NSDictionary *)m {
    NSString *kind = m[@"event"];
    if (m[@"id"] && ![m[@"id"] isEqual:_ticket])
        return;
    if ([kind isEqual:@"auth"] && [@[ @"phone", @"code", @"password" ] containsObject:m[@"step"]]) {
        [self prompt:m[@"step"] note:m[@"note"]];
        return;
    }
    if ([kind isEqual:@"_answer"]) {
        _locked = [m[@"locked"] boolValue];
        _title = m[@"title"];
        [_room answer:m[@"sdp"]];
    } else if ([kind isEqual:@"_renegotiate"])
        [_room update];
    else if ([kind isEqual:@"_ended"]) {
        [self leave];
        if (m[@"text"])
            [self note:m[@"text"]];
    } else if ([kind isEqual:@"_mute"]) {
        if (m[@"request"] && [m[@"request"] unsignedIntegerValue] != _muteRequest)
            return;
        _locked = [m[@"locked"] boolValue];
        [_room mute:_locked || [m[@"muted"] boolValue]];
        _stalled = 0;
        [self display:@{@"event" : @"muted", @"value" : @(_bus->mute.load()), @"locked" : @(_locked)}];
    } else if ([kind isEqual:@"_live"]) {
        if (_online)
            return;
        _online = YES;
        [self display:@{
            @"event" : @"live",
            @"name" : _title,
            @"service" : _service,
            @"locked" : @(_locked)
        }];
        [self reportMode];
        if (_invitation)
            [_social reportParticipants];
        _meter = [NSTimer scheduledTimerWithTimeInterval:.08
                                                 repeats:YES
                                                   block:^(NSTimer *t) {
                                                       [self checkCapture];
                                                       if (++self->_meterTicks % 16 == 0)
                                                           [self reportMode];
                                                       if (self->_bus)
                                                           [self display:@{
                                                               @"event" : @"level",
                                                               @"peak" : @(self->_bus->peak.exchange(0))
                                                           }];
                                                   }];
    } else {
        if ([kind isEqual:@"participants"]) {
            self->_locked = [m[@"locked"] boolValue];
            if (_locked)
                [_room mute:YES];
        }
        [self display:m];
    }
}
- (void)userContentController:(WKUserContentController *)ctrl
      didReceiveScriptMessage:(WKScriptMessage *)msg {
    if (!msg.frameInfo.isMainFrame || ![msg.frameInfo.request.URL.path isEqual:_entry.path] ||
        ![msg.body isKindOfClass:NSDictionary.class])
        return;
    NSDictionary *m = msg.body;
    NSString *act = m[@"action"];

    BOOL tg = [m[@"service"] isEqual:@"tg"];
    NSUserDefaults *prefs = NSUserDefaults.standardUserDefaults;
    if ([act isEqual:@"ready"]) {
        [self display:@{
            @"event" : @"config",
            @"tg" : @YES,
            @"dc" : @([Social available]),
            @"storage" : [prefs stringForKey:@"rack"] ?: @""
        }];
        [self reportMode];
    } else if ([act isEqual:@"modes"]) {
        [self showModes];
    } else if ([act isEqual:@"endModes"]) {
        [self stopModeEngine];
    } else if ([act isEqual:@"createLobby"] && [Social available] && !_ticket) {
        [self join:@"dc" key:NSUUID.UUID.UUIDString title:@"Kro · Discord"];
    } else if ([act isEqual:@"shareLobby"] && _online && _invitation) {
        UIActivityViewController *share =
            [[UIActivityViewController alloc] initWithActivityItems:@[ _invitation ]
                                              applicationActivities:nil];
        [self presentViewController:share animated:YES completion:nil];
    } else if ([act isEqual:@"outputLevel"] && _online && _invitation) {
        [_social listenAt:[m[@"value"] floatValue]];
    } else if ([act isEqual:@"openDiscord"] && !_ticket) {
        long long guild = [m[@"guild"] longLongValue], channel = [m[@"channel"] longLongValue];
        if (guild <= 0 || channel <= 0)
            return;
        NSURL *url =
            [NSURL URLWithString:[NSString stringWithFormat:@"https://discord.com/channels/%lld/%lld",
                                                            guild, channel]];
        [UIApplication.sharedApplication openURL:url
                                         options:@{}
                               completionHandler:^(BOOL ok) {
                                   if (!ok)
                                       [self note:@"تعذّر فتح رابط القناة."];
                               }];
    } else if ([act isEqual:@"preview"] && [m[@"id"] isKindOfClass:NSNumber.class]) {
        if (![self startPreview:m]) {
            [self display:@{@"event": @"previewEnd", @"id": m[@"id"]}];
            [self note:@"تعذّر تشغيل المعاينة على مخرج الصوت الحالي."];
        }
    } else if ([act isEqual:@"stopPreview"] && [_previewID isEqual:m[@"id"]]) {
        [self stopPreview];
    } else if ([act isEqual:@"patch"]) {
        NSArray *v = m[@"v"];
        if (![v isKindOfClass:NSArray.class] || v.count != kro::Count)
            return;
        for (int i = 0; i < kro::Count; i++)
            _patch.v[i] = [v[i] floatValue];
        if (_bus)
            _bus->set(_patch);
        if (_preview && !_preview->dry)
            _preview->sound.set(_patch);
    } else if ([act isEqual:@"store"] && [m[@"storage"] length] < 50000)
        [prefs setObject:m[@"storage"] forKey:@"rack"];
    else if ([act isEqual:@"leave"])
        [self leave];
    else if ([act isEqual:@"mute"])
        [self mute:[m[@"value"] boolValue]];
    else if ([act isEqual:@"speaker"] && _ticket)
        [self speaker:[m[@"value"] boolValue]];
    else if ([act isEqual:@"hand"] && _room && _online)
        [TeleHost send:@{@"action" : @"hand", @"id" : _ticket}];
    else if ([act isEqual:@"record"])
        [self permission:^{
            [self beginSample];
        }];
    else if ([act isEqual:@"endRecord"])
        [self finishSample:[m[@"keep"] boolValue]];
    else if ([act isEqual:@"login"] && tg) {
        [self startTelegram];
    } else if ([act isEqual:@"resetTG"] && !_ticket) {
        if ([TeleHost configure:nil])
            [self note:@"تم مسح بيانات التطبيق المحلية."];
        else
            [self note:@"تعذّر المسح من Keychain."];
    } else if ([act isEqual:@"login"] && !tg && [Social available])
        [_social login];
    else if ([act isEqual:@"logout"]) {
        if ([_service isEqual:m[@"service"]])
            [self leave];
        if (tg)
            [TeleHost send:@{@"action" : @"logout"}];
        else
            [_social logout];
    } else if ([act isEqual:@"refresh"]) {
        if (tg)
            [TeleHost send:@{@"action" : @"refresh"}];
        else
            [_social servers];
    } else if ([act isEqual:@"channels"])
        [_social channels:m[@"guild"]];
    else if ([act isEqual:@"join"] && !_ticket) {
        if (tg && [TeleHost credentials])
            [self join:@"tg" key:m[@"id"] title:m[@"name"]];
        else if (!tg && [Social available])
            [self prompt:@"lobby" note:nil];
    }
}
@end

@interface App : UIResponder <UIApplicationDelegate>
@property(nonatomic, strong) UIWindow *window;
@end
@implementation App
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)opts {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = [Console new];
    [self.window makeKeyAndVisible];
    return YES;
}
@end
int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(App.class));
    }
}
