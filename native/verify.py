import hashlib,struct,plistlib
from pathlib import Path
from PIL import Image
base=Path('mobile/Applications/RaMRange.app')
info=(base/'Info.plist').read_bytes()
b=(base/plistlib.loads(info)['CFBundleExecutable']).read_bytes()
assert b[:4]==bytes.fromhex('cffaedfe')
assert struct.unpack_from('<I',b,4)[0]==0x100000c
o=32
for i in range(struct.unpack_from('<I',b,16)[0]):
    cmd,n=struct.unpack_from('<II',b,o)
    if cmd==0x1d:offset,size=struct.unpack_from('<II',b,o+8)
    if cmd==0x32:assert struct.unpack_from('<II',b,o+8)==(2,15<<16)
    o+=n
assert len(b)==offset+size
_,_,slots,_,start,_,x,_,d=struct.unpack_from('>9I',b,offset)
assert slots==3
cd=b[offset+start:offset+x]
xml=b[offset+x:offset+d]
der=b[offset+d:]
assert plistlib.loads(xml[8:])==plistlib.loads(Path('native/Access.plist').read_bytes())
h=struct.unpack_from('>I',cd,16)[0]
assert cd[h-224:h-192]==hashlib.sha256(der).digest()
assert cd[h-160:h-128]==hashlib.sha256(xml).digest()
assert cd[h-32:h]==hashlib.sha256(info).digest()
assert cd[h:]==b''.join(hashlib.sha256(b[:offset][k:k+4096]).digest() for k in range(0,offset,4096))
for scale in [2,3]:assert Image.open(base/f'Icon60@{scale}x.png').size==(60*scale,)*2
rules=dict(plistlib.loads((base/'Rules.plist').read_bytes()))
assert 'anb' in rules['Finance'] and 'نفاذ' in rules['Government']
assert 'python' not in Path('mobile/DEBIAN/control').read_text()
print('Verified Mach-O target, ad hoc hashes, icons, rules and package dependencies')
o=32
for i in range(struct.unpack_from('<I',b,16)[0]):
    cmd,n=struct.unpack_from('<II',b,o)
    if cmd==0x19:
        vm,fo,fs=struct.unpack_from('<QQQ',b,o+32)
        assert vm%16384==0 and fo%16384==0
        assert fo+fs<=len(b)
    if cmd==0x80000028:assert struct.unpack_from('<Q',b,o+16)[0]==0
    o+=n
assert b'RRAppDelegate\0' in b and b'RRHomeController\0' in b
print('Verified page alignment, default stack and app classes')
known=plistlib.loads((base/'Identifiers.plist').read_bytes())
assert len([x for x in known.values() if x=='Apple'])==72
for bid,destination in [('com.apple.mobilemail','Apple'),('com.apple.camera','Apple'),('com.apple.mobilenotes','Apple'),('com.apple.DocumentsApp','Apple'),('com.google.Gmail','Work'),('com.microsoft.Office.Outlook','Work'),('example.mobilemail',None),('com.apple.mobilemail.copy',None)]:
    assert known.get(bid)==destination
print('Verified exact bundle mappings including localized Mail, Gmail, Outlook and lookalikes.')
