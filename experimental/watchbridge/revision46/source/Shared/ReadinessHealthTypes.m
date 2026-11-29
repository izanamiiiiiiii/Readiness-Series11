#import "ReadinessHealthTypes.h"
NSSet<HKObjectType *> *ReadinessReadTypes(void) {
 NSMutableSet<HKObjectType *> *types=[NSMutableSet setWithObjects:
  [HKObjectType characteristicTypeForIdentifier:HKCharacteristicTypeIdentifierDateOfBirth],
  [HKObjectType quantityTypeForIdentifier:HKQuantityTypeIdentifierHeight],
  [HKObjectType quantityTypeForIdentifier:HKQuantityTypeIdentifierBodyMass],
  [HKObjectType categoryTypeForIdentifier:HKCategoryTypeIdentifierSleepAnalysis],
  [HKSeriesType heartbeatSeriesType],
  [HKObjectType activitySummaryType], [HKObjectType workoutType], nil];
 for (HKQuantityTypeIdentifier identifier in @[HKQuantityTypeIdentifierHeartRate,
    HKQuantityTypeIdentifierRestingHeartRate, HKQuantityTypeIdentifierHeartRateVariabilitySDNN,
    HKQuantityTypeIdentifierRespiratoryRate, HKQuantityTypeIdentifierOxygenSaturation,
    HKQuantityTypeIdentifierAppleSleepingWristTemperature, HKQuantityTypeIdentifierActiveEnergyBurned]) {
  HKQuantityType *type=[HKObjectType quantityTypeForIdentifier:identifier]; if(type) [types addObject:type];
 }
 if (@available(iOS 18.0, watchOS 11.0, *)) {
  for (HKQuantityTypeIdentifier identifier in @[HKQuantityTypeIdentifierWorkoutEffortScore,HKQuantityTypeIdentifierEstimatedWorkoutEffortScore]) {
   HKQuantityType *type=[HKObjectType quantityTypeForIdentifier:identifier]; if(type) [types addObject:type];
  }
 }
 return types.copy;
}
