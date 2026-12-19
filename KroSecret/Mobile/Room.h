#import "TeleHost.h"
#include "Sound.hpp"
@interface Room : NSObject
- (instancetype)initWithSound:(kro::Bus)bus sink:(KEvent)sink;
- (void)connect:(NSString *)room token:(NSNumber *)token;
- (void)answer:(NSString *)sdp;
- (void)update;
- (void)mute:(BOOL)flag;
- (void)recoverCapture;
- (void)stop;
@end
@interface Social : NSObject
+ (BOOL)available;
- (instancetype)initWithSink:(KEvent)sink;
- (void)login;
- (void)servers;
- (void)channels:(NSString *)guild;
- (void)logout;
- (void)listenAt:(float)level;
- (void)reportParticipants;
- (void)enter:(NSString *)key sound:(kro::Bus)bus token:(NSNumber *)token;
- (void)leave;
- (void)mute:(BOOL)value;
@end
