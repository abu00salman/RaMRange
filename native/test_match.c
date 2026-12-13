#include <stdlib.h>
#include <assert.h>
#include <stdio.h>
#include "Match.h"
static int eq(void *a,void *b,unsigned long i,unsigned long j){
    return ((int*)a)[i]==((int*)b)[j];
}
int main(void){
    assert(rrAppendLimit(36,12)==0);assert(rrAppendLimit(35,2)==1);assert(rrAppendLimit(9,4)==4);
    for(int i=0;i<=36;i++)for(int n=0;n<=360;n++){int add=rrAppendLimit(i,n);assert(add<=n&&i+add<=36&&(i+add==36||add==n));}
    puts("Folder capacity checks passed.");
    int orig[404],sorted[404];
    for(int i=0;i<404;i++){orig[i]=i%389;sorted[403-i]=orig[i];}
    assert(rrEqualItems(404,404,orig,sorted,eq));
    assert(!rrEqualItems(404,403,orig,sorted,eq));
    sorted[0]=sorted[1];
    assert(!rrEqualItems(404,404,orig,sorted,eq));
    assert(rrEqualItems(0,0,orig,sorted,eq));
    puts("Native comparison passed: reorder, deletion, duplicate substitution, empty.");
}
