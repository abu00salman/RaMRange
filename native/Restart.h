#include <spawn.h>
#include <sys/wait.h>
#include <unistd.h>
#include <crt_externs.h>
// Invoke the installed UIKitTools executable directly, never a shell.
static NSString *restartInterface(void){
    NSString *base=[[[[NSBundle mainBundle] bundlePath] stringByDeletingLastPathComponent] stringByDeletingLastPathComponent];
    int last=ENOENT;
    for(NSString *file in @[join(base,@"usr/bin/sbreload"),@"/usr/bin/sbreload",@"/var/jb/usr/bin/sbreload"]){
        const char *exe=[file fileSystemRepresentation];
        if(access(exe,X_OK)!=0){if(errno!=ENOENT)last=errno;continue;}
        char *args[]={(char *)exe,NULL};
        pid_t child=0;
        last=posix_spawn(&child,exe,NULL,NULL,args,*_NSGetEnviron());
        if(last)continue;
        int code=0;
        for(int i=0;i<45;i++){
            pid_t r=waitpid(child,&code,WNOHANG);
            if(r==child){
                if(!WIFEXITED(code)||WEXITSTATUS(code)!=0)
                    return fmt(@"تعذّر Respring • S%d. استخدم زر الجيلبريك.",WIFEXITED(code)?WEXITSTATUS(code):-1);
                break;
            }
            if(r<0&&errno!=EINTR)break;
            usleep(100000);
        }
        return @"تم تشغيل sbreload. إذا بقيت الواجهة كما هي، نفّذ Respring من الجيلبريك.";
    }
    // Older bootstraps may not expose the UIKitTools executable to the app.
    @try{
        dlopen("/System/Library/PrivateFrameworks/SpringBoardServices.framework/SpringBoardServices",RTLD_NOW);
        dlopen("/System/Library/PrivateFrameworks/FrontBoardServices.framework/FrontBoardServices",RTLD_NOW);
        id request=[NSClassFromString(@"SBSRelaunchAction") actionWithReason:@"respring" options:1 targetURL:nil];
        id service=[NSClassFromString(@"FBSSystemService") sharedService];
        if(request&&service){
            [service sendActions:[NSClassFromString(@"NSSet") setWithObject:request] withResult:nil];
            return fmt(@"sbreload • E%d. أُرسل الطلب البديل. إن بقي التطبيق مفتوحًا استخدم زر الجيلبريك.",last);
        }
    }@catch(id ex){}
    return fmt(@"لم يبدأ sbreload • E%d. استخدم زر الجيلبريك.",last);
}
