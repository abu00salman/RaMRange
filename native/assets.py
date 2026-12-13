import plistlib,runpy
from pathlib import Path
from PIL import Image,ImageDraw
app=Path('mobile/Applications/RaMRange.app')
app.mkdir(parents=True,exist_ok=True)
config=dict(CFBundleIdentifier='com.abu00salman.ramrange',CFBundleName='RaMRange',CFBundleDisplayName='RaMRange',
 CFBundleExecutable='RaMRange',CFBundlePackageType='APPL',CFBundleVersion='305',CFBundleShortVersionString='0.3.4',
 CFBundleInfoDictionaryVersion='6.0',CFBundleDevelopmentRegion='ar',CFBundleLocalizations=['ar'],
 UIDeviceFamily=[1],MinimumOSVersion='15.0',UILaunchScreen={},CFBundleSupportedPlatforms=['iPhoneOS'],
 UISupportedInterfaceOrientations=['UIInterfaceOrientationPortrait'],
 CFBundleIcons=dict(CFBundlePrimaryIcon=dict(CFBundleIconFiles=['Icon60'])))
(app/'Info.plist').write_bytes(plistlib.dumps(config))
r=runpy.run_path('pkg/usr/bin/ramrange')
extra={
 'Games':'8 ball pool|8ballpool|bowling crew|just dance now|among us|word salad|golf battle|brawl stars|subway surfers|royal match|hay day|stumble guys|clash royale|efootball|dream league soccer|pubgmobile',
 'Travel':'traveloka|hotels.com|flyday|here wego|grab|kayak|agoda|citilink|expedia|trip.com|trivago|skyscanner|hotel booking|الخطوط السعودية|طيران ناس|طيران أديل',
 'Finance':'bybit|kucoin|bitget|crypto.com|coinbase|alrajhi bank|الانماء|العربي الوطني',
 'Work':'camscanner|adobe scan|acrobat|localsend|google drive|google docs|google sheets|google slides|office lens|جداول بيانات|ماسح ضوئي',
 'Photos':'captions|artstudio pro|logo maker|designer|davinci resolve|photoleap|final cut camera|pixelmator|hypic|lightleap|filmora',
 'AI':'chat smith|dawn ai|chatsonic|chatbot|gpt4|gemini ai|poe ai',
 'Food':'maestro pizza|pizza hut|dominos|albaik|البيك|مايسترو|كيتا|الطازج',
 'Shopping':'maf carrefour|amazon shopping|carrefour|كارفور|trendyol|namshi|6thstreet|مستعمل|السيف غاليري',
 'Media':'htv pro|cloud stream|soundhound|shazam|vlc|starzplay|disney+|primevideo|youtube music|spotify|شاهد vip',
 'Health':'heartbeat|heart rate|خطواتي|heartbeet|calm|fitbit|stepsapp',
 'Sports':'globe soccer|big time sports|ad sports|sofascore|fotmob|365scores|onefootball|beinsports|beIN connect|دوري بلس|ثمانية',
 'Education':'code learning|codeacademy|sololearn|udemy|coursera|khan academy',
 'Utilities':'speedtest|clearwave|cleaner|air quality|google chrome|battery life|file manager|calculator|ترجمة google|الطقس|الحاسبة|البوصلة|قياس|الاختصارات',
 'Emulators':'delta|retro arch|provenance|manic emu|play emulator',
}
extra['Finance']+='|mobily pay|موبايلي باي|metamask|meem|ميم|molim|ملم|moonshot'
extra['Games']+='|mc5|modern combat|minion rush|mortal kombat|gameloft|warnerbros'
extra['Media']+='|mbc shahid|merlmovie|moviebox|movie box pro'
extra['Photos']+='|motionleap|memories365'
extra['Work']+='|mega|memopad|memo pad'
extra['Utilities']+='|mdc0|mdcx|misakax|mobily|موبايلي|ramrange'
extra['Developer']='github|gitlab|testflight|developer|pythonista|pyto'
for cat,terms in extra.items():
    r['RULES'][cat]=(r['RULES'].get(cat,'')+'|'+terms).strip('|')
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
