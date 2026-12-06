#include <cstdio>
#include <sys/ioctl.h>
#include <unistd.h>

int main()
{
    winsize ws;   // çekirdek sonucu bu yapıya yazar
    if (ioctl(STDOUT_FILENO, TIOCGWINSZ, &ws) < 0) {
        perror("ioctl");
        return 1;
    }
    printf("terminal: %d satır, %d sütun\n", ws.ws_row, ws.ws_col);
}
