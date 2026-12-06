#include <cstdio>
#include <fcntl.h>
#include <unistd.h>

int main()
{
    int fd = open("not.txt", O_RDONLY);
    if (fd < 0) { perror("open"); return 1; }

    // dosyayla iş bitince numara sisteme geri verilir
    if (close(fd) < 0)
        perror("close");
}
