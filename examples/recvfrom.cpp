#include <cstdio>
#include <cstring>
#include <arpa/inet.h>
#include <netinet/in.h>
#include <sys/socket.h>
#include <unistd.h>

int main()
{
    int s = socket(AF_INET, SOCK_DGRAM, 0);
    sockaddr_in addr;
    memset(&addr, 0, sizeof addr);
    addr.sin_family = AF_INET;
    addr.sin_port = htons(9000);
    addr.sin_addr.s_addr = htonl(INADDR_ANY);
    bind(s, (sockaddr *)&addr, sizeof addr);

    char buf[1500];
    sockaddr_in from;
    socklen_t len = sizeof from;   // önce yapının boyu, dönüşte dolan kısım
    ssize_t n = recvfrom(s, buf, sizeof buf, 0, (sockaddr *)&from, &len);
    if (n < 0) { perror("recvfrom"); return 1; }
    printf("%zd bayt geldi, gönderen port %u\n", n, ntohs(from.sin_port));
    close(s);
}
