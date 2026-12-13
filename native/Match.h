// Multiset equality with an explicit value comparator. Each occurrence matches once.
static int rrEqualItems(unsigned long n, unsigned long m, void *left,void *right,int (*same)(void *,void *,unsigned long, unsigned long)) {
    if(n!=m)return 0;
    if(!n)return 1;
    unsigned char *used=calloc(m,1);
    if(!used)return 0;
    int ok=1;
    for(unsigned long i=0;i<n;i++){
        unsigned long j=0;
        for(;j<m;j++)if(!used[j]&&same(left,right,i,j)){used[j]=1;break;}
        if(j==m){ok=0;break;}
    }
    free(used);
    return ok;
}
static unsigned long rrAppendLimit(unsigned long current,unsigned long remaining){
    if(current>=36)return 0;
    unsigned long capacity=36-current;
    return remaining<capacity?remaining:capacity;
}
static unsigned long rrPageForFolder(unsigned long index){return 1+index/24;}
static int rrFitsHome(unsigned long favoritesCount,unsigned long folderCount){
    return favoritesCount>0 && favoritesCount<=20 && folderCount<=14*24;
}
