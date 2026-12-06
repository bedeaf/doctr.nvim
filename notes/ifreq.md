# ifreq

Bir ağ arayüzü (`tap0`, `wlan0` gibi) hakkında çekirdekle bilgi alıp vermeye yarayan yapıdır. `ioctl` çağrılarına adresi (`&ifr`) verilir.

## Alanlar

- `ifr_name`: Arayüzün adı. `IFNAMSIZ` (16) baytlık bir `char` dizisidir ve sondaki `'\0'` bu 16 bayta dahildir.
- Geri kalan alanlar bir `union` içinde durur. `union` içindeki alanlar aynı bellek alanını paylaştığı için bir çağrıda yalnızca biri anlamlıdır.

| Alan | Anlamı | Okuyan çağrı |
|---|---|---|
| `ifr_flags` | seçenek bitleri (`short`), ör. `IFF_TAP \| IFF_NO_PI` | `TUNSETIFF` |
| `ifr_hwaddr` | donanım (MAC) adresi | `SIOCGIFHWADDR` |
| `ifr_addr` | IP adresi | `SIOCGIFADDR` |
| `ifr_mtu` | en büyük paket boyu | `SIOCGIFMTU` |
| `ifr_ifindex` | arayüzün numarası | `SIOCGIFINDEX` |

## Dikkat

- Kullanmadan önce `memset(&ifr, 0, sizeof ifr)` ile sıfırlanması gerekir. İçinde çöp değer kalırsa çekirdek onu da okur.
- Ad kopyalanırken en fazla `IFNAMSIZ - 1` karakter yazılmalı ki sona `'\0'` sığsın.
- C'de `struct ifreq ifr;` yazılır, C++'ta `ifreq ifr;` yeterlidir.
- Başlık dosyası `#include <net/if.h>`. Ayrıntılar `man 7 netdevice` sayfasında bulunabilir (İngilizce).
