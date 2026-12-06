#include <cstdio>
#include <fcntl.h>
#include <unistd.h>

int main()
{
    // Dosya yalnızca okumak için açılıyor, dönen sayı dosya tanımlayıcısı (fd).
    int fd = open("not.txt", O_RDONLY);
    if (fd < 0) {
        perror("open");   // ör. "open: No such file or directory"
        return 1;
    }
    close(fd);
}
