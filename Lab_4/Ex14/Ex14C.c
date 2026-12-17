#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

#define BUF_SIZE 64

char buffer[BUF_SIZE];

void compare(long long rax) {
    long long square = rax * rax;
    long long mod = 10;

    while (rax >= mod) {
        mod *= 10;
    }

    if (square % mod == rax) {
        printf("%lld ", rax);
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

    printf("\n");

    return 0;
}
