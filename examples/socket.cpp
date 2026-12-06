#include <cstdio>
#include <sys/socket.h>
#include <unistd.h>

int main()
{
    // AF_INET: IPv4, SOCK_DGRAM: UDP, 0: varsayılan protokol
    int s = socket(AF_INET, SOCK_DGRAM, 0);
    if (s < 0) {
        perror("socket");
        return 1;
    }
    close(s);
}
