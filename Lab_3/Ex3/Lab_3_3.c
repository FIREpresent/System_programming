#include <stdio.h>
#include <stdlib.h>

int main(int argc, char *argv[]) {

    long long a = atof(argv[1]);
    long long b = atof(argv[2]);
    long long c = atof(argv[3]);

    printf("%lld\n", (((a - b) + c) * b));

    return 0;
}