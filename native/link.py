import lief,sys,subprocess,pathlib
s=pathlib.Path('native/stubs')
s.mkdir(exist_ok=True)
libs={'System':'/usr/lib/libSystem.B.dylib','objc':'/usr/lib/libobjc.A.dylib'}
for n in ['UIKit','Foundation','CoreFoundation']:
    libs[n]='/System/Library/Frameworks/'+n+'.framework/'+n
symbols={n:[] for n in libs}
symbols['System']=['dyld_stub_binder','___stack_chk_fail','___stack_chk_guard','_memcpy','_memset']
obj=lief.parse('gui.o')
for symbol in obj.symbols:
    k=symbol.name
    if symbol.value or not k.startswith('_'):continue
    if '$_UI' in k or k=='_UIApplicationMain':lib='UIKit'
    elif k.endswith('$_NSObject'):lib='objc'
    elif k.startswith('___CF') or k=='___NSArray0__' or k.split('$_')[-1] in {'NSArray','NSData','NSDate','NSDictionary','NSMutableArray','NSMutableDictionary'}:lib='CoreFoundation'
    elif '$_NS' in k or k in ['_NSClassFromString','___NSArray0__']:lib='Foundation'
    elif 'objc' in k or k=='_OBJC_EHTYPE_id':lib='objc'
    else:lib='System'
    symbols[lib].append(k)
for lib,path in libs.items():
    (s/('lib'+lib+'.tbd')).write_text("""--- !tapi-tbd
tbd-version: 4
targets: [ arm64-ios ]
install-name: '%s'
exports:
  - targets: [ arm64-ios ]
    symbols: [ %s ]
...
"""%(path,', '.join(sorted(set(symbols[lib])))))
subprocess.run([sys.argv[1],'cc','-target','aarch64-ios.15.0','-nostdlib','-Wl,-headerpad,0x1000','gui.o','-L'+str(s),*['-l'+n for n in libs],'-o',sys.argv[2]],check=True)
b=lief.parse(sys.argv[2])
print(b.build_version,[l.name for l in b.libraries])
