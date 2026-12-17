#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

#define BUF_SIZE 64

char buffer[BUF_SIZE];
long long r8 = 0;

void compare(long long rax) {
    long long rcx = rax * rax;

    if (rax % 2 != 0) {
        r8 += rcx;
    } else {
        r8 -= rcx;
    }
}

int main() {
    ssize_t bytes_read = read(0, buffer, BUF_SIZE - 1);
    if (bytes_read <= 0) {
        return 0;
    }

    long long rcx = bytes_read;
    while (rcx > 0 && (buffer[rcx - 1] == '\n' || buffer[rcx - 1] == '\r')) {
        rcx--;
    }
    buffer[rcx] = '\0';

    if (rcx == 0) {
        return 0;
    }

    long long rbx = atoll(buffer);

    long long rax = 0;
    if (rbx >= 1) {
        do {
            rax++;
            compare(rax);
        } while (rax != rbx);
    }

    printf("%lld", r8);
    printf("\n");

    return 0;
}
