#include <cstdio>
#include <cstring>

int main()
{
    const char *s = "tap0";
    size_t n = strlen(s);   // sondaki '\0' sayılmaz, sonuç 4
    printf("%zu\n", n);
}
