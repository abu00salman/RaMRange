import plistlib,runpy
from pathlib import Path
from PIL import Image,ImageDraw
app=Path('mobile/Applications/RaMRange.app')
app.mkdir(parents=True,exist_ok=True)
config=dict(CFBundleIdentifier='com.abu00salman.ramrange',CFBundleName='RaMRange',CFBundleDisplayName='RaMRange',
 CFBundleExecutable='RaMRange',CFBundlePackageType='APPL',CFBundleVersion='303',CFBundleShortVersionString='0.3.2',
 CFBundleInfoDictionaryVersion='6.0',CFBundleDevelopmentRegion='ar',CFBundleLocalizations=['ar'],
 UIDeviceFamily=[1],MinimumOSVersion='15.0',UILaunchScreen={},CFBundleSupportedPlatforms=['iPhoneOS'],
 UISupportedInterfaceOrientations=['UIInterfaceOrientationPortrait'],
 CFBundleIcons=dict(CFBundlePrimaryIcon=dict(CFBundleIconFiles=['Icon60'])))
(app/'Info.plist').write_bytes(plistlib.dumps(config))
r=runpy.run_path('pkg/usr/bin/ramrange')
rules=[[cat,[t.replace(' ','').replace('-','').replace('_','').replace('.','') for t in terms.split('|')]] for cat,terms in r['RULES'].items()]
(app/'Rules.plist').write_bytes(plistlib.dumps(rules))
im=Image.new('RGB',(600,600))
d=ImageDraw.Draw(im)
for y in range(600):
    d.line((0,y,599,y),fill=(27,155-y*95//600,243-y*23//600))
for i,(x,y) in enumerate([(92,92),(320,92),(92,320),(320,320)]):
    if i==3:
        d.rounded_rectangle((x+6,y+6,x+182,y+182),50,fill='#76f1dc')
        d.line([(x+49,y+93),(x+83,y+126),(x+141,y+62)],fill='#123796',width=22,joint='curve')
    else:
        d.rounded_rectangle((x,y,x+188,y+188),49,fill='white')
for scale in [2,3]:
    im.resize((60*scale,60*scale),Image.Resampling.LANCZOS).save(app/('Icon60@%dx.png'%scale))
