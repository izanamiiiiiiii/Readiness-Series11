#import <UIKit/UIKit.h>
#import <HealthKit/HealthKit.h>
#import "../Shared/ReadinessHealthTypes.h"

@interface ReadinessProfileController : UIViewController
@property(nonatomic,strong) HKHealthStore *health;
@property(nonatomic,strong) UILabel *status;
@property(nonatomic,strong) UIButton *authorize;
@property(nonatomic,strong) UIButton *refresh;
@end
@implementation ReadinessProfileController
- (void)viewDidLoad {
 [super viewDidLoad];
 self.view.backgroundColor = UIColor.systemBackgroundColor;
 self.health = [HKHealthStore new];
 UILabel *title = [UILabel new]; title.text = @"Readiness"; title.font = [UIFont preferredFontForTextStyle:UIFontTextStyleLargeTitle];
 self.status = [UILabel new]; self.status.numberOfLines = 0;
 self.status.text = @"Allow Readiness to read your profile, sleep, heart measurements, vital signs, activity and workouts in one Health request. Then open Readiness on your Watch; it also requests these types before checking sleep setup.";
 self.authorize = [UIButton buttonWithType:UIButtonTypeSystem];
 [self.authorize setTitle:@"Allow access to Health" forState:UIControlStateNormal];
 [self.authorize addTarget:self action:@selector(authorizeHealth) forControlEvents:UIControlEventTouchUpInside];
 self.refresh = [UIButton buttonWithType:UIButtonTypeSystem];
 [self.refresh setTitle:@"Check profile again" forState:UIControlStateNormal];
 [self.refresh addTarget:self action:@selector(readProfile) forControlEvents:UIControlEventTouchUpInside];
 UILabel *note = [UILabel new]; note.numberOfLines = 0;
 note.text = @"This request is read-only. The Watch reads its own authorized data. A sleep score in Health does not by itself authorize Readiness to read sleep samples. Some measurements may be unavailable on your device; they are not fabricated.";
 note.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote]; note.textColor = UIColor.secondaryLabelColor;
 UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[title,self.status,self.authorize,self.refresh,note]];
 stack.axis=UILayoutConstraintAxisVertical; stack.spacing=20; stack.translatesAutoresizingMaskIntoConstraints=NO;
 UIScrollView *scroll=[UIScrollView new]; scroll.translatesAutoresizingMaskIntoConstraints=NO; [self.view addSubview:scroll]; [scroll addSubview:stack];
 [NSLayoutConstraint activateConstraints:@[[scroll.leadingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.leadingAnchor],[scroll.trailingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.trailingAnchor],[scroll.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],[scroll.bottomAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor],[stack.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:24],[stack.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-24],[stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:24],[stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-24],[stack.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-48]]];
 [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(readProfile) name:UIApplicationDidBecomeActiveNotification object:nil];
}
- (void)dealloc { [[NSNotificationCenter defaultCenter] removeObserver:self]; }
- (NSSet<HKObjectType *> *)readTypes { return ReadinessReadTypes(); }
- (void)authorizeHealth {
 if (![HKHealthStore isHealthDataAvailable]) { self.status.text=@"Health data is not available on this device."; return; }
 self.authorize.enabled=NO; self.status.text=@"Waiting for the Health permission sheet…";
 __weak typeof(self) weakSelf=self;
 [self.health requestAuthorizationToShareTypes:[NSSet set] readTypes:self.readTypes completion:^(BOOL completed,NSError *error) {
  dispatch_async(dispatch_get_main_queue(), ^{
   typeof(self) self=weakSelf; if (!self) return;
   self.authorize.enabled=YES;
   if (error || !completed) {
    self.status.text=[NSString stringWithFormat:@"Health access could not be requested (%@ %ld). The signed app needs the HealthKit capability. Use the corrected installer and regenerate both app profiles, then reinstall.",error.domain ?: @"HealthKit",(long)error.code];
   } else { [self readProfile]; }
  });
 }];
}
- (void)readProfile {
 if (![HKHealthStore isHealthDataAvailable]) { self.status.text=@"Health data is not available on this device."; return; }
 self.refresh.enabled=NO;
 NSError *birthError=nil; NSDateComponents *birth=[self.health dateOfBirthComponentsWithError:&birthError];
 BOOL birthAvailable=birth.year>0 && birth.month>0 && birth.day>0;
 NSMutableDictionary<NSString *,NSNumber *> *found=[NSMutableDictionary dictionaryWithObject:@(birthAvailable) forKey:@"Age"];
 NSDictionary<NSString *,HKSampleType *> *probes=@{
  @"Height":[HKObjectType quantityTypeForIdentifier:HKQuantityTypeIdentifierHeight],
  @"Weight":[HKObjectType quantityTypeForIdentifier:HKQuantityTypeIdentifierBodyMass],
  @"Sleep samples":[HKObjectType categoryTypeForIdentifier:HKCategoryTypeIdentifierSleepAnalysis],
  @"Heartbeat series (RMSSD input)":[HKSeriesType heartbeatSeriesType],
  @"HRV (SDNN)":[HKObjectType quantityTypeForIdentifier:HKQuantityTypeIdentifierHeartRateVariabilitySDNN],
  @"Heart rate":[HKObjectType quantityTypeForIdentifier:HKQuantityTypeIdentifierHeartRate],
  @"Resting heart rate":[HKObjectType quantityTypeForIdentifier:HKQuantityTypeIdentifierRestingHeartRate],
  @"Respiratory rate":[HKObjectType quantityTypeForIdentifier:HKQuantityTypeIdentifierRespiratoryRate],
  @"Wrist temperature":[HKObjectType quantityTypeForIdentifier:HKQuantityTypeIdentifierAppleSleepingWristTemperature],
  @"Blood oxygen":[HKObjectType quantityTypeForIdentifier:HKQuantityTypeIdentifierOxygenSaturation],
  @"Active energy":[HKObjectType quantityTypeForIdentifier:HKQuantityTypeIdentifierActiveEnergyBurned],
  @"Workouts":[HKObjectType workoutType]};
 NSArray<NSString *> *order=@[@"Age",@"Height",@"Weight",@"Sleep samples",@"Heartbeat series (RMSSD input)",@"HRV (SDNN)",@"Heart rate",@"Resting heart rate",@"Respiratory rate",@"Wrist temperature",@"Blood oxygen",@"Active energy",@"Workouts"];
 dispatch_group_t group=dispatch_group_create();
 for (NSString *key in probes) {
  dispatch_group_enter(group);
  HKSampleType *type=probes[key]; NSPredicate *predicate=nil;
  if([key isEqualToString:@"Sleep samples"]) {
   NSMutableArray *asleep=[NSMutableArray new];
   for(NSNumber *v in @[@1,@3,@4,@5]) [asleep addObject:[HKQuery predicateForCategorySamplesWithOperatorType:NSEqualToPredicateOperatorType value:v.integerValue]];
   predicate=[NSCompoundPredicate orPredicateWithSubpredicates:asleep];
  }
  HKSampleQuery *query=[[HKSampleQuery alloc] initWithSampleType:type predicate:predicate limit:1 sortDescriptors:@[[NSSortDescriptor sortDescriptorWithKey:HKSampleSortIdentifierEndDate ascending:NO]] resultsHandler:^(HKSampleQuery *query,NSArray<HKSample *> *samples,NSError *error) {
   @synchronized(found) { found[key]=@(!error && samples.count>0); }
   dispatch_group_leave(group);
  }];
  [self.health executeQuery:query];
 }
 __weak typeof(self) weakSelf=self;
 dispatch_group_notify(group,dispatch_get_main_queue(), ^{
  typeof(self) self=weakSelf; if (!self) return;
  self.refresh.enabled=YES; NSMutableArray *lines=[NSMutableArray arrayWithObject:@"Visible on iPhone:"];
  for (NSString *key in order) [lines addObject:[NSString stringWithFormat:@"%@: %@",key,found[key].boolValue?@"available":@"not available to Readiness"]];
  self.status.text=[[lines componentsJoinedByString:@"\n"] stringByAppendingString:@"\n\nAn unavailable measurement may be absent, restricted, or unsupported on your device. It does not prove you denied access. Include older history if needed. These checks do not prove that the Watch has synchronized data. Open Readiness on the Watch, allow its combined request, then reopen it to refresh the sleep check. Unavailable optional sensors do not mean sleep setup is incomplete."];
 });
}
@end

@interface ReadinessSceneDelegate : UIResponder <UIWindowSceneDelegate>
@property(nonatomic,strong) UIWindow *window;
@end
@implementation ReadinessSceneDelegate
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
 if (![scene isKindOfClass:UIWindowScene.class]) return;
 self.window=[[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
 self.window.rootViewController=[ReadinessProfileController new]; [self.window makeKeyAndVisible];
}
@end
@interface ReadinessHostDelegate : UIResponder <UIApplicationDelegate>
@end
@implementation ReadinessHostDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options { return YES; }
- (UISceneConfiguration *)application:(UIApplication *)application configurationForConnectingSceneSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
 UISceneConfiguration *config=[[UISceneConfiguration alloc] initWithName:@"Readiness" sessionRole:session.role]; config.delegateClass=ReadinessSceneDelegate.class; return config;
}
@end
int main(int argc,char **argv) { @autoreleasepool { return UIApplicationMain(argc,argv,nil,NSStringFromClass(ReadinessHostDelegate.class)); } }
