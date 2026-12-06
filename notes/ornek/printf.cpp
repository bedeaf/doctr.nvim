#include <cstdio>

int main()
{
    int fd = 3;
    unsigned char b = 0x0a;
    size_t n = 42;
    printf("fd=%d\n", fd);       // tamsayı
    printf("bayt=%02x\n", b);    // iki haneli onaltılık: 0a
    printf("boyut=%zu\n", n);    // size_t için %zu
    printf("ad=%s\n", "tap0");   // metin
}
