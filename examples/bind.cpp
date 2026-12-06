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
    addr.sin_port = htons(9000);                // port ağ sırasında yazılır
    addr.sin_addr.s_addr = htonl(INADDR_ANY);   // her adresten gelen kabul edilir
    if (bind(s, (sockaddr *)&addr, sizeof addr) < 0) {
        perror("bind");
        return 1;
    }
    close(s);
}
