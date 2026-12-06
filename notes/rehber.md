# C imzası nasıl okunur

## Neden `const char *file` yazıyor?

C her değer için iki şey ister: **tür** ve **ad**. İmza bir kullanım tarifi değil, derleyiciyle yapılan bir anlaşmadır.

- **Tür**, derleyiciye değerin ne olduğunu söyler: bellekte kaç bayt tutar, nasıl kullanılır. Yanlış türde değer verirsen derleyici hata verir.
- **Ad** yalnızca bir etikettir. Fonksiyonu çağırırken adı yazmazsın. Ad, açıklamada "file argümanı" diye bu değerden söz etmek içindir.

Yani `const char *file` şunu söyler: "Buraya **metin** gelecek, bu değerin adı `file`." `<dosya yolu>` gibi bir yazım derleyiciye hiçbir şey anlatmaz. Bu yüzden C türü yazar, doctr da türü Türkçeye çevirir.

## İmzanın parçaları

```
int  open ( const char *file , int oflag , ... )
 │    │          │                 │        └ isteğe bağlı ek değerler
 │    │          │                 └ 2. parametre: türü int, adı oflag
 │    │          └ 1. parametre: türü const char *, adı file
 │    └ fonksiyonun adı
 └ dönüş türü: fonksiyon bitince sana ne verir
```

clangd aynı imzayı `open(const char *file, int oflag, ...) -> int` diye de gösterir. Bu yazımda dönüş türü sondaki okun arkasındadır.

## Tür sözlüğü

| C yazımı | Anlamı | Çağırırken ne yazarsın |
|---|---|---|
| `int` | tamsayı | `5`, `fd`, `O_RDWR` |
| `size_t` | boyut, negatif olamaz | `sizeof buf`, `100` |
| `ssize_t` | boyut; hata olursa `-1` | genelde dönüş türüdür |
| `const char *` | metin; fonksiyon değiştirmez | `"tap0"` |
| `char *` | yazılabilir metin alanı | `buf` (bir char dizisi) |
| `void *` | herhangi bir bellek alanının adresi | `buf`, `&ifr` |
| `const void *` | okunacak bellek alanı | `buf`, `&ifr` |
| `T *` | `T` türündeki değişkenin adresi | `&degisken` |
| `struct T` | birkaç alanı bir arada tutan kutu | (tanımlarsın: `T x;`) |
| `...` | isteğe bağlı ek değerler | hiçbir şey ya da fonksiyonun istediği |

## İşaretlerin anlamı

- `*` (türün içinde): adres. `int *p`, bir tamsayının adresini tutan `p` demektir.
- `&` (çağırırken): adresini al. `&ifr`, `ifr` değişkeninin adresidir.
- `&` (C++ imzasında, `T &x`): kopya değil, değişkenin kendisi.
- `const`: bu değer değiştirilmez. Solundakine uygulanır; solunda bir şey yoksa sağındakine. `const char *` yazımında sabit olan karakterlerdir.
- `[16]`: 16 elemanlı dizi.
- `unsigned`: negatif olamaz.
- `(aka unsigned long)`: clangd'nin notu, tür takma adının aslını gösterir.
- `__file`, `__oflag`: kütüphanenin iç adları. Baştaki alt çizgileri yok say.
- `extern`, `noexcept(true)`: okurken atlayabilirsin.

## Dönüş değeri kalıbı

Sistem çağrılarının çoğu aynı kalıbı izler:

- Başarılı olursa `0` ya da işe yarar bir sayı döndürür (fd, bayt sayısı).
- Hata olursa `-1` döndürür ve sebebini `errno` değişkenine yazar.

```cpp
int fd = open("not.txt", O_RDONLY);
if (fd < 0) {
    perror("open");   // "open: No such file or directory" gibi
    return 1;
}
```

## doctr tuşları

- `K`: imlecin altındaki ismi açıklar. Pencere açıkken `K`'ye basarsan pencerenin içine girersin.
- Pencerenin içinde:
  - `s`: sonraki kaynak
  - `m`: İngilizce man sayfası
  - `e`: kendi notun
  - `?`: bu rehber
  - `q`: kapat
