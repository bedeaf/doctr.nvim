#include <cstdio>
#include <fcntl.h>

int main()
{
    if (open("/boyle/bir/dosya/yok", O_RDONLY) < 0)
        perror("open");   // open: No such file or directory
}
