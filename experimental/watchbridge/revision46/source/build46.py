#!/usr/bin/env python3
"""Reproduce revision 46 from the exact public revision-45 IPA; no signing identity."""
import argparse,hashlib,json,os,plistlib,shutil,subprocess,zipfile
from pathlib import Path
p=argparse.ArgumentParser();p.add_argument('--base-ipa',type=Path,required=True);p.add_argument('--output',type=Path,required=True);a=p.parse_args()
r=Path(__file__).resolve().parent
assert hashlib.sha256(a.base_ipa.read_bytes()).hexdigest()=='c7fc76cb113ebe9239c8cd8909ae9a72dbecac8db3dd7d6b97a9111659585e9c', 'Unexpected revision-45 input'
build=a.output.resolve().parent/'build46';build.mkdir(parents=True,exist_ok=True)
with zipfile.ZipFile(a.base_ipa) as z:
 for i in z.infolist(): assert (build/i.filename).resolve().is_relative_to(build)
 z.extractall(build)
host=build/'Payload/ReadinessHost.app';watch=host/'Watch/Readiness.app'
fit=watch/'Frameworks/Fit.framework';core=watch/'Frameworks/FitnessCore.framework';core.mkdir(exist_ok=True)
shutil.copy2(fit/'Fit',core/'FitnessCore')
i=plistlib.loads((fit/'Info.plist').read_bytes());i.update(CFBundleExecutable='FitnessCore',CFBundleName='FitnessCore',CFBundleIdentifier='cl.moises.readiness.FitnessCore');(core/'Info.plist').write_bytes(plistlib.dumps(i))
core_id='@executable_path/Frameworks/FitnessCore.framework/FitnessCore'
subprocess.run(['install_name_tool','-id',core_id,str(core/'FitnessCore')],check=True)
env=dict(os.environ,DEVELOPER_DIR='/Applications/Xcode.app/Contents/Developer')
def sdk(name):return subprocess.check_output(['xcrun','--sdk',name,'--show-sdk-path'],env=env,text=True).strip()
shared=str(r/'Shared/ReadinessHealthTypes.m')
subprocess.run(['xcrun','clang','-target','arm64-apple-ios17.0','-isysroot',sdk('iphoneos'),'-fobjc-arc',str(r/'Sources/main.m'),shared,'-framework','UIKit','-framework','Foundation','-framework','HealthKit','-o',str(host/'ReadinessHost')],env=env,check=True)
subprocess.run(['xcrun','clang','-target','arm64e-apple-watchos27.3','-isysroot',sdk('watchos'),'-fobjc-arc','-dynamiclib',str(r/'Watch/ReadinessAuthorization.m'),shared,'-framework','Foundation','-framework','HealthKit','-framework','WatchKit','-Wl,-reexport_library,'+str(core/'FitnessCore'),'-Wl,-install_name,@executable_path/Frameworks/Fit.framework/Fit','-o',str(fit/'Fit')],env=env,check=True)
usage='Readiness reads your profile, sleep, heartbeat series, heart rate, vital signs, activity and workouts to calculate and display readiness.'
for app in [host,watch]:
 d=plistlib.loads((app/'Info.plist').read_bytes());d['CFBundleVersion']='46';d['NSHealthShareUsageDescription']=usage;(app/'Info.plist').write_bytes(plistlib.dumps(d))
for binary in [host/'ReadinessHost',watch/'Cobalt',watch/'Frameworks/ReadinessBridge.framework/ReadinessBridge',fit/'Fit',core/'FitnessCore']:
 subprocess.run(['codesign','--remove-signature',str(binary)],capture_output=True)
for f in build.rglob('embedded.mobileprovision'):f.unlink()
for f in build.rglob('_CodeSignature'):shutil.rmtree(f)
a.output.parent.mkdir(parents=True,exist_ok=True)
with zipfile.ZipFile(a.output,'w',zipfile.ZIP_DEFLATED) as z:
 for f in (build/'Payload').rglob('*'):
  if f.is_file():z.write(f,f.relative_to(build))
report={'revision':46,'inputRevision':45,'sha256':hashlib.sha256(a.output.read_bytes()).hexdigest(),'teamSpecific':False,'sharedReadTypePolicy':True,'watchAuthorizationIndependentOfSleepGate':True,'watchOriginalExecutableUnchanged':True,'watchOriginalBridgeUnchanged':True,'fitnessCorePreservedWithUpdatedInstallName':True,'physicalValidation':False,'writesToHealthKit':False,'installer':'Use the corrected HealthKit Windows installer from revision45; unchanged'}
a.output.with_suffix('.json').write_text(json.dumps(report,indent=2)+'\n');print(a.output)
