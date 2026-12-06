# TUNSETIFF

`ioctl` ile kullanılan bir istek numarası. Anlamı: "Bu dosya tanımlayıcısını bir TUN/TAP aygıtına bağla."

## Nasıl kullanılır

1. `/dev/net/tun` dosyasını `O_RDWR` ile aç.
2. Bir `ifreq` yapısını sıfırla.
3. `ifr_name` alanına aygıtın adını yaz, ör. `"tap0"`.
4. `ifr_flags` alanına aygıtın türünü yaz, ör. `IFF_TAP | IFF_NO_PI`.
5. `ioctl` çağrısına üç şey ver: dosya tanımlayıcısı, `TUNSETIFF` ve yapının adresi.

## Döner

Başarılı olursa `0`, hata olursa `-1` döner. Hatanın sebebi `errno` değişkenindedir.

- `EPERM`: Yetki yok. Aygıt yok ve onu oluşturmak için yönetici yetkisi (`CAP_NET_ADMIN`) gerekiyor.
- `EBUSY`: Aygıta zaten başka bir süreç bağlı.
- `EINVAL`: `ifr_flags` alanında geçersiz bir seçenek var.

## Dikkat

- Aygıtı önceden kurarsan program yönetici yetkisi olmadan çalışır: `ip tuntap add dev tap0 mode tap user KULLANICI`.
- Başarılı bir çağrıdan sonra çekirdek aygıtın gerçek adını `ifr_name` alanına geri yazar. Örneğin `"tap%d"` verdiysen alan `"tap0"` olur.
- Sayının kendisini ezberlemen gerekmez. Değer, `_IOW('T', 202, int)` makrosuyla üretilir.
- Başlık: `#include <linux/if_tun.h>`. Ayrıntı: Linux çekirdek belgelerinde `networking/tuntap.rst` (İngilizce).
