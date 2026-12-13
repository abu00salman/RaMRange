// Minimal arm64 declarations for cross-building without an Apple SDK.
typedef unsigned long U; typedef long I; typedef _Bool BOOL;
typedef struct{struct{double x,y;} origin; struct{double width,height;} size;} CGRect;
#define nil ((id)0)
#define YES 1
#define NO 0
@class NSString, NSArray, NSDictionary, NSData, NSError, NSIndexPath, UIColor, UIImage;
@protocol UIApplicationDelegate @end
__attribute__((objc_root_class)) @interface NSObject { Class isa; }
+(id)alloc; +(instancetype)new; +(Class)class; -(id)init; -(BOOL)isKindOfClass:(Class)c; -(BOOL)isEqual:(id)o; -(id)mutableCopy; -(id)copy; -(id)description;
-(U)countByEnumeratingWithState:(void*)s objects:(id __unsafe_unretained*)o count:(U)c;
@end
@interface NSString:NSObject
-(const char*)fileSystemRepresentation;
+(instancetype)stringWithFormat:(NSString*)s,...;
-(U)length; -(id)lowercaseString; -(id)lastPathComponent; -(id)stringByDeletingLastPathComponent;
-(id)stringByAppendingPathComponent:(id)c; -(id)componentsSeparatedByString:(id)s;
-(BOOL)containsString:(id)s; -(BOOL)hasPrefix:(id)s; -(id)stringByReplacingOccurrencesOfString:(id)a withString:(id)b;
-(I)compare:(id)s; -(I)integerValue;
@end
@interface NSArray:NSObject
-(BOOL)containsObject:(id)obj;
+(instancetype)arrayWithContentsOfFile:(id)p;
+(instancetype)arrayWithObjects:(const id[])o count:(U)n; -(U)count; -(id)objectAtIndexedSubscript:(U)i; -(id)lastObject;
-(id)componentsJoinedByString:(id)s; -(id)sortedArrayUsingSelector:(SEL)s; -(id)firstObject;
@end
@interface NSMutableArray:NSArray
-(void)removeLastObject;
-(void)addObject:(id)o; -(void)addObjectsFromArray:(id)o; -(void)removeAllObjects; -(void)setObject:(id)o atIndexedSubscript:(U)i;
@end
@interface NSDictionary:NSObject
+(instancetype)dictionaryWithObjects:(const id[])o forKeys:(const id[])k count:(U)n;
+(instancetype)dictionaryWithContentsOfFile:(id)s;
-(id)objectForKeyedSubscript:(id)k; -(id)allKeys;
@end
@interface NSMutableDictionary:NSDictionary
-(void)setObject:(id)o forKeyedSubscript:(id)k; -(void)removeObjectForKey:(id)k;
@end
@interface NSNumber:NSObject
+(id)numberWithUnsignedLong:(U)n; +(id)numberWithInt:(int)n; -(I)integerValue; -(U)unsignedLongValue;
@end
@interface NSError:NSObject
-(NSString*)localizedDescription; -(I)code;
@end
@interface NSData:NSObject
+(instancetype)dataWithContentsOfFile:(id)p options:(U)o error:(NSError**)e; -(U)length;
+(id)dataWithContentsOfFile:(id)p; -(BOOL)writeToFile:(id)p options:(U)o error:(NSError**)e;
@end
@interface NSPropertyListSerialization:NSObject
+(id)propertyListWithData:(id)d options:(U)o format:(U*)f error:(NSError**)e;
+(id)dataWithPropertyList:(id)p format:(U)f options:(U)o error:(NSError**)e;
@end
@interface NSFileManager:NSObject
+(instancetype)defaultManager; -(id)attributesOfItemAtPath:(id)p error:(NSError**)e;
-(BOOL)createDirectoryAtPath:(id)p withIntermediateDirectories:(BOOL)b attributes:(id)a error:(NSError**)e;
-(BOOL)isWritableFileAtPath:(id)p; -(id)contentsOfDirectoryAtPath:(id)p error:(NSError**)e;
@end
@interface NSBundle:NSObject
+(instancetype)mainBundle; -(id)pathForResource:(id)r ofType:(id)t;
@end
@interface NSUUID:NSObject
+(instancetype)UUID; -(id)UUIDString;
@end
@interface NSDate:NSObject
+(instancetype)date; -(double)timeIntervalSince1970;
@end
@interface NSIndexPath:NSObject
-(I)section; -(I)row;
@end
@interface UIResponder:NSObject @end
@interface UIView:UIResponder @end
@interface UILabel:UIView
-(void)setText:(id)t; -(void)setNumberOfLines:(I)n; -(void)setTextColor:(id)c;
@end
@interface UIImageView:UIView
-(void)setImage:(id)i;
@end
@interface UIImage:NSObject
+(id)systemImageNamed:(id)s;
@end
@interface UIColor:NSObject
+(id)systemBlueColor; +(id)systemOrangeColor; +(id)labelColor;
@end
@interface UIViewController:UIResponder
-(void)setTitle:(id)t; -(void)viewDidLoad; -(void)presentViewController:(id)v animated:(BOOL)b completion:(void(^)(void))h;
@end
@interface UITableView:UIView
-(void)reloadData; -(void)deselectRowAtIndexPath:(id)p animated:(BOOL)b;
@end
@interface UITableViewController:UIViewController
-(instancetype)initWithStyle:(I)s; -(UITableView*)tableView;
@end
@interface UITableViewCell:UIView
-(instancetype)initWithStyle:(I)s reuseIdentifier:(id)i; -(UILabel*)textLabel; -(UILabel*)detailTextLabel; -(UIImageView*)imageView; -(void)setAccessoryType:(I)t;
@end
@interface UIAlertController:UIViewController
+(instancetype)alertControllerWithTitle:(id)t message:(id)m preferredStyle:(I)s;
-(void)addAction:(id)a;
@end
@interface UIAlertAction:NSObject
+(id)actionWithTitle:(id)t style:(I)s handler:(void(^)(UIAlertAction*))h;
@end
@interface UINavigationBar:UIView
-(void)setPrefersLargeTitles:(BOOL)b;
@end
@interface UINavigationController:UIViewController
-(instancetype)initWithRootViewController:(id)v; -(UINavigationBar*)navigationBar;
@end
@interface UIWindow:UIView
-(instancetype)initWithFrame:(CGRect)r; -(void)setRootViewController:(id)v; -(void)makeKeyAndVisible;
@end
@interface UIScreen:NSObject
+(instancetype)mainScreen; -(CGRect)bounds;
@end
@interface UIApplication:UIResponder @end
@interface UIDevice:NSObject
+(instancetype)currentDevice; -(NSString*)systemVersion;
@end
extern int UIApplicationMain(int,char**,NSString*,NSString*);
extern Class NSClassFromString(NSString*);
typedef void *dispatch_queue_t;
extern dispatch_queue_t dispatch_get_global_queue(long,unsigned long);
extern void dispatch_async(dispatch_queue_t,void(^)(void));
extern char _dispatch_main_q;
#define dispatch_get_main_queue() (&_dispatch_main_q)
@interface NSObject (RRControls)
-(id)navigationItem;
-(void)setRightBarButtonItem:(id)b;
-(instancetype)initWithTitle:(NSString*)s style:(I)style target:(id)t action:(SEL)sel;
-(instancetype)initWithFrame:(CGRect)rect;
-(void)setTableHeaderView:(id)v;
-(void)setDelegate:(id)d;
-(void)setPlaceholder:(id)p;
-(void)setTextAlignment:(I)a;
-(void)setFont:(id)f;
+(id)systemFontOfSize:(double)size weight:(double)weight;
-(void)setAutoresizingMask:(U)m;
-(void)setDistribution:(I)i;
-(void)addArrangedSubview:(id)v;
-(void)addSubview:(id)v;
-(UIView*)contentView;
-(CGRect)bounds;
-(void)setSelectionStyle:(I)s;
-(void)removeObject:(id)o;
-(U)indexOfObject:(id)o;
-(NSArray*)sortedArrayUsingComparator:(I(^)(id,id))c;
-(I)localizedCaseInsensitiveCompare:(NSString*)s;
-(NSString*)bundlePath;
-(void)setAccessoryType:(I)t;
-(void)setKeyboardDismissMode:(I)m;
-(BOOL)resignFirstResponder;
@end
