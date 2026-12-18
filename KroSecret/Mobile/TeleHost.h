#import <Foundation/Foundation.h>
typedef void (^KEvent)(NSDictionary *);
@interface TeleHost : NSObject
+ (NSDictionary *)credentials;
+ (BOOL)configure:(NSDictionary *)pair;
+ (void)launch:(KEvent)sink;
+ (void)send:(NSDictionary *)command;
@end
