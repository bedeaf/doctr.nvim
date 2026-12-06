#include <cstdio>
#include <fcntl.h>
#include <unistd.h>

int main()
{
    // Okuma ve yazma için açılır, dosya yoksa 0644 izniyle oluşturulur.
    int fd = open("kayit.txt", O_RDWR | O_CREAT, 0644);
    if (fd < 0) {
        perror("open");
        return 1;
    }
    close(fd);
}
