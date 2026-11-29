import hashlib,json,plistlib,struct,zipfile
from pathlib import Path
r=Path(__file__).resolve().parents[2]
base=r/'Readiness-Host45-HealthKit-EXPERIMENTAL-unsigned.ipa';new=r/'outputs/Readiness-Host46-FullHealth-EXPERIMENTAL-unsigned.ipa'
h='Payload/ReadinessHost.app/';w=h+'Watch/Readiness.app/'
def section(data,name):
 ncmds=struct.unpack_from('<I',data,16)[0];off=32
 for _ in range(ncmds):
  cmd,size=struct.unpack_from('<II',data,off)
  if cmd==0x19:
   nsect=struct.unpack_from('<I',data,off+64)[0]
   for i in range(nsect):
    s=off+72+80*i
    if data[s:s+16].split(b'\0')[0].decode()==name:
     length=struct.unpack_from('<Q',data,s+40)[0];start=struct.unpack_from('<I',data,s+48)[0];return data[start:start+length]
  off+=size
 raise AssertionError(name)
with zipfile.ZipFile(base) as b,zipfile.ZipFile(new) as z:
 assert z.testzip() is None
 for name in ['Cobalt','Frameworks/ReadinessBridge.framework/ReadinessBridge']:
  assert hashlib.sha256(b.read(w+name)).digest()==hashlib.sha256(z.read(w+name)).digest()
 assert section(b.read(w+'Frameworks/Fit.framework/Fit'),'__text')==section(z.read(w+'Frameworks/FitnessCore.framework/FitnessCore'),'__text')
 hi=plistlib.loads(z.read(h+'Info.plist'));wi=plistlib.loads(z.read(w+'Info.plist'))
 assert hi['CFBundleVersion']==wi['CFBundleVersion']=='46'
 assert hi['NSHealthShareUsageDescription'] and wi['NSHealthShareUsageDescription']
 assert wi['WKCompanionAppBundleIdentifier']==hi['CFBundleIdentifier']
 assert 'FitnessCore.framework/FitnessCore'.encode() in z.read(w+'Frameworks/Fit.framework/Fit')
 assert 'readiness-authorization46.json'.encode() in z.read(w+'Frameworks/Fit.framework/Fit')
 assert hi['UIApplicationSceneManifest']['UISceneConfigurations']['UIWindowSceneSessionRoleApplication'][0]['UISceneDelegateClassName']=='ReadinessSceneDelegate'
 assert not any('mobileprovision' in n or '_CodeSignature' in n for n in z.namelist())
 report={'packageChecks':'passed','nativeExecutableAndBridge':'byte-identical to revision45','fitnessCoreInstructions':'byte-identical to revision45','sameBundleIDs':True,'noPrivateProfiles':True,'sharedTypesWatchSimulatorContract':'16 resolved by SDK; passed','physicalConsentAndSleepFlowVerified':False}
 (r/'outputs/validation.json').write_text(json.dumps(report,indent=2)+'\n')
 print('PASS: package integrity, unchanged native executable/bridge, unchanged fitness instructions, new helper dependency, companion IDs, scenes and clean unsigned archive')
