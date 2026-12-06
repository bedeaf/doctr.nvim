# ifreq

Bir ağ arayüzü (`tap0`, `wlan0` gibi) hakkında çekirdekle bilgi alıp vermeye yarayan yapı. `ioctl` çağrılarına adresi (`&ifr`) verilir.

## Alanlar

- `ifr_name`: Arayüzün adı. `IFNAMSIZ` (16) baytlık bir `char` dizisidir ve sondaki `'\0'` da bu 16 bayta dahildir.
- Geri kalan alanlar bir `union` içindedir. `union` içindeki alanlar aynı bellek alanını paylaşır, bu yüzden bir çağrıda yalnızca biri anlamlıdır:
  - `ifr_flags`: Seçenek bitleri (`short`). Örneğin `TUNSETIFF` için `IFF_TAP | IFF_NO_PI`.
  - `ifr_hwaddr`: Donanım (MAC) adresi. `SIOCGIFHWADDR` ile okunur.
  - `ifr_addr`: IP adresi. `SIOCGIFADDR` ile okunur.
  - `ifr_mtu`: En büyük paket boyu. `SIOCGIFMTU` ile okunur.
  - `ifr_ifindex`: Arayüzün numarası. `SIOCGIFINDEX` ile okunur.

## Dikkat

- Kullanmadan önce `memset(&ifr, 0, sizeof ifr)` ile sıfırla. İçinde çöp değer kalırsa çekirdek onu da okur.
- Adı kopyalarken en fazla `IFNAMSIZ - 1` karakter yaz, böylece sona `'\0'` sığar.
- C'de `struct ifreq ifr;` yazman gerekir, C++'ta `ifreq ifr;` yeterlidir.
- Başlık: `#include <net/if.h>`. Ayrıntı: `man 7 netdevice` (İngilizce).
