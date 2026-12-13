import unittest, runpy, plistlib, tempfile
from pathlib import Path
r=runpy.run_path('pkg/usr/bin/ramrange')
plan,cat,save=r['plan'],r['category'],r['save']
def state(items):
    return dict(iconLists=[items[i:i+24] for i in range(0,len(items),24)],buttonBar=['Phone','Safari'],version=2)
def folder(name,items):
    return dict(listType='folder',displayName=name,iconLists=[items])
class Tests(unittest.TestCase):
    def test_keywords(self):
        for c,names in {'Finance':['ANB Mobile','anb','الراجحي','STC Bank'],'Government':['أبشر','نفاذ','توكلنا'],'Games':['Lucky Luna','Hunters'],'Security':['Gaming VPN','AdBlock Pro'],'Utilities':['Files','alkahraba1'],'Emulators':['iGBA','AD Boy'],'Review':['Unlisted']}.items():
            for name in names: self.assertEqual(cat('sample.id',name),c,name)
        self.assertEqual(cat('org.example.foo','',6014),'Games')
    def test_many(self):
        for n in [1,9,10,36,37,72,73,250,360]:
            a=state(['games.'+str(i) for i in range(n)])
            b=plan(a,{},{} )[0]
            self.assertEqual(b,plan(b,{},{} )[0])
            self.assertEqual(len(b['iconLists'][0]),(n+35)//36)
            for d in b['iconLists'][0]:
                self.assertLessEqual(max(map(len,d['iconLists'])),9)
            self.assertEqual(r['inventory'](a),r['inventory'](b))
    def test_keep_and_merge(self):
        f=folder('Personal',['a','b'])
        a=state([f,folder('Government',['c']),'org.nafath','x','x'])
        b=plan(a,{},dict(x='Finance'))[0]
        self.assertEqual(b['buttonBar'],a['buttonBar'])
        self.assertEqual(b['iconLists'][0],[f,folder('Government',['c','org.nafath']),folder('Finance',['x','x'])])
    def test_widget(self):
        with self.assertRaises(ValueError): plan(state([{'widget':1}]),{},{} )
    def test_full(self):
        a=state([folder('Personal',['org.nafath','org.anb']),folder('Games',['org.telegram'])])
        b=plan(a,{},{},full=True)[0]
        self.assertEqual(b,state([folder('Government',['org.nafath']),folder('Finance',['org.anb']),folder('Social',['org.telegram'])]))
    def test_undo(self):
        with tempfile.TemporaryDirectory() as t:
            p=Path(t)/'layout'; data=Path(t)/'history'
            a=state([folder('Original',['org.anb','org.nafath'])])
            old=plistlib.dumps(a); new=plistlib.dumps(plan(a,{},{},full=True)[0])
            p.write_bytes(old)
            save(p,old,new,data,sorting=True)
            save(p,new,r['undo_target'](data),data)
            self.assertEqual(p.read_bytes(),old)
            self.assertEqual(r['undo_target'](data),old)
            self.assertEqual(len(list(data.glob('2*.plist'))),2)
            (data/r['read'](data/'last-sort.plist')['file']).write_bytes(b'bad')
            with self.assertRaises(ValueError): r['undo_target'](data)
    def test_backup_failure(self):
        with tempfile.TemporaryDirectory() as t:
            p=Path(t)/'layout'; data=Path(t)/'blocked'; data.touch()
            a=state(['org.anb'])
            old=plistlib.dumps(a); p.write_bytes(old)
            with self.assertRaises(OSError): save(p,old,plistlib.dumps(plan(a,{},{})[0]),data,sorting=True)
            self.assertEqual(p.read_bytes(),old)
    def test_rootfs(self):
        with tempfile.TemporaryDirectory() as t:
            roots=[Path(t)/'rootfs',Path(t)]
            path=roots[0]/'private/var/mobile/Library/SpringBoard/IconState.plist'
            path.parent.mkdir(parents=True)
            path.write_bytes(plistlib.dumps(state(['org.anb'])))
            (roots[0]/'var').symlink_to('private/var')
            self.assertEqual(r['discover'](roots)[0],path)
            version=roots[0]/'System/Library/CoreServices/SystemVersion.plist'
            version.parent.mkdir(parents=True)
            version.write_bytes(plistlib.dumps(dict(ProductVersion='15.4.1')))
            self.assertEqual(r['system_version'](roots),'15.4.1')
            app=roots[0]/'Applications/Example.app'
            app.mkdir(parents=True)
            (app/'Info.plist').write_bytes(plistlib.dumps(dict(CFBundleIdentifier='org.anb')))
            self.assertIn('org.anb',r['scan'](roots))
    def test_distinct(self):
        with tempfile.TemporaryDirectory() as t:
            roots=[Path(t)/'rootfs',Path(t)]
            for root in roots:
                path=root/'var/mobile/Library/SpringBoard/IconState.plist'
                path.parent.mkdir(parents=True)
                path.write_bytes(plistlib.dumps(state(['org.anb'])))
            with self.assertRaisesRegex(ValueError,'Multiple'): r['discover'](roots)
    def test_missing(self):
        with tempfile.TemporaryDirectory() as t:
            with self.assertRaisesRegex(ValueError,'not found'): r['discover']([Path(t)])
            self.assertFalse(list(Path(t).iterdir()))
    def test_restore(self):
        with tempfile.TemporaryDirectory() as t:
            p=Path(t)/'state'; data=Path(t)/'backups'
            a=state(['org.anb','org.nafath'])
            old=plistlib.dumps(a); new=plistlib.dumps(plan(a,{},{} )[0])
            p.write_bytes(old)
            save(p,old,new,data)
            self.assertEqual(p.read_bytes(),new)
            backup=next(data.glob('*.plist'))
            self.assertEqual(backup.read_bytes(),old)
            with self.assertRaises(ValueError): save(p,old,new,data)
            save(p,new,backup.read_bytes(),data)
            self.assertEqual(p.read_bytes(),old)
            with self.assertRaises(ValueError): save(p,old,plistlib.dumps(state(['x'])),data)
if __name__=='__main__': unittest.main()
