# C imzası nasıl okunur

## Neden `const char *file` yazıyor?

C her değer için iki şey yazar: türünü ve adını. İmza bir kullanım tarifi değildir, derleyiciyle yapılan bir anlaşmadır.

Tür, derleyiciye değerin ne olduğunu söyler: bellekte kaç bayt tuttuğunu, nasıl kullanılacağını. Yanlış türde bir değer verilirse derleyici hata verir.

Ad ise yalnızca bir etikettir. Fonksiyon çağrılırken ad yazılmaz. Açıklamalarda "file argümanı" diye o değerden söz edilebilsin diye vardır.

Yani `const char *file` şunu anlatır: buraya bir metin gelecek ve bu değerin adı `file`. `<dosya yolu>` gibi bir yazım derleyiciye bir şey anlatmaz. Bu yüzden C türü yazar, doctr da türü Türkçeye çevirir.

## İmzanın parçaları

```
int  open ( const char *file , int oflag , ... )
 │    │          │                 │        └ isteğe bağlı ek değerler
 │    │          │                 └ 2. parametre: türü int, adı oflag
 │    │          └ 1. parametre: türü const char *, adı file
 │    └ fonksiyonun adı
 └ dönüş türü: fonksiyon bitince geri verdiği değer
```

clangd aynı imzayı `open(const char *file, int oflag, ...) -> int` şeklinde de gösterebilir. Bu yazımda dönüş türü sondaki okun arkasındadır.

## Tür sözlüğü

| C yazımı | Anlamı | Çağrıda verilebilecek değer |
|---|---|---|
| `int` | tamsayı | `5`, `fd`, `O_RDWR` |
| `size_t` | boyut, negatif olamaz | `sizeof buf`, `100` |
| `ssize_t` | boyut, hata olursa `-1` | çoğunlukla dönüş türüdür |
| `const char *` | metin, fonksiyon değiştirmez | `"tap0"` |
| `char *` | yazılabilir metin alanı | `buf` (bir char dizisi) |
| `void *` | herhangi bir bellek alanının adresi | `buf`, `&ifr` |
| `const void *` | okunacak bellek alanı | `buf`, `&ifr` |
| `T *` | `T` türündeki bir değişkenin adresi | `&degisken` |
| `struct T` | birkaç alanı bir arada tutan kutu | önce tanımlanır: `T x;` |
| `...` | isteğe bağlı ek değerler | hiç ya da fonksiyonun beklediği kadar |

## İşaretler

- Türün içindeki `*` adres demektir. `int *p`, bir tamsayının adresini tutan `p` değişkenidir.
- Çağrıdaki `&`, değişkenin adresini verir. `&ifr`, `ifr` değişkeninin adresidir.
- C++ imzasındaki `T &x`, kopya değil değişkenin kendisi demektir.
- `const` değiştirilemez demektir ve solundakine uygulanır. Solunda bir şey yoksa sağındakine uygulanır. `const char *` yazımında sabit olan karakterlerdir.
- `[16]`, 16 elemanlı bir dizidir.
- `unsigned`, negatif olamayan bir sayıdır.
- `(aka unsigned long)` clangd'nin notudur ve tür takma adının asıl türünü gösterir.
- `__file`, `__oflag` kütüphanenin iç adlarıdır. Baştaki alt çizgiler yok sayılabilir.
- `extern` ve `noexcept(true)` okurken atlanabilir.

## Dönüş değeri kalıbı

Sistem çağrılarının çoğu aynı kalıbı izler. Başarılı olurlarsa `0` ya da işe yarar bir sayı döner (fd, bayt sayısı gibi). Hata olursa `-1` döner ve hatanın sebebi `errno` değişkenine yazılır.

```cpp
int fd = open("not.txt", O_RDONLY);
if (fd < 0) {
    perror("open");   // ör. "open: No such file or directory"
    return 1;
}
```

## doctr tuşları

| Tuş | Ne yapar |
|---|---|
| `K` | İmlecin altındaki ismi açıklar |
| `K` (pencere açıkken) | Pencerenin içine girer |
| `s` | Sonraki kaynağa geçer |
| `m` | İngilizce man sayfasını açar |
| `e` | Kendi notunu açar |
| `?` | Bu rehberi açar |
| `q` | Pencereyi kapatır |
