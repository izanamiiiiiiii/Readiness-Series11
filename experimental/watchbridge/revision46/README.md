# Revision 46 — complete Health read request before sleep setup

This experimental candidate follows the Series9 tester's report that revision45 installs and its iPhone host opens, but the Watch remains at “Set Up Sleep” and only age/height/weight appear in Health permissions.

## Downloads

- `Readiness-Host46-FullHealth-EXPERIMENTAL-unsigned.ipa`: updated host and Watch authorization helper. Sign with your own account.
- Use the **same corrected HealthKit Windows installer from revision45**: https://github.com/izanamiiiiiiii/Readiness-Series11/releases/download/readiness-host45-healthkit-experimental/Readiness-WatchBridge-HealthKit-Windows.zip . No installer rebuild or new App IDs are needed for this app update.
- `Readiness-Host46-source.zip`: complete source supplement, deterministic-input builder, type-contract and package checks. The recovered Watch baseline is still required; this is not a full Cobalt source rebuild.

## Fix

Revision45's host requested only three profile fields. Revision46 uses one shared public HealthKit read policy in both host and Watch: date of birth, height, body mass, sleep analysis, heartbeat series, heart rate, resting heart rate, SDNN HRV, respiratory rate, blood oxygen, sleeping wrist temperature, active energy, activity summaries, workouts, workout effort and estimated workout effort. The effort types are availability-guarded on iOS18/watchOS11 or newer. Modern OS builds resolve 16 SDK types; the system may group these under fewer permission labels.

The host's **Allow access to Health** button makes one combined read-only request, then checks representative samples and shows availability without measurement values. Missing optional measurements do not indicate a failed sleep setup. A completed authorization request is not proof of read grants; HealthKit deliberately does not reveal denied read access separately from absent data.

The Watch helper also requests the full set after foreground startup, independently of the native sleep setup gate or scoring engine. It waits for an active app and retries transient request failures up to three times. Background/inactive time does not consume its foreground attempts. It records only request state, type identifiers and error metadata in `Documents/readiness-authorization46.json`, not health measurements. It never forces the sleep gate true, writes Health records or supplies fabricated samples.

The existing Fitness adapter is preserved as `FitnessCore.framework`; `Fit.framework` now adds authorization and reexports that adapter. This avoids changing the recovered Cobalt executable or native bridge. Existing installation tools sign both nested frameworks as part of the Watch app.

## Try it

1. Update using the corrected revision45 Windows installer and this revision46 IPA, keeping the same account and identifiers. Existing Health data need not be entered again.
2. Open the iPhone host and tap **Allow access to Health**. Enable the requested measurements, including sufficient history for the baseline and older profile records. Existing decisions may not trigger a fresh sheet; review Health permissions if a type was previously denied.
3. Open the Watch app and allow its own request. Reopen it after consent if the first sleep screen remains visible, so its native sleep-data check runs again. The iPhone host does not transfer a profile or samples to the Watch; consent/data synchronization must be verified on that device.
4. Report whether the added types appear, the Watch request opens and the sleep gate clears. Field availability and error codes suffice; no measurement values or private profiles are needed.

An Apple Sleep score visible in Health does not itself grant this app access to sleep samples. This app's experimental scoring engine consumes authorized samples; it does not import Apple's Sleep score as its readiness result.

## Validation and limits

- Host and Watch helper compile against the installed physical iPhoneOS/watchOS SDKs.
- A **read-type contract executable** ran on the Series9 watchOS27.2 simulator and resolved the exact 16 types, including sleep and heartbeat series. This does not run the recovered physical-device Cobalt app in a simulator.
- Package checks passed: ZIP integrity, companion IDs, scene configuration, no private signing profiles, additional framework dependency, byte-identical Cobalt executable and native bridge, byte-identical original fitness code instructions.
- A temporary ad-hoc signing check passed the complete nested framework/app resource chain. This is structural validation, not a usable development signature or proof that a physical device will install.
- **Revision46's physical permission sheet, full signing through WatchBridge and sleep flow are not yet verified.** Revision45's installation/host launch were confirmed by the tester; the previous installer build passed 161 Windows tests, which are not new revision46 app runtime tests.
- The payload still requires watchOS27.3. Series9/10 remain experimental. Platform permissions and available authorized history determine which measurements can be read; unavailable optional data is not fabricated.

## Rebuild

Download the revision45 unsigned IPA from https://github.com/izanamiiiiiiii/Readiness-Series11/releases/tag/readiness-host45-healthkit-experimental and extract the source ZIP into a working folder. With Xcode installed:

```
python3 source/build46.py --base-ipa Readiness-Host45-HealthKit-EXPERIMENTAL-unsigned.ipa --output outputs/Readiness-Host46-FullHealth-EXPERIMENTAL-unsigned.ipa
python3 source/Tests/verify-package.py
```

The builder requires the exact revision45 input SHA-256, preserves bundle IDs, replaces only the host executable/authorization wrapper and associated metadata, and strips local signatures before packaging. The SDK type-contract test source is included separately for a compatible Watch simulator.

References: https://developer.apple.com/documentation/healthkit/authorizing-access-to-health-data and https://developer.apple.com/documentation/healthkit/hkhealthstore/requestauthorization(toshare:read:completion:)
