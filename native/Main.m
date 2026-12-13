#include <sys/stat.h>
#include <errno.h>
#ifdef RR_CROSS
#import "Compat.h"
#else
#import <UIKit/UIKit.h>
#include <unistd.h>
typedef NSUInteger U; typedef NSInteger I;
#endif
extern unsigned int getuid(void);
#define fmt(...) [NSString stringWithFormat:__VA_ARGS__]
#define is(x,c) [(x) isKindOfClass:[c class]]
#define fm [NSFileManager defaultManager]
#define join(a,b) [(a) stringByAppendingPathComponent:(b)]
#define arr() [NSMutableArray new]
#define dict() [NSMutableDictionary new]
#include <dlfcn.h>
@interface NSObject (RRMetadata)
-(id)valueForKey:(NSString*)key;
+(id)actionWithReason:(NSString*)reason options:(U)options targetURL:(id)url;
+(id)sharedService;
+(id)setWithObject:(id)obj;
-(void)sendActions:(id)actions withResult:(id)result;
+(id)defaultWorkspace;
-(NSArray*)allApplications;
-(NSString*)bundleIdentifier;
-(NSString*)localizedName;
@end
static id decode(NSData *raw){
    return raw?[NSPropertyListSerialization propertyListWithData:raw options:0 format:0 error:nil]:nil;
}
static NSData *encode(id state){
    return [NSPropertyListSerialization dataWithPropertyList:state format:200 options:0 error:nil];
}
static NSString *locate(NSMutableArray *report){
    NSString *chosen=nil;
    struct stat first={0};
    BOOL conflict=NO;
    for(NSString *prefix in @[@"/rootfs/private/var",@"/rootfs/var",@"/private/var",@"/var"]){
        NSString *p=join(prefix,@"mobile/Library/SpringBoard/IconState.plist");
        struct stat st={0};
        if(lstat([p fileSystemRepresentation],&st)!=0){
            int code=errno;
            NSString *why=code==ENOENT?@"غير موجود":(code==EACCES||code==EPERM)?@"رفض الوصول":@"خطأ";
            [report addObject:fmt(@"%@ • %@ (%d)",prefix,why,code)];
            continue;
        }
        if(!S_ISREG(st.st_mode)){
            [report addObject:fmt(@"%@ • ليس ملفًا عاديًا",prefix)];
            continue;
        }
        if(chosen&&(first.st_dev!=st.st_dev||first.st_ino!=st.st_ino)){
            conflict=YES;continue;
        }
        if(!chosen){chosen=p;first=st;}
    }
    if(conflict){
        [report removeAllObjects];[report addObject:@"وُجد ملفان مختلفان. أوقفنا الحفظ."];return nil;
    }
    return chosen;
}
static BOOL app(id x){return is(x,NSString)&&[x length]>0;}
static BOOL folder(id x){return is(x,NSDictionary)&&[x[@"listType"] isEqual:@"folder"]&&is(x[@"iconLists"],NSArray);}
static BOOL special(id page){
    for(id x in page) if(!app(x)&&!folder(x))return YES;
    return NO;
}
static BOOL valid(id state){
    if(!is(state,NSDictionary)||!is(state[@"buttonBar"],NSArray)||!is(state[@"iconLists"],NSArray))return NO;
    NSArray *pages=state[@"iconLists"];
    if(![pages count]||[pages count]>15)return NO;
    for(id page in pages)if(!is(page,NSArray)||[page count]>24)return NO;
    return YES;
}
static BOOL flatten(NSArray *pages,NSMutableArray *list){
    for(id page in pages){
        if(!is(page,NSArray))return NO;
        for(id x in page){
            if(folder(x)){if(!flatten(x[@"iconLists"],list))return NO;}
            else [list addObject:x];
        }
    }
    return YES;
}
#include <stdlib.h>
#include "Match.h"
static int sameValue(void *x,void *y,U i,U j){
    NSArray *left=(__bridge NSArray*)x,*right=(__bridge NSArray*)y;
    return [left[i] isEqual:right[j]];
}
static NSString *mismatch(id a,id b){
    if(!valid(a)||!valid(b))return @"V1 • بنية الصفحات غير صالحة";
    if(![a[@"buttonBar"] isEqual:b[@"buttonBar"]])return @"V2 • اختلاف الشريط السفلي";
    NSMutableDictionary *left=[a mutableCopy],*right=[b mutableCopy];
    [left removeObjectForKey:@"iconLists"];[right removeObjectForKey:@"iconLists"];
    if(![left isEqual:right])return @"V3 • اختلاف بيانات الشاشة";
    NSMutableArray *x=arr(),*y=arr();
    if(!flatten(a[@"iconLists"],x)||!flatten(b[@"iconLists"],y))return @"V4 • مجلد غير مدعوم";
    if([x count]!=[y count])return fmt(@"V5 • عدد العناصر %lu مقابل %lu",[x count],[y count]);
    if(!rrEqualItems([x count],[y count],(__bridge void*)x,(__bridge void*)y,sameValue))
        return @"V6 • اختلاف محتوى الأيقونات أو تكرارها";
    return nil;
}
static NSString *folderTitle(id d){
    if(!folder(d))return nil;
    id name=d[@"displayName"]?:d[@"defaultDisplayName"];
    return is(name,NSString)?name:nil;
}
static NSArray *contents(id d){
    NSMutableArray *list=arr();
    if(!folder(d))return nil;
    for(id page in d[@"iconLists"]){
        if(!is(page,NSArray)||[page count]>9)return nil;
        for(id bid in page){if(!app(bid))return nil;[list addObject:bid];}
    }
    return list;
}
// A saved v0.3.3 preview may predate the ownership manifest. Only adopt a
// category when its name was absent and all children used to be loose.
static NSDictionary *ownership(id source,id previous,id recorded){
    NSMutableDictionary *known=dict(),*reserved=dict(),*loose=dict(),*seen=dict();
    BOOL migrate=!recorded&&valid(previous);
    if(migrate)for(NSArray *page in previous[@"iconLists"])for(id x in page){
        if(app(x))loose[x]=@1;
        else if(folderTitle(x))reserved[[folderTitle(x) lowercaseString]]=@1;
    }
    for(NSArray *page in source[@"iconLists"])for(id x in page){
        NSString *name=folderTitle(x);
        if(!name)continue;
        if(seen[name]){[known removeObjectForKey:name];continue;}
        seen[name]=@1;
        NSArray *items=contents(x);
        if(![items count]||[items count]>36)continue;
        if(is(recorded,NSDictionary)&&[recorded[name] isEqual:items])known[name]=items;
        if(!migrate||reserved[[name lowercaseString]])continue;
        BOOL ok=YES;
        for(id bid in items)if(!loose[bid]){ok=NO;break;}
        if(ok)known[name]=items;
    }
    return known;
}
static BOOL extensionOnly(id a,id b){
    if([a isEqual:b])return YES;
    if(!folder(a)||!folder(b))return NO;
    NSMutableDictionary *copy=[a mutableCopy];copy[@"iconLists"]=b[@"iconLists"];
    if(![copy isEqual:b])return NO;
    NSArray *old=contents(a),*now=contents(b);
    if(![old count]||[now count]<=[old count]||[now count]>36)return NO;
    for(U i=0;i<[old count];i++)if(![old[i] isEqual:now[i]])return NO;
    return YES;
}
static NSString *protectedFolders(id original,id sorted){
    NSArray *src=original[@"iconLists"],*dst=sorted[@"iconLists"];
    for(U i=0;i<[src count];i++){
        NSArray *page=src[i];
        if(special(page)&&(i>=[dst count]||![page isEqual:dst[i]]))return @"V7 • تغيّرت صفحة محمية";
        U cursor=0;
        for(id x in page)if(folder(x)){
            if(i>=[dst count])return @"V8 • صفحة مجلد مفقودة";
            NSArray *row=dst[i];
            while(cursor<[row count]&&!extensionOnly(x,row[cursor]))cursor++;
            if(cursor==[row count])return @"V9 • تغيّر مجلد سابق";
            cursor++;
        }
    }
    return nil;
}
static NSString *checkSort(id original,id sorted){
    return mismatch(original,sorted)?:protectedFolders(original,sorted);
}
static NSString *clean(NSString *s){
    s=[s lowercaseString];
    for(NSString *x in @[@" ",@"-",@"_",@"."])s=[s stringByReplacingOccurrencesOfString:x withString:@""];
    return s;
}
static BOOL categoryTitle(NSString *title,NSString *base){
    if([title isEqual:base])return YES;
    if([base isEqual:@"Apple"]&&([[clean(title) stringByReplacingOccurrencesOfString:@"" withString:@""] isEqual:@"apple"]||[title isEqual:@"آبل"]))return YES;
    I k=[[[title componentsSeparatedByString:@" "] lastObject] integerValue];
    return k>=2&&[title isEqual:fmt(@"%@ %ld",base,k)];
}
static NSDictionary *resource(NSString *name){
    return [NSDictionary dictionaryWithContentsOfFile:[[NSBundle mainBundle] pathForResource:name ofType:@"plist"]];
}
static NSString *classify(NSString *bid,NSString *name,NSArray *rules,NSDictionary *ids,NSDictionary *genres,NSMutableDictionary *why){
    if(ids[bid]){
        why[bid]=fmt(@"معرّف مطابق • %@",bid);
        return ids[bid];
    }
    if([bid hasPrefix:@"sa.gov."]){
        why[bid]=@"نطاق حكومي سعودي";
        return @"Government";
    }
    if(genres[bid]){
        why[bid]=@"فئة التطبيق المحلية";
        return genres[bid];
    }
    NSString *n=clean(name);
    if([n length]>=3&&![n isEqual:@"mail"]&&![n isEqual:@"files"]&&![n isEqual:@"apple"]){
        for(NSArray *rule in rules)if([rule[1] containsObject:n]){
            why[bid]=@"تطابق الاسم فقط • راجع الاقتراح";
            return rule[0];
        }
    }
    why[bid]=@"غير مصنّف";
    return @"Others";
}
static NSDictionary *namesMap(NSMutableDictionary *genres){
    NSMutableDictionary *map=dict();
    NSDictionary *keys=resource(@"Genres");
    @try{
        Class cls=NSClassFromString(@"LSApplicationWorkspace");
        if(cls)for(id proxy in [[cls defaultWorkspace] allApplications]){
            @try{
                NSString *bid=[proxy bundleIdentifier],*name=[proxy localizedName];
                if(!bid)continue;
                if(name)map[bid]=name;
                id genre=[proxy valueForKey:@"genreID"];
                if(genre&&keys[[genre description]])genres[bid]=keys[[genre description]];
            }@catch(id ex){}
        }
    }@catch(id err){}
    return map;
}
static NSArray *pack(NSArray *items){
    NSMutableArray *result=arr();
    for(id bid in items){
        if(![result count]||[[result lastObject] count]==9)[result addObject:arr()];
        [[result lastObject] addObject:bid];
    }
    return result;
}
static NSString *detailLine(NSString *bid,NSDictionary *names,NSDictionary *why,NSDictionary *origin){
    return fmt(@"%@ • %@\n%@",names[bid]?:bid,origin[bid]?:@"الشاشة",why[bid]?:@"");
}
static id buildPlan(id state,NSDictionary *managed,NSMutableArray *rows,NSMutableArray *stats,BOOL fixture){
    NSArray *rules=[NSArray arrayWithContentsOfFile:[[NSBundle mainBundle] pathForResource:@"Rules" ofType:@"plist"]];
    if(![rules count])return nil;
    NSDictionary *ids=resource(@"Identifiers");
    if(![ids[@"com.apple.mobilemail"] isEqual:@"Apple"])return nil;
    NSMutableDictionary *genres=dict(),*why=dict(),*origin=dict(),*active=[managed mutableCopy];
    NSDictionary *names=fixture?@{@"com.apple.mobilemail":@"البريد",@"com.google.Gmail":@"Mail"}:namesMap(genres);
    NSMutableArray *retained=arr();
    U corrected=0,unknown=0,untracked=0;
    NSMutableArray *pages=arr(),*slots=arr(),*categories=arr();
    NSMutableDictionary *groups=dict(),*used=dict();
    NSMutableArray *lockedPages=arr(); id hole=[NSObject new]; U kept=0,locked=0,total=0;
    for(NSArray *page in state[@"iconLists"]){
        NSMutableArray *protectedRow=arr();[retained addObject:protectedRow];
        BOOL frozen=special(page);
        if(frozen)locked++;
        NSMutableArray *dest=arr();[pages addObject:dest];if(frozen)[lockedPages addObject:dest];
        for(id x in page){
            if(folder(x)){
                kept++;
                NSString *label=x[@"displayName"]?:x[@"defaultDisplayName"];
                if(is(label,NSString))used[[label lowercaseString]]=@1;
                NSArray *members=contents(x);
                if(is(label,NSString)&&categoryTitle(label,@"Others")&&![members isEqual:managed[label]])untracked++;
                if(!frozen&&is(label,NSString)&&[members count]&&[members isEqual:managed[label]]&&!categoryTitle(label,@"Apple")){
                    NSMutableArray *rest=arr();
                    BOOL other=categoryTitle(label,@"Others");
                    for(NSString *bid in members){
                        NSString *cat=classify(bid,names[bid],rules,ids,genres,why);
                        BOOL exact=ids[bid]!=nil;
                        BOOL reliable=exact||genres[bid]!=nil||[bid hasPrefix:@"sa.gov."];
                        if(!categoryTitle(label,cat)&&((other&&reliable&&![cat isEqual:@"Others"])||[cat isEqual:@"Apple"])){
                            if(!groups[cat]){groups[cat]=arr();[categories addObject:cat];}
                            [groups[cat] addObject:bid];origin[bid]=label;corrected++;
                        }else{
                            [rest addObject:bid];if(other)unknown++;
                        }
                    }
                    if([rest count]!=[members count]){
                        if(![rest count])continue;
                        NSMutableDictionary *shorter=[x mutableCopy];shorter[@"iconLists"]=pack(rest);
                        active[label]=rest;
                        [dest addObject:shorter];[protectedRow addObject:shorter];continue;
                    }
                }
            }
            if(frozen||!app(x)){[dest addObject:x];[protectedRow addObject:x];continue;}
            NSString *cat=classify(x,names[x],rules,ids,genres,why);
            if(!groups[cat]){groups[cat]=arr();[categories addObject:cat];}
            [groups[cat] addObject:x];total++;
            [slots addObject:@[dest,@([dest count])]];[dest addObject:hole];
        }
    }
    U pos=0;
    for(NSString *cat in [categories sortedArrayUsingSelector:@selector(compare:)]){
        NSArray *items=groups[cat];U number=1;
        U i=0;
        for(NSMutableArray *dest in pages){
            // Frozen pages retain all slots. The hole marker is only used on editable pages.
            if([lockedPages containsObject:dest])continue;
            for(U n=0;n<[dest count]&&i<[items count];n++){
                id existing=dest[n];
                NSString *title=folderTitle(existing);
                if(!title||!categoryTitle(title,cat))continue;
                NSArray *members=contents(existing);
                BOOL apple=[cat isEqual:@"Apple"]&&([clean(title) isEqual:@"apple"]||[clean(title) isEqual:@"apple"]||[title isEqual:@"آبل"]);
                if(!members||(!apple&&![members isEqual:active[title]])||[members count]>=36)continue;
                NSMutableArray *inner=arr(),*labels=arr();
                for(NSArray *page in existing[@"iconLists"])[inner addObject:[page mutableCopy]];
                U count=[members count];
                U stop=i+rrAppendLimit(count,[items count]-i);
                while(i<stop){
                    if(![inner count]||[[inner lastObject] count]>=9)[inner addObject:arr()];
                    if([inner count]>4)break;
                    NSString *bid=items[i++];count++;
                    [[inner lastObject] addObject:bid];[labels addObject:detailLine(bid,names,why,origin)];
                }
                if(![labels count])continue;
                NSMutableDictionary *d=[existing mutableCopy];d[@"iconLists"]=inner;
                dest[n]=d;
                [rows addObject:@[fmt(@"%@  +%lu",title,[labels count]),[labels componentsJoinedByString:@"\n\n"]]];
            }
        }
        for(;i<[items count];){

            NSString *title=cat;
            while(used[[title lowercaseString]])title=fmt(@"%@ %lu",cat,++number);
            used[[title lowercaseString]]=@1;
            NSMutableArray *inner=arr(),*labels=arr();
            U take=[items count]-i;if(take>36)take=take==37?35:36;
            for(U j=0;j<take;j++){
                if(j%9==0)[inner addObject:arr()];
                NSString *bid=items[i++];[[inner lastObject] addObject:bid];[labels addObject:detailLine(bid,names,why,origin)];
            }
            if(pos==[slots count]){
                NSMutableArray *space=nil;
                for(NSMutableArray *row in pages)if([row count]<24&&![lockedPages containsObject:row]){space=row;break;}
                if(!space){
                    if([pages count]>=15)return nil;
                    space=arr();[pages addObject:space];
                }
                [slots addObject:@[space,@([space count])]];[space addObject:hole];
            }
            NSArray *slot=slots[pos++];NSMutableArray *target=slot[0];
            target[[slot[1] unsignedLongValue]]=@{@"listType":@"folder",@"displayName":title,@"iconLists":inner};
            [rows addObject:@[title,[labels componentsJoinedByString:@"\n\n"]]];
        }
    }
    NSMutableArray *out=arr();
    for(NSArray *page in pages){
        NSMutableArray *row=arr();
        for(id x in page)if(x!=hole)[row addObject:x];
        [out addObject:row];
    }
    while([out count]>1&&![[out lastObject] count])[out removeLastObject];
    NSMutableDictionary *result=[state mutableCopy];result[@"iconLists"]=out;
    [stats addObject:fmt(@"0.5.0 • %lu تطبيقًا خارج المجلدات • %lu مجلدًا محفوظًا\n%lu صفحة محمية بالكامل • %lu صفحة أصلية",total,kept,locked,[state[@"iconLists"] count])];
    for(NSArray *page in out)for(id x in page)if(app(x)&&!special(page))return nil;
    NSMutableDictionary *guard=[state mutableCopy];guard[@"iconLists"]=retained;
    if(mismatch(state,result)||protectedFolders(guard,result))return nil;
    if(untracked)[stats addObject:fmt(@"%lu مجلدات Others دون سجل مطابق، لم تُعدّل",untracked)];
    [stats addObject:fmt(@"%lu تصحيحًا من المجلدات • %lu متبقيًا في Others التابعة للأداة",corrected,unknown)];
    return result;
}
// Device-side regression check using only in-memory fixtures.
static id plan(id state,NSDictionary *managed,NSMutableArray *rows,NSMutableArray *stats){
    return buildPlan(state,managed,rows,stats,NO);
}
static BOOL mailFixture(void){
    NSString *mail=@"com.apple.mobilemail",*gmail=@"com.google.Gmail",*unknown=@"example.mobilemail";
    id apple=@{@"listType":@"folder",@"displayName":@"Apple ",@"iconLists":@[@[@"com.apple.Health"]]};
    id other=@{@"listType":@"folder",@"displayName":@"Others 6",@"iconLists":@[@[mail,gmail,unknown]]};
    id personal=@{@"listType":@"folder",@"displayName":@"Personal",@"iconLists":@[@[@"com.apple.camera"]]};
    id src=@{@"buttonBar":@[@"com.apple.mobilephone"],@"iconLists":@[@[apple,other,personal]]};
    id dst=buildPlan(src,@{@"Others 6":@[mail,gmail,unknown]},arr(),arr(),YES);
    if(!dst||mismatch(src,decode(encode(dst))))return NO;
    NSArray *row=dst[@"iconLists"][0];
    if([row count]!=4)return NO;
    return [contents(row[0]) isEqual:@[@"com.apple.Health",mail]]&&[contents(row[1]) isEqual:@[unknown]]
        &&[row[2] isEqual:personal]&&[folderTitle(row[3]) isEqual:@"Work"]&&[contents(row[3]) isEqual:@[gmail]];
}
static BOOL verifyPlanner(void){
    NSArray *old=@[@"a",@"b"];
    id f=@{@"listType":@"folder",@"displayName":@"Games",@"iconLists":@[old]};
    id more=@{@"listType":@"folder",@"displayName":@"Games",@"iconLists":@[@[@"a",@"b",@"c"]]};
    id changed=@{@"listType":@"folder",@"displayName":@"Games",@"iconLists":@[@[@"b",@"a",@"c"]]};
    id src=@{@"iconLists":@[@[f,@"c"]],@"buttonBar":@[@"phone"]};
    id dst=@{@"iconLists":@[@[more]],@"buttonBar":@[@"phone"]};
    return extensionOnly(f,more)&&!extensionOnly(f,changed)&&!checkSort(src,decode(encode(dst)))&&
        [ownership(src,nil,@{@"Games":old})[@"Games"] isEqual:old]&&!ownership(src,src,nil)[@"Games"];
}
static NSString *directory(NSString *path){
    return join([[path stringByDeletingLastPathComponent] stringByDeletingLastPathComponent],@"RaMRange");
}
#include "Favorites.h"
#include "Restart.h"
static BOOL canUndo(NSString *p,id original,id current){
    if(mismatch(original,current))return NO;
    id receipt=decode([NSData dataWithContentsOfFile:join(directory(p),@"ReviewReceipt.plist")]);
    if(is(receipt,NSDictionary)&&[receipt[@"before"] isEqual:original]&&[receipt[@"after"] isEqual:current])return YES;
    return !checkSort(original,current);
}
static NSString *writeLayout(NSString *path,NSData *old,NSData *next,BOOL undo,BOOL *verified){
    if(!path||![path isEqual:locate(nil)]||getuid()!=501||![[[UIDevice currentDevice] systemVersion] hasPrefix:@"15."])return @"تعذر التحقق من مسار النظام أو حساب الجهاز.";
    id prior=decode(old),proposed=decode(next);
    NSString *reason=mismatch(prior,proposed);
    if(!reason&&!undo){
        NSString *base=directory(path);
        id saved=decode([NSData dataWithContentsOfFile:join(base,@"BeforeArrange.plist")]);
        NSDictionary *managed=ownership(prior,saved,decode([NSData dataWithContentsOfFile:join(base,@"Managed.plist")]));
        if(![pinPlan(prior,managed,arr(),arr(),favorites,NO) isEqual:proposed])return @"V12 • تغيّرت التصنيفات. أعد المعاينة.";
    }
    if(!reason&&undo&&!canUndo(path,proposed,prior))return @"تعذر تأكيد نسخة الاسترجاع.";
    if(reason)return reason;
    NSString *dir=directory(path);
    if(![fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:@{@"NSFilePosixPermissions":@0700} error:nil])return @"تعذر إنشاء مجلد النسخ.";
    NSString *file=join(dir,fmt(@"%.0f-%@.plist",[[NSDate date] timeIntervalSince1970],[[NSUUID UUID] UUIDString]));
    if(![old writeToFile:file options:1 error:nil]||![old isEqual:[NSData dataWithContentsOfFile:file]])return @"فشل التحقق من النسخة الاحتياطية. لم يتغير الترتيب.";
    if(![old isEqual:[NSData dataWithContentsOfFile:path]])return @"تغيّر الترتيب بعد المعاينة. أعد الفحص.";
    if(!undo){
        NSString *receiptPath=join(dir,@"ReviewReceipt.plist");
        NSData *receipt=encode(@{@"before":prior,@"after":proposed,@"favorites":favorites?:arr(),@"previousFavorites":savedPins(path,prior)});
        if(![receipt writeToFile:receiptPath options:1 error:nil]||![receipt isEqual:[NSData dataWithContentsOfFile:receiptPath]])return @"تعذر تثبيت سجل الاسترجاع.";
    }
    NSString *indexPath=join(dir,@"Managed.plist");
    NSString *marker=join(dir,@"BeforeArrange.plist");
    NSData *previous=[NSData dataWithContentsOfFile:marker];
    if(!undo&&(![old writeToFile:marker options:1 error:nil]||![old isEqual:[NSData dataWithContentsOfFile:marker]]))return @"تعذر تجهيز التراجع.";
    if(![old isEqual:[NSData dataWithContentsOfFile:path]]||![next writeToFile:path options:1 error:nil]){
        if(!undo&&previous)[previous writeToFile:marker options:1 error:nil];
        return @"تعذر تعديل الملف. أعد الفحص.";
    }
    if(![next isEqual:[NSData dataWithContentsOfFile:path]])return @"لم يثبت التعديل. تحقق من الشاشة.";
    @try{
        NSDictionary *owned=ownership(prior,decode(previous),decode([NSData dataWithContentsOfFile:indexPath]));
        NSMutableDictionary *index=dict(),*existing=dict();
        for(NSArray *row in prior[@"iconLists"])for(id x in row)if(folderTitle(x))existing[folderTitle(x)]=@1;
        for(NSArray *row in proposed[@"iconLists"])for(id x in row){
            NSString *name=folderTitle(x);
            if(name&&(owned[name]||(!undo&&!existing[name]))&&contents(x))index[name]=contents(x);
        }
        [encode(index) writeToFile:indexPath options:1 error:nil];
    }@catch(id ex){}
    if(undo){
        id receipt=decode([NSData dataWithContentsOfFile:join(dir,@"ReviewReceipt.plist")]);
        if(is(receipt,NSDictionary)&&[receipt[@"before"] isEqual:proposed]){
            favorites=receipt[@"previousFavorites"]?:arr();
            [encode(@{@"favorites":favorites}) writeToFile:join(dir,@"ReviewReceipt.plist") options:1 error:nil];
        }else favorites=arr();
    }
    *verified=YES;
    return @"تم حفظ الملف والتحقق منه. اختر Respring ثم افتح التطبيق لفحص ما تبقّى.";
}
// Single-window application. Avoid depending on UIKit superclass ivar offsets.
static NSString *status,*path;
static NSData *before,*after,*undoData;
static NSArray *rows;
static BOOL busy;
#include "PageUI.h"
@interface RRHomeController:UITableViewController
@end
@implementation RRHomeController
-(void)requestRespring{
    if(busy)return;
    busy=YES;status=@"جارٍ طلب إعادة تشغيل الواجهة…";[[self tableView] reloadData];
    dispatch_async(dispatch_get_global_queue(0,0),^{
        @autoreleasepool{
            NSString *result=restartInterface();
            dispatch_async(dispatch_get_main_queue(),^{busy=NO;status=result;[[self tableView] reloadData];});
        }
    });
}
-(void)pickerStatus{
    [self setTitle:fmt(@"الأولى • %lu / 20",[draft count])];
    [[self tableView] reloadData];
}
-(void)exitDetails{
    BOOL edited=mode==1&&![draft isEqual:favorites];
    if(mode==1)favorites=[draft copy];
    mode=0;
    [searchControl resignFirstResponder];searchControl=nil;
    [[self tableView] setTableHeaderView:nil];
    [[self navigationItem] setRightBarButtonItem:nil];[self setTitle:@"RaMRange"];
    if(edited){after=nil;[self refreshLayout];}
    else [[self tableView] reloadData];
}
-(void)openDetails:(I)kind{
    if(!before||busy)return;
    mode=kind;
    id button=[[NSClassFromString(@"UIBarButtonItem") alloc] initWithTitle:kind==1?@"معاينة":@"تم" style:2 target:self action:@selector(exitDetails)];
    [[self navigationItem] setRightBarButtonItem:button];
    if(kind==1){
        prepareCatalog(decode(before));draft=[favorites mutableCopy];
        CGRect b=[[self tableView] bounds];b.size.height=52;
        searchControl=[[NSClassFromString(@"UISearchBar") alloc] initWithFrame:b];
        [searchControl setPlaceholder:@"ابحث بالاسم أو المعرّف"];[searchControl setDelegate:self];
        [[self tableView] setTableHeaderView:searchControl];[[self tableView] setKeyboardDismissMode:1];
        [self pickerStatus];
    }else{
        overview=decode(after?:before)[@"iconLists"];
        [self setTitle:after?@"بعد الترتيب":@"الصفحات الحالية"];
        [[self tableView] reloadData];
    }
}
-(void)searchBarSearchButtonClicked:(id)bar{[bar resignFirstResponder];}
-(void)searchBar:(id)bar textDidChange:(NSString*)query{
    NSMutableArray *hits=arr();
    for(id bid in catalog)if(![query length]||[[appTitle(bid) lowercaseString] containsString:[query lowercaseString]]||[[bid lowercaseString] containsString:[query lowercaseString]])[hits addObject:bid];
    filtered=hits;[[self tableView] reloadData];
}
-(void)choose:(NSIndexPath*)idx{
    U row=[idx row];
    if([idx section]==0){
        if(row==0){for(id bid in suggested())if([draft count]<20&&![draft containsObject:bid])[draft addObject:bid];}
        else [draft removeAllObjects];
    }else{
        id bid=[idx section]==1?draft[row]:filtered[row];
        if([draft containsObject:bid])[draft removeObject:bid];
        else if([draft count]<20)[draft addObject:bid];
        else{
            UIAlertController *a=[UIAlertController alertControllerWithTitle:@"اكتملت الصفوف الخمسة" message:@"اضغط تطبيقًا محددًا لإزالته ثم اختر بديله." preferredStyle:1];
            [a addAction:[UIAlertAction actionWithTitle:@"تم" style:0 handler:nil]];
            [self presentViewController:a animated:YES completion:nil];return;
        }
    }
    [self pickerStatus];
}
-(void)viewDidLoad{
    [super viewDidLoad];[self setTitle:@"RaMRange"];
    status=@"اضغط هنا لمعاينة التطبيقات • 0.5.0";
    rows=arr();
    [self refreshLayout];
}
-(void)refreshLayout{
    if(busy)return;
    busy=YES;status=@"جارٍ فحص الشاشة…";rows=arr();before=nil;after=nil;undoData=nil;
    [[self tableView] reloadData];
    dispatch_async(dispatch_get_global_queue(0,0),^{
        @autoreleasepool{
            NSString *p=nil; NSData *raw=nil;
            id current=nil; NSMutableArray *preview=arr(),*summary=arr();
            NSString *message=@"تعذر تحديد ملف واحد لترتيب الشاشة. لم يتم تعديل أي شيء.";
            NSData *proposal=nil,*backup=nil;
            @try{
                NSMutableArray *report=arr();
                p=locate(report);
                NSError *readError=nil;
                raw=p?[NSData dataWithContentsOfFile:p options:0 error:&readError]:nil;
                if(!p)message=fmt(@"تعذر الوصول إلى الترتيب • حساب %u\n%@",getuid(),[report componentsJoinedByString:@"\n"]);
                else if(!raw)message=fmt(@"تعذرت قراءة %@\n%@ (%ld)",p,[readError localizedDescription],(long)[readError code]);
                current=decode(raw);
                if(valid(current)&&!pinFixture())message=@"V14 • فشل اختبار الصفحة الأولى";
                else if(valid(current)&&!mailFixture())message=@"V13 • فشل اختبار البريد. تم إيقاف الحفظ.";
                else if(valid(current)&&!verifyPlanner())message=@"V11 • تعذر التحقق من إلحاق التطبيقات";
                else if(valid(current)){
                    NSData *saved=[NSData dataWithContentsOfFile:join(directory(p),@"BeforeArrange.plist")];
                    NSDictionary *managed=ownership(current,decode(saved),decode([NSData dataWithContentsOfFile:join(directory(p),@"Managed.plist")]));
                    if(!favoritesLoaded){favorites=savedPins(p,current);favoritesLoaded=YES;}
                    displayNames=namesMap(dict());
                    id next=pinPlan(current,managed,preview,summary,favorites,NO);
                    message=[summary count]?[summary componentsJoinedByString:@"\n"]:@"تعذرت المعاينة.";
                    if(next&&![next isEqual:current]){
                        NSData *candidate=encode(next);
                        id restored=decode(candidate);
                        NSString *reason=mismatch(current,restored);
                        if(!reason&&![restored isEqual:next])reason=@"V10 • المعاينة تختلف عن الملف";
                        if(reason)message=fmt(@"%@\n%@",message,reason);
                        else {proposal=candidate;message=fmt(@"%@\nتم التحقق من الترتيب • %lu صفحات",message,[next[@"iconLists"] count]);}
                    }
                    if(!next)message=[summary firstObject]?:@"تعذر التحقق من محتويات الشاشة. أوقفنا الحفظ.";
                    if(saved&&![decode(saved) isEqual:current]&&canUndo(p,decode(saved),current))backup=saved;
                }else if(raw)message=fmt(@"قُرئ الملف لكن بنيته غير مدعومة • %lu بايت",(unsigned long)[raw length]);
            }@catch(id ex){message=@"تعذر تحليل الشاشة بأمان.";proposal=nil;}
            dispatch_async(dispatch_get_main_queue(),^{
                busy=NO;path=p;before=raw;after=proposal;undoData=backup;
                status=message;rows=preview;[[self tableView] reloadData];
            });
        }
    });
}
-(I)numberOfSectionsInTableView:(UITableView*)t{
    if(mode==1)return 3;
    if(mode==2)return [overview count];
    return [rows count]?2:1;
}
-(I)tableView:(UITableView*)t numberOfRowsInSection:(I)s{
    if(mode==1)return s==0?2:(s==1?[draft count]:[filtered count]);
    if(mode==2)return ([overview[s] count]+3)/4;
    return s?[rows count]:5;
}
-(double)tableView:(UITableView*)t heightForRowAtIndexPath:(NSIndexPath*)idx{return mode==2?68.0:-1.0;}
-(NSString*)tableView:(UITableView*)t titleForHeaderInSection:(I)s{
    if(mode==1)return (@[@"الاختيار حسب ترتيب الضغط",@"المفضلة • اضغط للإزالة",@"تطبيقات الشاشة ومجلداتها"])[s];
    if(mode==2)return fmt(@"صفحة %ld • %lu عنصرًا",s+1,[overview[s] count]);
    return s?@"المجلد المقترح • التطبيق ومصدره وسبب الاختيار":@"الشاشة الرئيسية";
}
-(NSString*)tableView:(UITableView*)t titleForFooterInSection:(I)s{
    if(mode==1)return s==0?@"اختر حتى 20 تطبيقًا. لتغيير مكان تطبيق، أزله ثم أعد اختياره. تفريغ الاختيارات يعيد الفرز العادي عند الحفظ.":nil;
    if(mode==2)return nil;
    return s?nil:@"تنتقل اختياراتك من مجلداتها إلى الصفحة الأولى. نرتّب باقي المجلدات في الصفحات التالية. لا يتغيّر الشريط السفلي.";
}
-(UITableViewCell*)tableView:(UITableView*)t cellForRowAtIndexPath:(NSIndexPath*)idx{
    if(mode==2)return gridRow([idx section],[idx row],t);
    UITableViewCell *c=[[UITableViewCell alloc] initWithStyle:3 reuseIdentifier:nil];
    U i=[idx row];BOOL detail=[idx section]!=0;
    if(mode==1){
        if(!detail){
            [[c textLabel] setText:i?@"تفريغ الاختيارات":@"إكمال باقتراحات يومية"];
            [[c textLabel] setTextColor:[UIColor systemBlueColor]];
        }else{
            id bid=[idx section]==1?draft[i]:filtered[i];
            BOOL chosen=[draft containsObject:bid];
            [[c textLabel] setText:chosen?fmt(@"%lu • %@",[draft indexOfObject:bid]+1,appTitle(bid)):appTitle(bid)];
            [[c detailTextLabel] setText:fmt(@"%@ • %@",origins[bid]?:@"",bid)];
            if(chosen)[c setAccessoryType:3];
        }
        return c;
    }
    NSArray *titles=@[@"فحص ومعاينة",@"اختيار تطبيقات الصفحة الأولى",@"نظرة على كل صفحة",@"حفظ الترتيب",@"استرجاع الترتيب السابق"];
    NSArray *sub=@[status?:@"",fmt(@"%lu من 20 • خمسة صفوف × أربعة",[favorites count]),after?@"معاينة الصفحات المقترحة":@"عرض ترتيب الشاشة الحالي",after?@"نسخة احتياطية قبل الحفظ":@"لا يوجد تغيير جاهز للحفظ",undoData?@"العودة لما قبل آخر ترتيب":@"لا توجد نسخة متوافقة"];
    [[c textLabel] setText:detail?rows[i][0]:titles[i]];
    [[c detailTextLabel] setText:detail?rows[i][1]:sub[i]];
    [[c detailTextLabel] setNumberOfLines:0];[[c textLabel] setNumberOfLines:0];
    [[c imageView] setImage:[UIImage systemImageNamed:detail?@"folder.fill":(@[@"arrow.clockwise",@"star.fill",@"square.grid.2x2",@"checkmark.circle.fill",@"arrow.uturn.backward.circle.fill"])[i]]];
    if(!detail&&(i<3||(i==3?after:undoData)))[[c textLabel] setTextColor:[UIColor systemBlueColor]];
    if(!detail&&(i==1||i==2))[c setAccessoryType:1];
    return c;
}
-(void)tableView:(UITableView*)t didSelectRowAtIndexPath:(NSIndexPath*)idx{
    [t deselectRowAtIndexPath:idx animated:YES];if(busy||mode==2)return;
    if(mode==1){[self choose:idx];return;}
    if([idx section])return;
    if([idx row]==1||[idx row]==2){[self openDetails:[idx row]];return;}
    if(![idx row]){[self refreshLayout];return;}
    BOOL undo=[idx row]==4;NSData *next=undo?undoData:after;if(!next)return;
    UIAlertController *a=[UIAlertController alertControllerWithTitle:undo?@"استرجاع الترتيب؟":@"اعتماد التصنيفات المعروضة؟" message:@"ستنتقل التطبيقات المختارة من مجلداتها إلى الصفحة الأولى. راجع المعاينة قبل المتابعة. سيُحفظ ترتيبك الحالي أولًا. قد يعيد النظام ضبط الشاشة أو يتجاهل التعديل. انتظر رسالة نجاح الحفظ قبل تنفيذ Respring." preferredStyle:1];
    [a addAction:[UIAlertAction actionWithTitle:@"إلغاء" style:1 handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:undo?@"استرجاع":@"حفظ وترتيب" style:0 handler:^(UIAlertAction *action){
        BOOL verified=NO;
        NSString *msg=writeLayout(path,before,next,undo,&verified);
        if(verified){
            before=next;after=nil;undoData=nil;rows=arr();status=msg;[[self tableView] reloadData];
        }else [self refreshLayout];
        UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"RaMRange" message:msg preferredStyle:1];
        if(verified){
            [alert addAction:[UIAlertAction actionWithTitle:@"Respring الآن" style:0 handler:^(UIAlertAction *a){
                [self requestRespring];
            }]];
        }
        [alert addAction:[UIAlertAction actionWithTitle:verified?@"لاحقًا":@"تم" style:1 handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
    }]];
    [self presentViewController:a animated:YES completion:nil];
}
@end
@interface RRAppDelegate:UIResponder<UIApplicationDelegate>
-(UIWindow*)window;
-(void)setWindow:(UIWindow*)value;
@end
static UIWindow *mainWindow;
@implementation RRAppDelegate
-(UIWindow*)window{return mainWindow;}
-(void)setWindow:(UIWindow*)value{mainWindow=value;}
-(BOOL)application:(UIApplication*)app didFinishLaunchingWithOptions:(NSDictionary*)opts{
    self.window=[[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
    UINavigationController *nav=[[UINavigationController alloc] initWithRootViewController:[[RRHomeController alloc] initWithStyle:2]];
    [[nav navigationBar] setPrefersLargeTitles:YES];[self.window setRootViewController:nav];[self.window makeKeyAndVisible];return YES;
}
@end
int main(int argc,char **argv){@autoreleasepool{return UIApplicationMain(argc,argv,nil,@"RRAppDelegate");}}
