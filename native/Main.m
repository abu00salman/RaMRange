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
@interface NSObject (RRMetadata)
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
static NSString *checkSort(id original,id sorted){
    NSString *reason=mismatch(original,sorted);
    if(reason)return reason;
    NSArray *src=original[@"iconLists"],*dst=sorted[@"iconLists"];
    for(U i=0;i<[src count];i++){
        NSArray *page=src[i];
        if(special(page)&&(i>=[dst count]||![page isEqual:dst[i]]))return @"V7 • تغيّرت صفحة محمية";
        U cursor=0;
        for(id x in page)if(folder(x)){
            if(i>=[dst count])return @"V8 • صفحة مجلد مفقودة";
            NSArray *row=dst[i];
            while(cursor<[row count]&&![x isEqual:row[cursor]])cursor++;
            if(cursor==[row count])return @"V9 • تغيّر مجلد سابق";
            cursor++;
        }
    }
    return nil;
}
static NSString *clean(NSString *s){
    s=[s lowercaseString];
    for(NSString *x in @[@" ",@"-",@"_",@"."])s=[s stringByReplacingOccurrencesOfString:x withString:@""];
    return s;
}
static NSString *classify(NSString *bid,NSString *name,NSArray *rules){
    NSString *n=clean(name),*tail=clean([[bid componentsSeparatedByString:@"."] lastObject]);
    if([[bid lowercaseString] containsString:@".gov.sa."]||[[bid lowercaseString] hasPrefix:@"sa.gov."])return @"Government";
    for(NSArray *rule in rules)for(NSString *key in rule[1]){
        if([n isEqual:key]||[tail isEqual:key]||([key length]>=5&&([n containsString:key]||[tail containsString:key])))return rule[0];
    }
    return @"Others";
}
static NSDictionary *namesMap(void){
    NSMutableDictionary *map=dict();
    @try{
        Class cls=NSClassFromString(@"LSApplicationWorkspace");
        if(cls)for(id proxy in [[cls defaultWorkspace] allApplications]){
            NSString *bid=[proxy bundleIdentifier],*name=[proxy localizedName];
            if(bid&&name)map[bid]=name;
        }
    }@catch(id err){}
    return map;
}
static id plan(id state,NSMutableArray *rows,NSMutableArray *stats){
    NSArray *rules=[NSArray arrayWithContentsOfFile:[[NSBundle mainBundle] pathForResource:@"Rules" ofType:@"plist"]];
    if(![rules count])return nil;
    NSDictionary *names=namesMap();
    NSMutableArray *pages=arr(),*slots=arr(),*categories=arr();
    NSMutableDictionary *groups=dict(),*used=dict();
    id hole=[NSObject new]; U kept=0,locked=0,total=0;
    for(NSArray *page in state[@"iconLists"]){
        BOOL frozen=special(page);
        if(frozen)locked++;
        NSMutableArray *dest=arr();[pages addObject:dest];
        for(id x in page){
            if(folder(x)){
                kept++;
                NSString *label=x[@"displayName"]?:x[@"defaultDisplayName"];
                if(is(label,NSString))used[[label lowercaseString]]=@1;
            }
            if(frozen||!app(x)){[dest addObject:x];continue;}
            NSString *cat=classify(x,names[x]?:x,rules);
            if(!groups[cat]){groups[cat]=arr();[categories addObject:cat];}
            [groups[cat] addObject:x];total++;
            [slots addObject:@[dest,@([dest count])]];[dest addObject:hole];
        }
    }
    U pos=0;
    for(NSString *cat in [categories sortedArrayUsingSelector:@selector(compare:)]){
        NSArray *items=groups[cat];U number=1;
        for(U i=0;i<[items count];){
            NSString *title=cat;
            while(used[[title lowercaseString]])title=fmt(@"%@ %lu",cat,++number);
            used[[title lowercaseString]]=@1;
            NSMutableArray *inner=arr(),*labels=arr();
            U take=[items count]-i;if(take>36)take=take==37?35:36;
            for(U j=0;j<take;j++){
                if(j%9==0)[inner addObject:arr()];
                NSString *bid=items[i++];[[inner lastObject] addObject:bid];[labels addObject:names[bid]?:bid];
            }
            NSArray *slot=slots[pos++];NSMutableArray *target=slot[0];
            target[[slot[1] unsignedLongValue]]=@{@"listType":@"folder",@"displayName":title,@"iconLists":inner};
            [rows addObject:@[title,[labels componentsJoinedByString:@"  ·  "]]];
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
    [stats addObject:fmt(@"%lu تطبيقًا خارج المجلدات • %lu مجلدًا محفوظًا\n%lu صفحة محمية بالكامل • %lu صفحة أصلية",total,kept,locked,[state[@"iconLists"] count])];
    return result;
}
static NSString *directory(NSString *path){
    return join([[path stringByDeletingLastPathComponent] stringByDeletingLastPathComponent],@"RaMRange");
}
static NSString *writeLayout(NSString *path,NSData *old,NSData *next,BOOL undo){
    if(!path||![path isEqual:locate(nil)]||getuid()!=501||![[[UIDevice currentDevice] systemVersion] hasPrefix:@"15."])return @"تعذر التحقق من مسار النظام أو حساب الجهاز.";
    id prior=decode(old),proposed=decode(next);
    NSString *reason=undo?checkSort(proposed,prior):checkSort(prior,proposed);
    if(reason)return reason;
    NSString *dir=directory(path);
    if(![fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:@{@"NSFilePosixPermissions":@0700} error:nil])return @"تعذر إنشاء مجلد النسخ.";
    NSString *file=join(dir,fmt(@"%.0f-%@.plist",[[NSDate date] timeIntervalSince1970],[[NSUUID UUID] UUIDString]));
    if(![old writeToFile:file options:1 error:nil]||![old isEqual:[NSData dataWithContentsOfFile:file]])return @"فشل التحقق من النسخة الاحتياطية. لم يتغير الترتيب.";
    if(![old isEqual:[NSData dataWithContentsOfFile:path]])return @"تغيّر الترتيب بعد المعاينة. أعد الفحص.";
    NSString *marker=join(dir,@"BeforeArrange.plist");
    NSData *previous=[NSData dataWithContentsOfFile:marker];
    if(!undo&&(![old writeToFile:marker options:1 error:nil]||![old isEqual:[NSData dataWithContentsOfFile:marker]]))return @"تعذر تجهيز التراجع.";
    if(![old isEqual:[NSData dataWithContentsOfFile:path]]||![next writeToFile:path options:1 error:nil]){
        if(!undo&&previous)[previous writeToFile:marker options:1 error:nil];
        return @"تعذر تعديل الملف. أعد الفحص.";
    }
    if(![next isEqual:[NSData dataWithContentsOfFile:path]])return @"لم يثبت التعديل. تحقق من الشاشة.";
    return @"تم حفظ الملف والتحقق منه. نفّذ Respring الآن ثم افحص الشاشة.";
}
// Single-window application. Avoid depending on UIKit superclass ivar offsets.
static NSString *status,*path;
static NSData *before,*after,*undoData;
static NSArray *rows;
static BOOL busy;
@interface RRHomeController:UITableViewController
@end
@implementation RRHomeController
-(void)viewDidLoad{
    [super viewDidLoad];[self setTitle:@"RaMRange"];
    status=@"اضغط هنا لمعاينة التطبيقات • 0.3.3";
    rows=arr();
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
                if(valid(current)){
                    id next=plan(current,preview,summary);
                    message=[summary firstObject]?:@"تعذرت المعاينة.";
                    if(next&&[preview count]&&![next isEqual:current]){
                        NSData *candidate=encode(next);
                        id restored=decode(candidate);
                        NSString *reason=checkSort(current,restored);
                        if(!reason&&![restored isEqual:next])reason=@"V10 • المعاينة تختلف عن الملف";
                        if(reason)message=fmt(@"%@\n%@",message,reason);
                        else {proposal=candidate;message=fmt(@"%@\nتم التحقق من ملف الترتيب • %lu مجلدًا جديدًا",message,[preview count]);}
                    }
                    if(!next)message=@"تعذر التحقق من محتويات الشاشة. أوقفنا الحفظ.";
                    NSData *saved=[NSData dataWithContentsOfFile:join(directory(p),@"BeforeArrange.plist")];
                    if(saved&&![decode(saved) isEqual:current]&&!checkSort(decode(saved),current))backup=saved;
                }else if(raw)message=fmt(@"قُرئ الملف لكن بنيته غير مدعومة • %lu بايت",(unsigned long)[raw length]);
            }@catch(id ex){message=@"تعذر تحليل الشاشة بأمان.";proposal=nil;}
            dispatch_async(dispatch_get_main_queue(),^{
                busy=NO;path=p;before=raw;after=proposal;undoData=backup;
                status=message;rows=preview;[[self tableView] reloadData];
            });
        }
    });
}
-(I)numberOfSectionsInTableView:(UITableView*)t{return [rows count]?2:1;}
-(I)tableView:(UITableView*)t numberOfRowsInSection:(I)s{return s?[rows count]:3;}
-(NSString*)tableView:(UITableView*)t titleForHeaderInSection:(I)s{return s?@"المجلدات الجديدة":@"الشاشة الرئيسية";}
-(NSString*)tableView:(UITableView*)t titleForFooterInSection:(I)s{
    return s?nil:@"تبقى المجلدات الحالية بمحتوياتها. قد تتغيّر أماكنها عند سد الفراغات. تبقى صفحات الويدجت والعناصر الخاصة دون فرز. لا يتغير الـ Dock.";
}
-(UITableViewCell*)tableView:(UITableView*)t cellForRowAtIndexPath:(NSIndexPath*)idx{
    UITableViewCell *c=[[UITableViewCell alloc] initWithStyle:3 reuseIdentifier:nil];
    U i=[idx row];BOOL detail=[idx section]!=0;
    NSArray *titles=@[@"فحص ومعاينة",@"ترتيب التطبيقات",@"استرجاع الترتيب السابق"];
    NSArray *sub=@[status?:@"",after?@"نسخة احتياطية تلقائية قبل الحفظ":@"لا يوجد ترتيب جاهز للحفظ",undoData?@"العودة لما قبل آخر ترتيب":@"لا توجد نسخة متوافقة من الواجهة"];
    [[c textLabel] setText:detail?rows[i][0]:titles[i]];
    [[c detailTextLabel] setText:detail?rows[i][1]:sub[i]];
    [[c detailTextLabel] setNumberOfLines:0];
    [[c textLabel] setNumberOfLines:0];
    [[c imageView] setImage:[UIImage systemImageNamed:detail?@"folder.fill":(@[@"arrow.clockwise",@"square.grid.2x2.fill",@"arrow.uturn.backward.circle.fill"])[i]]];
    if(!detail&&(!i||(i==1?after:undoData)))[[c textLabel] setTextColor:[UIColor systemBlueColor]];
    return c;
}
-(void)tableView:(UITableView*)t didSelectRowAtIndexPath:(NSIndexPath*)idx{
    [t deselectRowAtIndexPath:idx animated:YES];if(busy||[idx section])return;
    if(![idx row]){[self refreshLayout];return;}
    BOOL undo=[idx row]==2;NSData *next=undo?undoData:after;if(!next)return;
    UIAlertController *a=[UIAlertController alertControllerWithTitle:undo?@"استرجاع الترتيب؟":@"حفظ الترتيب الجديد؟" message:@"نسخة تجريبية. سيُحفظ ترتيبك الحالي أولًا. قد يعيد النظام ضبط الشاشة أو يتجاهل التعديل. انتظر رسالة نجاح الحفظ قبل تنفيذ Respring." preferredStyle:1];
    [a addAction:[UIAlertAction actionWithTitle:@"إلغاء" style:1 handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:undo?@"استرجاع":@"حفظ وترتيب" style:0 handler:^(UIAlertAction *action){
        NSString *msg=writeLayout(path,before,next,undo);
        [self refreshLayout];
        UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"RaMRange" message:msg preferredStyle:1];
        [alert addAction:[UIAlertAction actionWithTitle:@"تم" style:0 handler:nil]];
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
