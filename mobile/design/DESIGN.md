# Taze Kal arayüz sistemi

## Yön

Sakin, bilgi öncelikli bir mutfak envanteri. Slogan, büyük karşılama başlıkları ve süs amaçlı renk blokları kullanılmaz; ekran önce sayıyı, sonra ürünü gösterir.

Görsel dil Meta'nın açık kaynak tasarım sistemi **Astryx**'in (https://astryx.atmeta.com, MIT) **Matcha** temasından gelir: zeytin yeşili accent, krem gövde zemini, beyaz kartlar, yumuşak adaçayı kenarlıklar, hap biçimli düğmeler ve DM Sans. Astryx yalnızca React/web için yayımlandığından Flutter'a paket olarak değil, token'ları temaya taşınarak uygulanmıştır; Material bileşenleri Astryx değerleriyle biçimlenir. Matcha'nın el yazısı başlık fontu (Playwrite) okunurluk için kullanılmaz; başlıklar da DM Sans'tır.

## Tasarım token'ları (`lib/design/taze_theme.dart`)

| Token | Değerler | Astryx karşılığı | Kullanım |
|---|---|---|---|
| `AstryxMatcha` | n20 #3E481D, n30 #5A6B2A, n85 #DCE3CE, n95 #F0F0E0; koyu d5 #12140E, d15 #1E2016, d75 #C0CBA9 | `neutral.light/dark[…]` | Yalnızca tema içinde; ekranlar `ColorScheme` kullanır. |
| `ColorScheme` | primary = accent, surface = gövde, onSurfaceVariant = ikincil metin, outlineVariant = kenarlık, outline = vurgulu kenarlık | `--color-accent`, `--color-background-body`, `--color-text-secondary`, `--color-border(-emphasized)` | Tüm renkler. |
| `TazeSpace` | 2 / 4 / 8 / 12 / 16 / 24 / 32, ekran kenarı 20 | `--spacing-0-5 … 8` | Tüm boşluklar. Serbest sayı yazılmaz. |
| `TazeRadius` | 6 / 12 / 18 / 28 / full | `--radius-inner / element / container / chat / full` | Rozet, alan-satır, kart, alt sayfa; düğme ve çip hap biçimli. |
| `TazeShadow.low` | 2/4 + 4/8 px, accent tonlu | `--shadow-low` | Yalnızca seçili segment gibi yükseltilmiş küçük yüzeyler. |
| Tipografi | DM Sans; 30 / 26 / 22 / 19 / 16 / 14 / 13 / 12 | Astryx ölçeği (base 16) | `textTheme` üzerinden. 12'nin altı kullanılmaz; BÜYÜK HARF etiket yok. |
| `TazeStatusColors` | caution #836700, danger #CC0000 (+ muted container) | `--color-text-warning/error`, `--color-*-muted` | Tarih uyarıları. Depolama renginden bağımsızdır, her zaman metin ve ikonla birlikte. |

DM Sans `fonts/` altında uygulamayla gelir (SIL OFL, `fonts/DMSans-OFL.txt`); ağdan font indirilmez.

Düğme, alan, çip, kart, diyalog ve alt sayfa stilleri temada tanımlıdır; ekranlarda tekrar yazılmaz.

## Depolama alanları

Astryx kategorik renkleri: ön plan `--color-text-<renk>`, zemin `--color-background-<renk>` (%20) karttaki sonucu.

| Alan | Astryx rengi | Açık: ön plan / zemin | Koyu: ön plan / zemin |
|---|---|---|---|
| Tümü | gray | #3E481D / #E2E5DA | #C0CBA9 / #2A2E1E |
| Buzdolabı | teal | #245546 / #D5E1DE | #6CCAAA / #2A3E30 |
| Kiler | orange | #6A5031 / #F3E4D2 | #E0A04A / #42361D |
| Dondurucu | blue | #2E4A6E / #D8DFE8 | #8DBCE0 / #2B3542 |

Depolama rengi yalnızca seçili depolama sekmesinde ve ürün ikonunun zemininde kullanılır. Sayfa zemini ve başlıklar renk değiştirmez. Koyu temada yüzeyler ve renklerin açıklığı ayrıca belirlenir.

## Bilgi düzeni

Tasarım kaynağı: Claude Design tuvali (Mutfağım, Boş mutfak, Hatırlatmalar, Ürün ekle, Ürün detayı, Koyu tema, İkon seti) ve `/mnt/project-files/mobile-ui/tasarim-brief.md`.

- Üst çubuk: marka ikonu, "Taze Kal" ve bugünün tarihi ("16 Kasım, Pazartesi"); profil ve zil (açık/kapalı iki ayrı ikon).
- Mutfağım: tek kartta üç sayı (Stokta / 3 gün içinde / Tarihsiz), iz üzerinde segmentli depolama sekmeleri (seçili sekme yükseltilmiş), arama ve ikon sıralama düğmesi. Liste "3 gün içinde · N" ve "Takipte · N" gruplarına ayrılır; isme göre sıralamada tek liste. Miktarlar toplanmaz.
- Ürün satırı: gıda grubu ikon karosu, ad, "miktar · yer", sağda kısa durum (ör. "1 gün / kaldı") ve yuvarlak hızlı "tükettim" düğmesi. Satıra dokununca alt sayfa açılır: durum bandı, tarih satırları, kaynak açıklaması, Tükettim / Bugün açtım / Düzenle / Kaldır.
- Hatırlatmalar: Bugün / Yarın / tarih gruplarında aynı satırlar; bildirimler kapalıysa tek uyarı satırı ve "Aç".
- Boş mutfak: üç depolama karosu, kısa açıklama, "İlk ürünü ekle" ve "Fişten ekle", altında üç ipucu satırı. İllüstrasyon yok.
- Boş liste ve hata durumları ikon + kısa başlık + tek cümle; tam ekran hatalar `StatusMessage` ile.
- Tek ana eylem: Ürün ekle.

## İkonlar (`lib/design/taze_icons.dart`, kaynak SVG'ler `design/icons/`)

24 px ızgara, 1.75 px çizgi, yuvarlak uçlar, tek renk; rengi ve boyutu `IconTheme`'den alır (`TazeIconView`). Yeni bağımlılık yok, SVG yolları küçük bir ayrıştırıcıyla çizilir.

| Grup | İkonlar | Kullanıldığı yer |
|---|---|---|
| Depolama | all, fridge, pantry, freezer | Depolama sekmeleri, boş mutfak karoları, alt menü (Mutfağım) |
| Gıda grubu | dairy, cheese, egg, meat, fish, fruit, vegetable, bread, grain, drink, canned, frozen, other | Ürün satırı ve detay karosu; `foodIconFor(ad, yer)` seçer, tanınmayan ürün yer ikonunu alır |
| Durum | soon, today, expired, noDate, consumed, opened | Alt menü (Hatırlatmalar), detay durum bandı, boş mutfak ipuçları |
| Boş durum | emptyKitchen, noResults, allGood | Arama sonucu yok, hatırlatma yok, boş liste |
| Arayüz | history, bell, bellOff, user, search, sort, check, plus, receipt, edit, brand | Alt menü, üst çubuk, arama/sıralama, hızlı tüketme, ekleme sayfası, marka |

## Hareket (`lib/design/taze_motion.dart`)
- Hareket bir şeyin nereden geldiğini ya da nereye gittiğini anlatır; süs değildir. Süreler Astryx Matcha `motion` değerlerinden: basma 125 ms, küçük durum değişimi 200 ms, sayfa 300 ms (geri 220 ms). Giriş Astryx `--ease-entrance` (cubic-bezier 0.24, 1, 0.4, 1), çıkış `--ease-exit` (0.3, 0, 0.6, 0.6).
- Sayfa geçişi: yeni sayfa kısa bir mesafe sağdan gelir ve hızla opaklaşır; alttaki sayfa biraz sola kayıp kararır. iOS'ta kenardan kaydırma için Cupertino geçişi kalır.
- Basma: `Pressable` düğmeyi parmak basılıyken hafifçe küçültür (0.88–0.98). Dokunma alanı ve erişilebilirlik etiketi değişmez.
- "Tükettim": tik dolar, satır katlanarak listeden çıkar, özet sayıları kayarak yenilenir. Kayıt başarısız olursa satır geri açılır.
- Depolama sekmesinde seçili yüzey yumuşakça geçer; bildirim zili açılıp kapanırken ikon değişimi canlandırılır.
- Telefonda "animasyonları kaldır" / azaltılmış hareket açıksa hepsi anında olur (`TazeMotion.reduced`).
- Kayıt: `flutter test tool/motion_preview_test.dart` kareleri `build/motion/` altına yazar.

## Erişilebilirlik ve performans

En az 48 dp eylem hedefleri, açıklamalı ikonlar, doğal metin ölçekleme, büyük metinde 2 sütun depolama sekmeleri ve dikey özet, koyu/açık tema, SafeArea ve kaydırma altında kalan son ürünler için alt boşluk. Renk tek başına bilgi taşımaz. Dekoratif ikonlar ekran okuyucudan gizlidir; hızlı tüketme düğmesi "<ürün>: tükettim" olarak okunur. Listeler SliverList ile ihtiyaç oldukça oluşturulur. Sürekli/dekoratif animasyon yoktur.

## Önizleme

`flutter test tool/preview_test.dart` boş mutfak, dolu mutfak, Kiler, Hatırlatmalar, Geçmiş, ürün formu, koyu tema ve büyük metin görüntülerini `design/previews/` altına yazar (Git'e girmez). Veriler bellekte kalır, cihaza dokunmaz.

## Sonraki aşamalar

Kullanıcı profilleri/giriş ekranları ve Node.js + TypeScript + NestJS + PostgreSQL API bağlantısı eklendi. Hesap ekranları aynı Astryx Matcha tasarım sistemini kullanır. Ürün ekleme/OCR ve bulut ürün eşitlemesi sonraki aşamadır. Yerel ProductRepository kimlik servisinden ayrıdır; mevcut bildirimler halen cihazda planlanır, FCM sonraki aşamadır.

Bozulma tahmini için ilk tercih ambalaj bilgisi ve saklama/açılma koşullarına dayanan, kaynağı belli kural tabanı; model eğitimi için etiketli veri gereksinimi ayrıca değerlendirilir. Tahminler doğrulanmış son tüketim tarihi gibi sunulmaz.
