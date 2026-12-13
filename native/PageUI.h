// Three views share a single layout snapshot. Only Save writes IconState.
static I mode; // 0 home, 1 picker, 2 page overview
static NSMutableArray *draft;
static NSArray *catalog,*filtered,*overview;
static NSDictionary *displayNames,*origins;
static id searchControl;
static NSString *appTitle(id bid){return displayNames[bid]?:bid;}
static void prepareCatalog(id state){
    NSMutableArray *all=arr();
    NSMutableDictionary *from=dict();
    for(id page in state[@"iconLists"])for(id x in page){
        NSArray *items=app(x)?@[x]:contents(x);
        for(NSString *bid in items){
            if(from[bid])continue;
            [all addObject:bid];from[bid]=folderTitle(x)?:@"الشاشة";
        }
    }
    origins=from;
    catalog=[all sortedArrayUsingComparator:^I(id a,id b){return [appTitle(a) localizedCaseInsensitiveCompare:appTitle(b)];}];
    filtered=catalog;
}
static NSArray *suggested(void){
    NSArray *list=@[@"net.whatsapp.WhatsApp",@"org.telegram.Telegram-iOS",@"com.apple.mobilemail",@"com.apple.mobilecal",
        @"com.apple.camera",@"com.apple.mobileslideshow",@"com.apple.mobilenotes",@"com.apple.mobiletimer",
        @"com.openai.chat",@"com.github.storm",@"com.apple.DocumentsApp",@"com.apple.Preferences",
        @"com.google.Maps",@"com.google.ios.youtube",@"com.burbn.instagram",@"com.atebits.Tweetie2",
        @"com.apple.AppStore",@"com.apple.shortcuts",@"com.apple.Passbook",@"com.abu00salman.ramrange"];
    NSMutableArray *res=arr();
    for(id bid in list)if([catalog containsObject:bid])[res addObject:bid];
    return res;
}
static NSString *pageLabel(id item){
    if(app(item))return appTitle(item);
    if(folder(item))return fmt(@"%@\n%lu",folderTitle(item)?:@"مجلد",[contents(item) count]);
    return @"عنصر خاص";
}
static UITableViewCell *gridRow(U s,U r,UITableView *t){
    UITableViewCell *cell=[[UITableViewCell alloc] initWithStyle:0 reuseIdentifier:nil];
    [cell setSelectionStyle:0];
    UIView *box=[cell contentView];
    CGRect b=[box bounds];
    id stack=[[NSClassFromString(@"UIStackView") alloc] initWithFrame:b];
    [stack setAutoresizingMask:18];[stack setDistribution:1];
    NSArray *page=overview[s];
    for(U j=0;j<4;j++){
        U index=4*r+j;
        UILabel *label=[UILabel new];[label setTextAlignment:1];[label setNumberOfLines:3];
        [label setFont:[NSClassFromString(@"UIFont") systemFontOfSize:12.0 weight:0.2]];
        if(index<[page count]){
            id item=page[index];[label setText:pageLabel(item)];
            [label setTextColor:folder(item)?[UIColor systemBlueColor]:[UIColor labelColor]];
        }
        [stack addArrangedSubview:label];
    }
    [box addSubview:stack];return cell;
}
