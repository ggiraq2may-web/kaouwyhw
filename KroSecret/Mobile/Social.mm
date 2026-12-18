// The optional Discord SDK is distributed from the developer's own portal.
#import "Room.h"
#if KRO_SOCIAL
#define DISCORDPP_IMPLEMENTATION
#include <discord_partner_sdk/discordpp.h>
using DC = discordpp::Client;
using Result = discordpp::ClientResult;
using Call = discordpp::Call;
using Text = discordpp::String;
static NSString *ns(const Text &s) { return [NSString stringWithUTF8String:s.c_str()] ?: @""; }
static uint64_t appID() { return [NSBundle.mainBundle.infoDictionary[@"DiscordID"] longLongValue]; }
@implementation Social {
    KEvent _sink;
    NSTimer *_pump;
    std::shared_ptr<DC> _client;
    std::shared_ptr<Call> _call;
    kro::Bus _audio;
    Text _token;
    uint64_t _lobby;
    NSNumber *_ticket;
    unsigned _attempt;
}
+ (BOOL)available {
    return appID() > 0;
}
- (instancetype)initWithSink:(KEvent)sink {
    if ((self = [super init]))
        _sink = [sink copy];
    return self;
}
- (void)failed {
    _sink(@{@"event" : @"auth", @"service" : @"dc", @"step" : @"off"});
    _sink(@{
        @"event" : @"notice",
        @"text" : @"تعذّر ربط ديسكورد. تحقّق من صلاحيات الاتصال وبيانات التطبيق."
    });
}
- (void)login {
    if (![Social available]) {
        [self failed];
        return;
    }
    if (!_pump)
        _pump = [NSTimer scheduledTimerWithTimeInterval:.03
                                                repeats:YES
                                                  block:^(NSTimer *t) {
                                                      discordpp::RunCallbacks();
                                                  }];
    if (_client)
        _client->Disconnect();
    auto attempt = ++_attempt;
    auto c = _client = std::make_shared<DC>();
    __weak Social *weak = self;
    c->SetStatusChangedCallback([weak, attempt](DC::Status status, DC::Error error, int32_t) {
        Social *s = weak;
        if (!s || s->_attempt != attempt)
            return;
        if (status == DC::Status::Ready) {
            auto u = s->_client->GetCurrentUser();
            s->_sink(@{
                @"event" : @"auth",
                @"service" : @"dc",
                @"step" : @"ready",
                @"name" : u ? ns(u.Username()) : @"Discord"
            });
            [s servers];
        } else if (status == DC::Status::Disconnected) {
            if (s->_ticket)
                s->_sink(@{@"event" : @"_ended", @"id" : s->_ticket});
            [s failed];
        }
    });
    auto v = c->CreateAuthorizationCodeVerifier();
    discordpp::AuthorizationArgs args{};
    args.SetClientId(appID());
    args.SetScopes(DC::GetDefaultCommunicationScopes());
    args.SetCodeChallenge(v.Challenge());
    c->Authorize(args, [weak, c, v, attempt](Result r, Text code, Text redirect) {
        Social *s = weak;
        if (!s || attempt != s->_attempt)
            return;
        if (!r.Successful()) {
            [s failed];
            return;
        }
        c->GetToken(appID(), code, v.Verifier(), redirect,
                    [weak, c, attempt](Result result, Text access, Text,
                                       discordpp::AuthorizationTokenType type, int32_t, Text) {
                        Social *s = weak;
                        if (!s || attempt != s->_attempt)
                            return;
                        if (!result.Successful()) {
                            [s failed];
                            return;
                        }
                        s->_token = access;
                        c->UpdateToken(type, access, [weak, c, attempt](Result done) {
                            Social *s = weak;
                            if (!s || attempt != s->_attempt)
                                return;
                            if (done.Successful())
                                c->Connect();
                            else
                                [s failed];
                        });
                    });
    });
}
- (void)servers {
    if (!_client)
        return;
    auto attempt = _attempt;
    _client->GetUserGuilds(
        [self, attempt](Result result, discordpp::Vector<discordpp::GuildMinimal> rows) {
            if (attempt != self->_attempt)
                return;
            NSMutableArray *data = [NSMutableArray new];
            if (result.Successful())
                for (auto &g : rows)
                    [data addObject:@{@"name" : ns(g.Name()), @"id" : @(g.Id()).stringValue}];
            self->_sink(@{@"event" : @"servers", @"items" : data, @"ok" : @(result.Successful())});
        });
}
- (void)channels:(NSString *)guild {
    if (!_client)
        return;
    auto attempt = _attempt;
    _client->GetGuildChannels(
        guild.longLongValue,
        [self, guild, attempt](Result result, discordpp::Vector<discordpp::GuildChannel> rows) {
            if (attempt != self->_attempt)
                return;
            NSMutableArray *data = [NSMutableArray new];
            if (result.Successful())
                for (auto &channel : rows) {
                    if (channel.Type() == discordpp::ChannelType::GuildVoice ||
                        channel.Type() == discordpp::ChannelType::GuildStageVoice)
                        [data addObject:@{
                            @"id" : @(channel.Id()).stringValue,
                            @"name" : ns(channel.Name())
                        }];
                }
            self->_sink(@{
                @"event" : @"channels",
                @"guild" : guild,
                @"items" : data,
                @"ok" : @(result.Successful())
            });
        });
}
- (void)enter:(NSString *)key sound:(kro::Bus)bus token:(NSNumber *)ticket {
    auto c = _client;
    if (!c || c->GetStatus() != DC::Status::Ready || key.length < 8) {
        _sink(@{@"event" : @"_ended", @"id" : ticket, @"text" : @"اربط حسابك وأدخل رمز روم التطبيق."});
        return;
    }
    _ticket = ticket;
    _audio = bus;
    c->CreateOrJoinLobby(key.UTF8String, [self, c, bus, ticket](Result r, uint64_t lobby) {
        if (![ticket isEqual:self->_ticket]) {
            if (r.Successful())
                c->LeaveLobby(lobby, [](Result) {});
            return;
        }
        if (!r.Successful()) {
            self->_sink(@{@"event" : @"_ended", @"id" : ticket, @"text" : @"تعذّر فتح روم التطبيق."});
            return;
        }
        self->_lobby = lobby;
        c->SetSelfMuteAll(true);
        c->SetOutputVolume(100.f);
        c->SetAutomaticGainControl(false);
        c->SetNoiseSuppression(false);
        c->SetEchoCancellation(true);
        auto voice = c->StartCallWithAudioCallbacks(
            lobby,
            [](uint64_t, int16_t *, uint64_t, int32_t, uint64_t, bool &silence) { silence = false; },
            [bus](int16_t *data, uint64_t frames, int32_t rate, uint64_t channels) {
                bus->interleaved(data, frames, rate, channels);
            });
        if (!voice) {
            self->_sink(@{@"event" : @"_ended", @"id" : ticket});
            return;
        }
        self->_call = std::make_shared<Call>(std::move(voice));
        __weak Social *weak = self;
        self->_call->SetParticipantChangedCallback([weak, ticket](uint64_t, bool) {
            Social *s = weak;
            if (s && [ticket isEqual:s->_ticket])
                [s reportParticipants];
        });
        self->_call->SetStatusChangedCallback(
            [weak, ticket](Call::Status status, Call::Error, int32_t) {
                Social *s = weak;
                if (!s || ![ticket isEqual:s->_ticket])
                    return;
                if (status == Call::Status::Connected)
                    s->_sink(@{@"event" : @"_live", @"id" : ticket});
                if (status == Call::Status::Disconnected)
                    s->_sink(@{@"event" : @"_ended", @"id" : ticket});
            });
        if (self->_call->GetStatus() == Call::Status::Connected)
            self->_sink(@{@"event" : @"_live", @"id" : ticket});
    });
}
- (void)listenAt:(float)level {
    if (_client && _call)
        _client->SetOutputVolume(kro::clip(level, 0, 100));
}
- (void)reportParticipants {
    if (!_call || !_ticket)
        return;
    unsigned n = 0;
    for (auto participant : _call->GetParticipants()) {
        (void)participant;
        ++n;
    }
    _sink(@{@"event" : @"members", @"id" : _ticket, @"count" : @(n)});
}
- (void)mute:(BOOL)value {
    if (!_call || !_audio)
        return;
    if (value)
        _audio->lock();
    else
        _audio->mute = false;
    _call->SetSelfMute(value);
    _client->SetSelfMuteAll(value);
}
- (void)leave {
    _ticket = nil;
    if (_audio)
        _audio->lock();
    auto c = _client;
    auto lobby = _lobby;
    if (c && lobby)
        c->EndCall(lobby, [c, lobby]() { c->LeaveLobby(lobby, [](Result) {}); });
    _lobby = 0;
    _call.reset();
    _audio.reset();
}
- (void)logout {
    [self leave];
    ++_attempt;
    if (_client) {
        if (!_token.empty())
            _client->RevokeToken(appID(), _token, [](Result) {});
        _client->Disconnect();
    }
    [_pump invalidate];
    _pump = nil;
    _token.clear();
    _client.reset();
    _sink(@{@"event" : @"auth", @"service" : @"dc", @"step" : @"off"});
}
@end
#else
@implementation Social
+ (BOOL)available {
    return NO;
}
- (instancetype)initWithSink:(KEvent)sink {
    return [super init];
}
- (void)login {
}
- (void)logout {
}
- (void)servers {
}
- (void)channels:(NSString *)guild {
}
- (void)enter:(NSString *)key sound:(kro::Bus)bus token:(NSNumber *)token {
}
- (void)leave {
}
- (void)listenAt:(float)level {
}
- (void)reportParticipants {
}
- (void)mute:(BOOL)flag {
}
@end
#endif
