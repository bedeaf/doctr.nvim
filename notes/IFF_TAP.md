# IFF_TAP · IFF_TUN · IFF_NO_PI

Bunlar `ifreq` yapısının `ifr_flags` alanına yazılan seçenek bitleridir. `TUNSETIFF` çağrısında aygıtın nasıl davranacağını belirlerler. Birden fazlasını `|` işaretiyle birleştirirsin.

## Değerler

- `IFF_TUN` (`0x0001`): IP paketleri (3. katman). `read` ile gelen baytlar IP başlığından başlar.
- `IFF_TAP` (`0x0002`): Ethernet çerçeveleri (2. katman). `read` ile gelen baytlar Ethernet başlığından, yani hedef MAC adresinden başlar.
- `IFF_NO_PI` (`0x1000`): Her paketin önüne eklenen 4 baytlık bilgi başlığını kapatır.
- `IFF_MULTI_QUEUE` (`0x0100`): Aynı aygıta birden çok kuyruk (dosya tanımlayıcısı) bağlanabilir.

## Dikkat

- `IFF_TUN` ile `IFF_TAP` birlikte kullanılmaz, ikisinden biri seçilir.
- `IFF_NO_PI` vermezsen her `read` sonucunun ilk 4 baytı `struct tun_pi` olur: 2 bayt bayrak, 2 bayt protokol. Bu durumda Ethernet başlığı 5. bayttan başlar.
- `<net/if.h>` içindeki `IFF_UP`, `IFF_BROADCAST` gibi isimler başka şeylerdir. Onlar arayüzün durumunu gösteren bitlerdir.
- Başlık: `#include <linux/if_tun.h>`.
