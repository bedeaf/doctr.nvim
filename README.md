# doctr.nvim

C ya da C++ yazarken bir fonksiyonun, türün veya sabitin ne işe yaradığı Neovim'den çıkmadan Türkçe okunabilir. İmleç ismin üstündeyken `K`'ye basılınca yanında küçük bir pencere açılır.

![read üzerinde K](assets/read.png)

Pencerenin üst kısmında imza iki sütun halinde durur: solda C'deki yazım, sağda anlamı. Altında örnek bir program, en altta da Türkçe kaynak metni bulunur.

## Pencerede neler var

- İmzanın parçaları ve her parametreye ne verilebileceği. Bu bilgi clangd'den alınır, internet gerekmez.
- Fonksiyonun nasıl kullanılabileceğini gösteren kısa bir örnek program. `open`, `read`, `write`, `ioctl`, `memset`, `printf`, `htons`, `socket`, `sendto` gibi sık kullanılan isimler için hazır gelir.
- Türkçe kaynak metni:
  - GNU C Kütüphanesi Başvuru Kılavuzu'nun Türkçe çevirisi (yaklaşık 1500 isim).
  - TLBP'nin Türkçe man sayfaları: `socket`, `bind`, `connect`, `listen`, `recv`, `send` gibi soket çağrıları.
  - Türkçe kaynağı olmayan `TUNSETIFF`, `IFF_TAP` ve `ifreq` için doctr ile gelen kısa notlar.
- Kişisel notlar. Bir isim için yazılan not, o isim her açıldığında en üstte görünür.

Yapay zekâ kullanılmaz. Metinler Türkçe çevirilerden ve elle yazılmış notlardan gelir.

## Kurulum

lazy.nvim ile:

```lua
{ 'bedeaf/doctr.nvim', build = ':DoctrKur', opts = {} }
```

`build` satırı Türkçe kaynakları ilk kurulumda bir kez indirir. İndirme birkaç dakika sürebilir. Sonunda geriye tek bir dosya kalır: `~/.local/share/nvim/doctr/doctr.json` (yaklaşık 1 MB). Başka bir eklenti yöneticisinde `require('doctr').setup()` çağrısından sonra `:DoctrKur` bir kez çalıştırılabilir.

LazyVim, her dil sunucusu bağlandığında `K` tuşunu kendi yardım penceresine atar. `K`'nin doctr'da kalması için şu eklenebilir:

```lua
{
  'neovim/nvim-lspconfig',
  opts = function(_, opts)
    table.insert(opts.servers['*'].keys, {'K', false})
  end,
}
```

C ve C++ dışındaki dosyalarda `K` eskisi gibi dil sunucusunun yardımını açar.

Gerekenler:

- Neovim 0.10 ya da üstü. Pencere açılırken başka bir program çalıştırılmaz.
- `curl`, yalnızca `:DoctrKur` için. Linux, macOS ve Windows 10 sonrası sistemlerde hazır gelir.
- `clangd`, imza tablosu için. Olmasa da Türkçe kaynak metni görünür.

Eksik olanlar `:checkhealth doctr` ile görülebilir.

## Örnek kullanım

Aşağıdaki kodda imleç `read` kelimesinin üstüne getirilip `K`'ye basılırsa yukarıdaki pencere açılır.

```cpp
char buf[256];
int fd = open("not.txt", O_RDONLY);
ssize_t n = read(fd, buf, sizeof buf);
```

Pencereden şunlar okunabilir:

- `ssize_t` satırı, `read`'in geri ne döndürdüğünü gösterir: okunan bayt sayısı, hata olursa -1. Kodda bu değer `n` değişkenine yazılıyor.
- `void *buf` satırına göre ikinci parametreye bir dizi adı ya da `&değişken` verilebilir. Kodda `buf` dizisi verilmiş.
- `size_t nbytes` satırı, üçüncü parametrenin bir boyut olduğunu gösterir. `sizeof buf` tam olarak bu boyutu verir.

Pencere açıkken bir daha `K`'ye basılırsa imleç pencerenin içine geçer. Böylece aşağıdaki örnek programa ve Türkçe kılavuz metnine kaydırarak inilebilir. İçerideyken şu tuşlar kullanılabilir:

| Tuş | Ne yapar |
|---|---|
| `s` | Sonraki Türkçe kaynağa geçer (altbilgide `1/2` gibi görünür) |
| `m` | İngilizce man sayfasını açar |
| `e` | Bu isim için kişisel notu açar |
| `?` | İmza okuma rehberini açar, ikinci basışta geri döner |
| `q`, `Esc` | Pencereyi kapatır |

`?` ile açılan rehberde `const char *file` gibi yazımların neden böyle olduğu, `*`, `&` ve `const` işaretlerinin ne anlama geldiği anlatılır:

![İmza okuma rehberi](assets/rehber.png)

Komutlar:

| Komut | Ne yapar |
|---|---|
| `:Doctr open` | İsmi doğrudan arar, imlecin yeri önemli değildir |
| `:DoctrRehber` | Rehberi açar |
| `:DoctrNot open` | `open` için kişisel notu açar |
| `:DoctrKur` | Türkçe kaynakları indirir; yarıda kalırsa kaldığı yerden sürer |

## Nasıl çalışır

Her dosyanın tek bir işi var:

| Dosya | İşi |
|---|---|
| `init.lua` | `K` tuşu, komutların çağırdığı fonksiyonlar |
| `clangd.lua` | İmleçteki ismin imzasını dil sunucusundan alır |
| `types.lua` | `const char *` gibi C türlerini Türkçeye çevirir |
| `lookup.lua` | İsim için kendi notu, Türkçe metni ve örneği bulur |
| `page.lua` | Bunlardan pencerenin satırlarını hazırlar |
| `window.lua` | Açılır pencere |
| `install.lua` | `:DoctrKur`: kaynakları indirip `doctr.json`'a yazar |
| `html.lua`, `roff.lua` | Kılavuz sayfalarını ve man sayfalarını Markdown'a çevirir |

`notes/` klasöründe Türkçe kaynağı olmayan isimler için notlar ve imza okuma rehberi, `examples/` klasöründe örnek programlar durur. Bir isme not ya da örnek eklemek için o isimle bir dosya açmak yeterlidir, ör. `examples/poll.cpp`.

## Ayarlar

```lua
require('doctr').setup({
  key = 'K',                                  -- false olursa tuş atanmaz
  filetypes = {'c', 'cpp', 'objc', 'objcpp'}, -- K'nin doctr'u açtığı dosya türleri
  width = 82,                                 -- pencerenin en geniş hali
})
```

## Kaynaklar ve lisanslar

Türkçe kaynaklar doctr ile birlikte dağıtılmaz. `:DoctrKur` onları kendi sitelerinden indirir.

- GNU C Kütüphanesi Başvuru Kılavuzu, Türkçe çeviri: Nilgün Belma Bugüner ve Yaşar Dereli. GNU Özgür Belgelendirme Lisansı 1.2. <https://belgeler.sourceforge.io/glibc>
- TLBP manpages-tr, Türkçe Linux kılavuz sayfaları. GPL-2.0. <https://github.com/TLBP/manpages-tr>

Pencerede her metnin altında hangi kaynaktan geldiği yazılıdır. doctr'un kodu, notları ve örnekleri MIT lisanslıdır.

## Test

```sh
nvim --headless --clean -l tests/run.lua
```
