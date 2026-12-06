#include <cstdio>
#include <fcntl.h>
#include <unistd.h>

int main()
{
    int fd = open("not.txt", O_RDONLY);
    if (fd < 0) { perror("open"); return 1; }

    char buf[256];
    ssize_t n = read(fd, buf, sizeof buf);   // en fazla 256 bayt okunur
    if (n < 0) { perror("read"); return 1; }
    if (n == 0)
        printf("dosya boş\n");               // 0, dosyanın sonu demek
    else
        printf("%zd bayt okundu\n", n);
    close(fd);
}
