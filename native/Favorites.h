// A selection is ordered. Remove each chosen occurrence exactly once, then
// let the normal category planner handle the remaining apps and folders.
static NSArray *favorites;
static BOOL favoritesLoaded;
static NSArray *savedPins(NSString *p,id state){
    if(!valid(state))return arr();
    id rec=decode([NSData dataWithContentsOfFile:join(directory(p),@"ReviewReceipt.plist")]);
    if(!is(rec,NSDictionary))return arr();
    NSArray *pins=rec[@"favorites"],*home=state[@"iconLists"][0];
    if(!is(pins,NSArray)||[pins count]>20)return arr();
    NSMutableArray *result=arr();
    for(id bid in home)if(app(bid)&&[pins containsObject:bid]&&![result containsObject:bid])[result addObject:bid];
    return result;
}
static id pinPlan(id state,NSDictionary *managed,NSMutableArray *updates,NSMutableArray *stats,NSArray *selected,BOOL fixture){
    if(![selected count])return buildPlan(state,managed,updates,stats,fixture);
    if([selected count]>20||!valid(state))return nil;
    NSMutableArray *todo=[selected mutableCopy],*work=arr();
    NSMutableDictionary *owned=[managed mutableCopy];
    for(id page in state[@"iconLists"]){
        if(special(page)){[stats addObject:@"توجد صفحة بعناصر خاصة. أوقفنا تغيير مواقع الصفحات."];return nil;}
        NSMutableArray *row=arr();
        for(id x in page){
            if(app(x)&&[todo containsObject:x]){[todo removeObject:x];continue;}
            if(!folder(x)){[row addObject:x];continue;}
            NSArray *old=contents(x);
            NSMutableArray *rest=arr();
            for(id bid in old){
                if([todo containsObject:bid])[todo removeObject:bid];
                else [rest addObject:bid];
            }
            if([old count]==[rest count]){[row addObject:x];continue;}
            NSString *title=folderTitle(x);
            if(title&&[old isEqual:owned[title]])owned[title]=rest;
            if([rest count]){
                NSMutableDictionary *changed=[x mutableCopy];changed[@"iconLists"]=pack(rest);
                [row addObject:changed];
            }
        }
        if([row count])[work addObject:row];
    }
    if([todo count]){[stats addObject:@"تغيّرت التطبيقات. راجع اختيار الصفحة الأولى."];return nil;}
    if(![work count])[work addObject:arr()];
    NSMutableDictionary *trim=[state mutableCopy];trim[@"iconLists"]=work;
    NSMutableArray *summary=arr();
    id categorized=buildPlan(trim,owned,updates,summary,fixture);
    if(!categorized)return nil;
    NSMutableArray *out=arr(),*tail=nil;[out addObject:[selected copy]];
    U folders=0;
    for(id page in categorized[@"iconLists"])for(id item in page){
        if(!folder(item))return nil;
        if(rrPageForFolder(folders)==[out count]){tail=arr();[out addObject:tail];}
        [tail addObject:item];folders++;
    }
    NSMutableDictionary *proposed=[state mutableCopy];proposed[@"iconLists"]=out;
    if(!rrFitsHome([selected count],folders)||[out count]>15||mismatch(state,proposed))return nil;
    [stats addObject:fmt(@"%lu من 20 في الأولى • %lu مجلدًا • %lu صفحات",[selected count],folders,[out count])];
    if([summary count]>1)[stats addObject:[summary lastObject]];
    return proposed;
}
static BOOL pinFixture(void){
    NSMutableArray *chips=arr(),*pages=arr(),*ids=arr();
    for(U i=0;i<20;i++)[ids addObject:fmt(@"test.pin.%lu",i)];
    [ids addObject:@"test.keep"];
    [chips addObject:@{@"listType":@"folder",@"displayName":@"Personal",@"iconLists":pack(ids)}];
    [pages addObject:chips];
    for(U i=0;i<51;i++){
        if([chips count]==24){chips=arr();[pages addObject:chips];}
        [chips addObject:@{@"listType":@"folder",@"displayName":fmt(@"Folder %lu",i),@"iconLists":@[@[fmt(@"test.extra.%lu",i)]]}];
    }
    id src=@{@"buttonBar":@[@"phone"],@"iconLists":pages};
    NSMutableArray *pins=[ids mutableCopy];[pins removeLastObject];
    id next=pinPlan(src,dict(),arr(),arr(),pins,YES);
    NSArray *out=next[@"iconLists"];
    return [out count]==4&&[out[0] isEqual:pins]&&[out[1] count]==24&&[out[2] count]==24&&[out[3] count]==4&&[contents(out[1][0]) isEqual:@[@"test.keep"]]&&!mismatch(src,decode(encode(next)));
}
