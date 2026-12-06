#include <cstdio>
#include <cstdint>
#include <arpa/inet.h>

int main()
{
    uint16_t port = 8080;
    uint16_t net = htons(port);   // ağ bayt sırası (big endian)
    unsigned char *p = (unsigned char *)&net;
    printf("%02x %02x\n", p[0], p[1]);   // 1f 90
    printf("%u\n", ntohs(net));          // 8080, geri çevrildi
}
