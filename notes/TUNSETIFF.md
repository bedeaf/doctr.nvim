# TUNSETIFF

`ioctl` ile kullanılan bir istek numarasıdır. Dosya tanımlayıcısını bir TUN/TAP aygıtına bağlar.

## Kullanımı

1. `/dev/net/tun` dosyası `O_RDWR` ile açılır.
2. Bir `ifreq` yapısı sıfırlanır.
3. `ifr_name` alanına aygıtın adı yazılır, ör. `"tap0"`.
4. `ifr_flags` alanına aygıtın türü yazılır, ör. `IFF_TAP | IFF_NO_PI`.
5. `ioctl` çağrısına sırasıyla dosya tanımlayıcısı, `TUNSETIFF` ve yapının adresi verilir.

## Dönüş değeri

Başarılı olursa `0`, hata olursa `-1` döner ve sebebi `errno` değişkenine yazılır.

- `EPERM`: Aygıt yok ve oluşturulması için yönetici yetkisi (`CAP_NET_ADMIN`) gerekiyor.
- `EBUSY`: Aygıta zaten başka bir süreç bağlı.
- `EINVAL`: `ifr_flags` içinde geçersiz bir seçenek var.

## Dikkat

- Aygıt önceden kurulursa program yönetici yetkisi olmadan çalışabilir: `ip tuntap add dev tap0 mode tap user KULLANICI`.
- Çağrı başarılı olunca çekirdek, aygıtın gerçek adını `ifr_name` alanına geri yazar. Örneğin `"tap%d"` verilirse alanda `"tap0"` olur.
- Sayının kendisini ezberlemek gerekmez. Değer `_IOW('T', 202, int)` makrosuyla üretilir.
- Başlık dosyası `#include <linux/if_tun.h>`. Ayrıntılar çekirdek belgelerindeki `networking/tuntap.rst` sayfasında bulunabilir (İngilizce).
