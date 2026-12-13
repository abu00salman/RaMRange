#include <stdlib.h>
#include <assert.h>
#include <stdio.h>
#include "Match.h"
static int eq(void *a,void *b,unsigned long i,unsigned long j){
    return ((int*)a)[i]==((int*)b)[j];
}
int main(void){
    int orig[404],sorted[404];
    for(int i=0;i<404;i++){orig[i]=i%389;sorted[403-i]=orig[i];}
    assert(rrEqualItems(404,404,orig,sorted,eq));
    assert(!rrEqualItems(404,403,orig,sorted,eq));
    sorted[0]=sorted[1];
    assert(!rrEqualItems(404,404,orig,sorted,eq));
    assert(rrEqualItems(0,0,orig,sorted,eq));
    puts("Native comparison passed: reorder, deletion, duplicate substitution, empty.");
}
