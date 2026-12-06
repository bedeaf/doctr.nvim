#include <cstdio>
#include <cstring>

int main()
{
    unsigned char src[6] = {0xde, 0xad, 0xbe, 0xef, 0x00, 0x01};
    unsigned char dst[6];
    memcpy(dst, src, sizeof dst);            // 6 bayt src'den dst'ye
    printf("%02x %02x\n", dst[0], dst[5]);   // de 01
}
