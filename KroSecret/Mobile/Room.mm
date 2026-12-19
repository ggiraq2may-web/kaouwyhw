#import <LiveKitWebRTC/RTCAudioProcessingConfig.h>
#import "Room.h"
#import <LiveKitWebRTC/LiveKitWebRTC.h>
#import <LiveKitWebRTC/RTCSSLAdapter.h>
#import <AVFAudio/AVFAudio.h>

@interface Room () <LKRTCPeerConnectionDelegate, LKRTCAudioCustomProcessingDelegate>
@end
@implementation Room {
    kro::Bus _bus;
    KEvent _sink;
    LKRTCDefaultAudioProcessingModule *_apm;
    LKRTCPeerConnectionFactory *_factory;
    LKRTCPeerConnection *_pc;
    LKRTCAudioTrack *_track;
    LKRTCMediaConstraints *_constraints;
    NSNumber *_token;
    NSString *_room;
    int _hz;
    BOOL _pending, _redo, _accepted, _online;
}
- (instancetype)initWithSound:(kro::Bus)bus sink:(KEvent)sink {
    if ((self = [super init])) {
        _bus = bus;
        _sink = [sink copy];
        _hz = 48000;
    }
    return self;
}
- (void)fail {
    if (_pc)
        _sink(@{@"event" : @"_ended", @"id" : _token, @"text" : @"تعذّر ربط الصوت بالروم."});
}
- (void)connect:(NSString *)room token:(NSNumber *)token {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        LKRTCInitializeSSL();
    });
    _token = token;
    _room = room;
    // Leave noise suppression to iOS microphone modes. A second automatic gain
    // stage would otherwise undo intentional gain changes made by the user.
    LKRTCAudioProcessingConfig *apmConfig = [LKRTCAudioProcessingConfig new];
    apmConfig.isEchoCancellationEnabled = YES;
    apmConfig.isNoiseSuppressionEnabled = NO;
    apmConfig.isAutoGainControl1Enabled = NO;
    apmConfig.isAutoGainControl2Enabled = NO;
    _apm = [[LKRTCDefaultAudioProcessingModule alloc] initWithConfig:apmConfig
                                       capturePostProcessingDelegate:self
                                         renderPreProcessingDelegate:nil];
    _factory = [[LKRTCPeerConnectionFactory alloc]
        initWithAudioDeviceModuleType:LKRTCAudioDeviceModuleTypeAudioEngine
                bypassVoiceProcessing:NO
                       encoderFactory:nil
                       decoderFactory:nil
                audioProcessingModule:_apm];
    _factory.audioDeviceModule.voiceProcessingAGCEnabled = NO;
    LKRTCConfiguration *config = [LKRTCConfiguration new];
    config.sdpSemantics = LKRTCSdpSemanticsUnifiedPlan;
    config.bundlePolicy = LKRTCBundlePolicyMaxBundle;
    config.iceServers = @[];
    _constraints = [[LKRTCMediaConstraints alloc] initWithMandatoryConstraints:nil
                                                           optionalConstraints:nil];
    _pc = [_factory peerConnectionWithConfiguration:config constraints:_constraints delegate:self];
    _track = [_factory audioTrackWithTrackId:@"kro-out"];
    _track.isEnabled = NO;
    LKRTCRtpTransceiverInit *tx = [LKRTCRtpTransceiverInit new];
    tx.direction = LKRTCRtpTransceiverDirectionSendOnly;
    tx.streamIds = @[ @"kro" ];
    if (![_pc addTransceiverWithTrack:_track init:tx]) {
        _sink(@{@"event" : @"_ended", @"id" : token, @"text" : @"تعذّر تجهيز المايك."});
        return;
    }
    for (int i = 0; i < 24; i++) {
        LKRTCRtpTransceiverInit *rx = [LKRTCRtpTransceiverInit new];
        rx.direction = LKRTCRtpTransceiverDirectionRecvOnly;
        if (![_pc addTransceiverOfType:LKRTCRtpMediaTypeAudio init:rx]) {
            [self fail];
            return;
        }
    }
    [self update];
}
- (void)update {
    if (!_pc)
        return;
    if (_pending) {
        _redo = YES;
        return;
    }
    _pending = YES;
    LKRTCPeerConnection *pc = _pc;
    [pc offerForConstraints:_constraints
          completionHandler:^(LKRTCSessionDescription *s, NSError *err) {
              dispatch_async(dispatch_get_main_queue(), ^{
                  if (pc != self->_pc)
                      return;
                  if (!s || err) {
                      [self fail];
                      return;
                  }
                  [pc setLocalDescription:s
                        completionHandler:^(NSError *e) {
                            dispatch_async(dispatch_get_main_queue(), ^{
                                if (pc != self->_pc)
                                    return;
                                if (e) {
                                    [self fail];
                                    return;
                                }
                                [TeleHost send:@{
                                    @"action" : self->_accepted ? @"reoffer" : @"offer",
                                    @"id" : self->_token,
                                    @"room" : self->_room,
                                    @"sdp" : s.sdp
                                }];
                            });
                        }];
              });
          }];
}
- (void)answer:(NSString *)sdp {
    LKRTCPeerConnection *pc = _pc;
    if (!pc || !_pending)
        return;
    LKRTCSessionDescription *s = [[LKRTCSessionDescription alloc] initWithType:LKRTCSdpTypeAnswer
                                                                           sdp:sdp];
    [pc setRemoteDescription:s
           completionHandler:^(NSError *err) {
               dispatch_async(dispatch_get_main_queue(), ^{
                   if (self->_pc != pc)
                       return;
                   if (err) {
                       [self fail];
                       return;
                   }
                   self->_accepted = YES;
                   self->_pending = NO;
                   if (self->_redo) {
                       self->_redo = NO;
                       [self update];
                   }
               });
           }];
}
- (void)mute:(BOOL)flag {
    if (flag) {
        _bus->lock();
        _track.isEnabled = NO;
        _apm.muted = YES;
    } else if (_online && _bus->mute.load()) {
        _apm.muted = NO;
        _bus->discard = true;
        _bus->mute = false;
        _track.isEnabled = YES;
    }
}
- (void)recoverCapture {
    if (!_online || !_pc || _bus->mute.load() || !_track.isEnabled)
        return;
    // Keep the original sender and SSRC. Never start a second mic or send raw audio.
    _track.isEnabled = NO;
    LKRTCAudioDeviceModule *device = _factory.audioDeviceModule;
    if (device.isRecording)
        [device stopRecording];
    _apm.capturePostProcessingDelegate = self;
    _apm.muted = NO;
    [device initAndStartRecording];
    _track.isEnabled = YES;
}
- (void)stop {
    _online = NO;
    _bus->lock();
    _track.isEnabled = NO;
    _pc.delegate = nil;
    [_pc close];
    _pc = nil;
    _track = nil;
    _factory = nil;
    _apm = nil;
}
- (void)audioProcessingInitializeWithSampleRate:(size_t)hz channels:(size_t)ch {
    _hz = (int)hz;
}
- (void)audioProcessingProcess:(LKRTCAudioBuffer *)b {
    if (!b.channels || !b.frames)
        return;
    // WebRTC AudioBuffer::channels uses float samples in signed 16-bit units.
    float *mic = [b rawBufferForChannel:0];
    int n = (int)b.frames;
    if (!mic)
        return;
    _bus->capture(mic, n, _hz);
    for (size_t c = 1; c < b.channels; c++)
        memcpy([b rawBufferForChannel:c], mic, n * sizeof(float));
}
- (void)audioProcessingRelease {
}
- (void)peerConnection:(LKRTCPeerConnection *)pc
    didChangeConnectionState:(LKRTCPeerConnectionState)state {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (self->_pc != pc)
            return;
        if (state == LKRTCPeerConnectionStateConnected && !self->_online) {
            self->_online = YES;
            self->_sink(@{@"event" : @"_live", @"id" : self->_token});
        } else if (state == LKRTCPeerConnectionStateFailed || state == LKRTCPeerConnectionStateClosed)
            [self fail];
    });
}
- (void)peerConnection:(LKRTCPeerConnection *)pc didChangeSignalingState:(LKRTCSignalingState)s {
}
- (void)peerConnection:(LKRTCPeerConnection *)pc didAddStream:(LKRTCMediaStream *)s {
}
- (void)peerConnection:(LKRTCPeerConnection *)pc didRemoveStream:(LKRTCMediaStream *)s {
}
- (void)peerConnectionShouldNegotiate:(LKRTCPeerConnection *)pc {
}
- (void)peerConnection:(LKRTCPeerConnection *)pc
    didChangeIceConnectionState:(LKRTCIceConnectionState)s {
}
- (void)peerConnection:(LKRTCPeerConnection *)pc didChangeIceGatheringState:(LKRTCIceGatheringState)s {
}
- (void)peerConnection:(LKRTCPeerConnection *)pc didGenerateIceCandidate:(LKRTCIceCandidate *)c {
}
- (void)peerConnection:(LKRTCPeerConnection *)pc
    didRemoveIceCandidates:(NSArray<LKRTCIceCandidate *> *)c {
}
- (void)peerConnection:(LKRTCPeerConnection *)pc didOpenDataChannel:(LKRTCDataChannel *)c {
}
@end
