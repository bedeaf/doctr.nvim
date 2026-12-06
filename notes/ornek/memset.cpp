#include <cstdio>
#include <cstring>

int main()
{
    unsigned char buf[8];
    memset(buf, 0, sizeof buf);   // 8 baytın hepsi 0
    memset(buf, 0xff, 4);         // ilk 4 bayt 0xff
    for (int i = 0; i < 8; i++)
        printf("%02x ", buf[i]);  // ff ff ff ff 00 00 00 00
    printf("\n");
}
