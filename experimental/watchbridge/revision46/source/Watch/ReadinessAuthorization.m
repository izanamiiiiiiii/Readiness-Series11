#import <Foundation/Foundation.h>
#import <HealthKit/HealthKit.h>
#import <WatchKit/WatchKit.h>
#import "../Shared/ReadinessHealthTypes.h"

// Request before the native sleep gate; no native gate or Health data is changed.
@interface ReadinessAuthorization : NSObject
@property(nonatomic,strong) HKHealthStore *health;
@property(nonatomic,strong) NSTimer *timer;
@property(nonatomic) BOOL inflight;
@property(nonatomic) BOOL completed;
@property(nonatomic) NSUInteger ticks;
@property(nonatomic) NSUInteger attempts;
@property(nonatomic,strong) NSDate *lastAttempt;
@end
@implementation ReadinessAuthorization
- (void)report:(NSString *)phase completed:(BOOL)completed error:(NSError *)error {
 NSMutableArray *ids=[NSMutableArray new]; for(HKObjectType *type in ReadinessReadTypes()) [ids addObject:type.identifier];
 NSDictionary *report=@{@"phase":phase,@"requestCompleted":@(completed),@"errorDomain":error.domain?:@"",@"errorCode":@(error.code),@"readTypes":[ids sortedArrayUsingSelector:@selector(compare:)],@"writeTypesRequested":@0,@"timestamp":@([NSDate date].timeIntervalSince1970)};
 NSURL *folder=[[NSFileManager defaultManager] URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject;
 NSData *data=[NSJSONSerialization dataWithJSONObject:report options:NSJSONWritingSortedKeys error:nil];
 [data writeToURL:[folder URLByAppendingPathComponent:@"readiness-authorization46.json"] options:NSDataWritingAtomic error:nil];
}
- (void)tick {
 if(self.completed || self.ticks>60 || self.attempts>=3) { [self.timer invalidate]; self.timer=nil; return; }
 if(self.inflight || [WKApplication sharedApplication].applicationState!=WKApplicationStateActive) return;
 self.ticks++;
 if(self.lastAttempt && -self.lastAttempt.timeIntervalSinceNow<5) return;
 self.attempts++; self.lastAttempt=[NSDate date]; self.inflight=YES;
 if(![HKHealthStore isHealthDataAvailable]) { [self report:@"healthUnavailable" completed:NO error:nil]; self.completed=YES; return; }
 [self report:@"requesting" completed:NO error:nil];
 [self.health requestAuthorizationToShareTypes:[NSSet set] readTypes:ReadinessReadTypes() completion:^(BOOL completed,NSError *error) {
  dispatch_async(dispatch_get_main_queue(), ^{
   self.inflight=NO; self.completed=completed && !error;
   // Completion records the person's decision, not proof of granted read access.
   [self report:self.completed?@"requestCompleted":@"requestFailed" completed:completed error:error];
   if(self.completed) { [self.timer invalidate]; self.timer=nil; }
  });
 }];
}
- (void)start {
 self.health=[HKHealthStore new]; [self report:@"waitingForForeground" completed:NO error:nil];
 self.timer=[NSTimer scheduledTimerWithTimeInterval:1 target:self selector:@selector(tick) userInfo:nil repeats:YES]; [self tick];
}
@end
static ReadinessAuthorization *authorization;
__attribute__((constructor)) static void StartReadinessAuthorization(void) {
 dispatch_after(dispatch_time(DISPATCH_TIME_NOW,4*NSEC_PER_SEC),dispatch_get_main_queue(),^{ authorization=[ReadinessAuthorization new]; [authorization start]; });
}
