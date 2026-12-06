#include <cstdio>
#include <cstring>
#include <arpa/inet.h>
#include <netinet/in.h>
#include <sys/socket.h>
#include <unistd.h>

int main()
{
    int s = socket(AF_INET, SOCK_DGRAM, 0);
    sockaddr_in to;
    memset(&to, 0, sizeof to);
    to.sin_family = AF_INET;
    to.sin_port = htons(9000);
    inet_pton(AF_INET, "127.0.0.1", &to.sin_addr);

    const char *msg = "merhaba";
    ssize_t n = sendto(s, msg, strlen(msg), 0, (sockaddr *)&to, sizeof to);
    if (n < 0)
        perror("sendto");
    close(s);
}
