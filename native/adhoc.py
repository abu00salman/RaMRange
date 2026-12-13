"""Ad hoc SHA256 signature for an unsigned arm64 Mach-O with a spare source-version command."""
import struct,hashlib,sys,plistlib
from pathlib import Path
p=Path(sys.argv[1])
b=bytearray(p.read_bytes())
info=p.with_name('Info.plist').read_bytes()
identifier=plistlib.loads(info)['CFBundleIdentifier'].encode()+b'\0'
assert b[:4]==b'\xcf\xfa\xed\xfe'
offset=32
for _ in range(struct.unpack_from('<I',b,16)[0]):
    cmd,size=struct.unpack_from('<II',b,offset)
    if cmd==0x80000028: struct.pack_into('<Q',b,offset+16,0)
    if cmd==0x19 and b[offset+8:offset+14] in (b'__TEXT',b'__DATA'):
        vm,fo,fs=struct.unpack_from('<QQQ',b,offset+32)
        assert fs<=vm<=((fs+16383)//16384*16384)
        aligned=(fs+16383)//16384*16384
        assert not any(b[fo+fs:fo+aligned])
        struct.pack_into('<Q',b,offset+32,aligned)
        struct.pack_into('<Q',b,offset+48,aligned)
    if cmd==0x19 and b[offset+8:offset+18]==b'__LINKEDIT': link=offset
    if cmd==0x19 and b[offset+8:offset+14]==b'__TEXT': textsize=struct.unpack_from('<Q',b,offset+48)[0]
    assert cmd!=0x1d
    offset+=size
b+=bytes(-len(b)%16)
start=len(b)
count=(start+4095)//4096
hashoff=88+len(identifier)+32
cdlen=hashoff+32*count
length=20+cdlen
assert not any(b[offset:offset+16])
n,sz=struct.unpack_from('<II',b,16)
struct.pack_into('<II',b,16,n+1,sz+16)
struct.pack_into('<4I',b,offset,0x1d,16,start,length)
filesize=start+length-struct.unpack_from('<Q',b,link+40)[0]
struct.pack_into('<Q',b,link+48,filesize)
struct.pack_into('<Q',b,link+32,(filesize+16383)//16384*16384)
cd=struct.pack('>9I4B4I4Q',0xfade0c02,cdlen,0x20400,2,hashoff,88,1,count,start,32,2,0,12,0,0,0,0,0,0,textsize,1)
digest=lambda x:hashlib.sha256(x).digest()
cd+=identifier+digest(info)+b''.join(digest(b[i:i+4096]) for i in range(0,start,4096))
assert len(cd)==cdlen
b+=struct.pack('>5I',0xfade0cc0,length,1,0,20)+cd
p.write_bytes(b)
