#include <cstdio>
#include <cstring>

int main()
{
    char name[8];
    memset(name, 0, sizeof name);
    // En fazla 7 karakter kopyalanır, son bayt '\0' olarak kalır.
    strncpy(name, "uzun-bir-isim", sizeof name - 1);
    printf("%s\n", name);   // uzun-bi
}
