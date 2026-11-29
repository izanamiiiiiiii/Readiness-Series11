#import <Foundation/Foundation.h>
#import "../Shared/ReadinessHealthTypes.h"
int main(void) { @autoreleasepool {
 NSSet *expected=[NSSet setWithArray:@[@"HKCharacteristicTypeIdentifierDateOfBirth",@"HKQuantityTypeIdentifierHeight",@"HKQuantityTypeIdentifierBodyMass",@"HKCategoryTypeIdentifierSleepAnalysis",@"HKDataTypeIdentifierHeartbeatSeries",@"HKActivitySummaryTypeIdentifier",@"HKWorkoutTypeIdentifier",@"HKQuantityTypeIdentifierHeartRate",@"HKQuantityTypeIdentifierRestingHeartRate",@"HKQuantityTypeIdentifierHeartRateVariabilitySDNN",@"HKQuantityTypeIdentifierRespiratoryRate",@"HKQuantityTypeIdentifierOxygenSaturation",@"HKQuantityTypeIdentifierAppleSleepingWristTemperature",@"HKQuantityTypeIdentifierActiveEnergyBurned",@"HKQuantityTypeIdentifierWorkoutEffortScore",@"HKQuantityTypeIdentifierEstimatedWorkoutEffortScore"]];
 NSMutableSet *actual=[NSMutableSet new];for(HKObjectType *type in ReadinessReadTypes()) [actual addObject:type.identifier];
 if(![actual isEqualToSet:expected]) { NSLog(@"FAIL: read type contract expected=%@ actual=%@",expected,actual);return 1; }
 printf("PASS: SDK resolved all 16 engine/profile/fitness read types; heartbeat series and sleep included.\n");return 0;
} }
