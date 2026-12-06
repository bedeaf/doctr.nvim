#include <cstdio>
#include <cstring>
#include <unistd.h>

int main()
{
    const char *msg = "merhaba\n";
    // 1 numaralı fd ekrandır (stdout).
    ssize_t n = write(1, msg, strlen(msg));
    if (n < 0)
        perror("write");
}
