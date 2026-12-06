# doctr.nvim

Neovim'de C/C++ yazarken imlecin altındaki fonksiyonu, türü ya da sabiti **Türkçe** açıklar.

`open` üzerinde `K`:

```
┌ doctr ──────────────────────────────────────────────────────────────────┐
│ # open                                                                  │
│ fonksiyon · #include <fcntl.h>                                          │
│                                                                         │
│ C yazımı                                                                │
│   int open(const char *file, int oflag, ...)                            │
│ Soldan sağa oku · parantezin içi TÜR ad parçalarıdır, virgülle ayrılır  │
│ - int (baştaki) → döndürdüğü: tamsayı                                   │
│ - const char *file → file: metin; fonksiyon değiştirmez                 │
│                      · yazarken: "metin" ya da char dizisi              │
│ - int oflag → oflag: tamsayı                                            │
│ - ... → isteğe bağlı ek değerler; sayısı ve türü fonksiyona göre değişir│
│ ─────────────────────────────────────────────────────────────────────── │
│ ## GNU C Kütüphanesi Kılavuzu (Türkçe)                                  │
│ open işlevi, dosyaismi isimli dosya için bir dosya tanıtıcı oluşturur   │
│ ve bunu döndürür. ...                                                   │
│ Bir hata durumunda -1 değeri döner. ...                                 │
│ - EACCES: Dosya var ancak seçenekler argümanında istendiği gibi ...     │
└─────────────────────────────────────────────── m man · e not · ? rehber ┘
```

## Ne yapar

- **İmzayı Türkçe okur.** `const char *file` gibi yazımları satır satır çevirir: neyin ne olduğunu ve çağırırken ne yazacağını söyler. Bilgiyi clangd'den alır ve çevrimdışı çalışır.
- **Türkçe kaynak gösterir.**
  - *GNU C Kütüphanesi Başvuru Kılavuzu*'nun Türkçe çevirisi. 1500'den fazla isim içerir: `open`, `read`, `write`, `ioctl`, `memset`, `printf`, `perror`, `htons`, `O_RDWR`, `IFNAMSIZ`...
  - TLBP'nin Türkçe man sayfaları: `socket`, `bind`, `connect`, `listen`, `recv`, `send`...
- **Türkçe kaynağı olmayan isimler** için eklentiyle birlikte kısa notlar gelir (`TUNSETIFF`, `IFF_TAP`, `ifreq`). Kendi notlarını da ekleyebilirsin.
- **İmza okuma rehberi** içerir: `?` tuşu ya da `:DoctrRehber`. Rehberde "Neden `<dosya yolu>` değil de `const char *file` yazıyor?" sorusunun cevabı, tür sözlüğü ve `*`, `&`, `const` işaretlerinin anlamı var.
- **Yapay zekâ kullanmaz.** Bir kerelik indirme dışında ağa çıkmaz. Kodundan hiçbir şey dışarı gönderilmez.

## Kurulum

[lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{
  'bedeaf/doctr.nvim',
  build = ':DoctrKur',   -- Türkçe kaynakları bir kere indirir
  opts = {},
}
```

**LazyVim** her dil sunucusu bağlandığında `K`'yi kendi yardım penceresine atar. `K`'yi doctr'a bırakmak için şunu ekle (doctr, C/C++ dışında yine o yardımı açar):

```lua
{
  'neovim/nvim-lspconfig',
  opts = function(_, opts)
    table.insert(opts.servers['*'].keys, {'K', false})
  end,
}
```

Başka bir eklenti yöneticisi kullanıyorsan önce `require('doctr').setup()` çağır, ardından bir kere `:DoctrKur` çalıştır.

İndirme iki kaynaktan oluşur, birkaç dakika sürer ve önbellekle birlikte yaklaşık 5 MB yer tutar. Dosyalar `~/.local/share/nvim/doctr` altına iner. Durumu `:checkhealth doctr` ile görebilirsin.

### Gereksinimler

- Neovim 0.10 ya da daha yenisi
- `curl`, `tar`, `gzip`: indirme için
- `mandoc`, `groff` ya da `man`: Türkçe man sayfalarını göstermek için
- `clangd`: imzanın Türkçe okunuşu için. clangd yoksa yalnızca kaynak metni görünür.

## Kullanım

| Tuş / komut | Ne yapar |
|---|---|
| `K` | İmlecin altındaki ismi açıklar (C/C++ dosyalarında) |
| `K` (pencere açıkken) | Pencerenin içine girer, kaydırabilirsin |
| `s` | Sonraki kaynak (birden fazla Türkçe kaynak varsa) |
| `m` | İngilizce man sayfası |
| `e` | Bu isim için kendi notun (her seferinde en üstte gösterilir) |
| `?` | İmza okuma rehberi |
| `q`, `Esc` | Kapatır |
| `:Doctr isim` | İsmi doğrudan arar |
| `:DoctrRehber` | Rehberi açar |
| `:DoctrNot isim` | Notunu düzenler |
| `:DoctrKur` / `:DoctrKur!` | Kaynakları indirir / baştan indirir |

C ve C++ dışındaki dosyalarda `K` eski davranışını korur (dil sunucusunun yardımı ya da `keywordprg`).

## Ayarlar

```lua
require('doctr').setup({
  key = 'K',                                  -- false: tuş atanmaz
  filetypes = {'c', 'cpp', 'objc', 'objcpp'}, -- K'nin doctr'u açtığı dosya türleri
  width = 82,                                 -- pencerenin en geniş hali
})
```

## Kaynaklar ve lisanslar

Türkçe kaynaklar eklentinin içinde dağıtılmaz. `:DoctrKur` onları doğrudan kendi sitelerinden senin makinene indirir.

- **GNU C Kütüphanesi Başvuru Kılavuzu**, Türkçe çeviri: Nilgün Belma Bugüner, Yaşar Dereli. GNU Özgür Belgelendirme Lisansı 1.2. Adres: <https://belgeler.sourceforge.io/glibc>
- **TLBP manpages-tr**, Türkçe Linux kılavuz sayfaları. GPL-2.0. Adres: <https://github.com/TLBP/manpages-tr>

Pencerede her metnin altında hangi kaynaktan geldiği yazar. doctr'un kendi kodu ve `notes/` altındaki notlar MIT lisanslıdır.

## Test

```sh
nvim --headless --clean -l tests/run.lua
```
