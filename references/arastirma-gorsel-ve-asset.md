# Araştırma: Papers, Please görsel dersleri ve 2D piksel asset yolu (2026-12-09)

> `arastirma-ajani` raporu. **Uyarı:** Web araması sınırlı kaldı. Aşağıdakilerin bir kısmı modelin genel
> bilgisi, doğrulanmadı ("Belirsiz kalanlar" bölümüne bak). Lisansları indirmeden önce paketin kendi sayfasında kontrol et.

## Kısa öneri
- **Çözünürlük:** Küçük bir prototiple iki yol denenecek:
  - (a) `viewport` modu, 480×270 ya da 640×360 iç çözünürlük + integer scale
  - (b) `canvas_items` modunda 1920×1080, sprite'lar Nearest filtreyle ×3 ya da ×4
  Belge metni okunaklı kalsın diye (b) daha güvenli olabilir.
- **Yol:** Araç ve yol için hazır CC0 paket (Kenney) kullanılır. Kimliği taşıyan parçalar (kulübe, belgeler, damgalar, memur) kendimiz çizilir.
- **Çizim aracı:** Pixelorama (ücretsiz, MIT, Godot ile yapılmış). Gerekirse ileride Aseprite (~20 USD).
- **Yapay zekâ:** Asset üretiminde kullanılmayacak (stil tutarsızlığı ve lisans belirsizliği). En fazla fikir ve referans için.

## Papers, Please'ten görsel ve sunum dersleri
1. **Tek iç çözünürlük, sabit piksel ızgarası.** Sahne ve masa aynı piksel ölçeğinde olur.
2. **Sahne küçük, masa büyük.** Sahne bağlamı ve "kim geldi" bilgisini verir, asıl iş masada yapılır.
3. **Araç görünümü yükü anlatır.** Siluet ve yük (branda, konteyner, sandık) ilk bakışta ayırt edilir. Bu ileride gizli bir ipucu olarak da kullanılabilir.
4. **Sınırlı palet (16-32 renk).** Vurgu renkleri yalnız uyarı ve karar geri bildiriminde kullanılır.
5. **Belge okunabilirliği.** Tek yazı tipi, yüksek kontrast, sabit alan düzeni. Belgeler sahneden büyük ve daha sade çizilir.
6. **Damga hissi.** 3-4 karelik basma animasyonu, hafif ekran sarsıntısı, kalın bir "thunk" sesi ve kâğıtta kalan iz. GEÇ ile GEÇME farklı renk ve sese sahip olur.
7. **Ortam anlatımı.** Kuyruktaki araç sayısı, hava durumu ve gün saati, ek arayüz gerektirmeden zaman baskısı hissettirir.
8. **Özgün kimlik.** PP'nin gri-kırmızı Doğu Bloku havasından uzak durulur. Ülke, renk teması ve damga şekilleri bize ait olur.

## Godot 4 piksel art ayarları (dokümantasyonla doğrulanacak)
- `display/window/stretch/mode`: `viewport` (gerçek düşük çözünürlük) ya da `canvas_items` (1920×1080, keskin metin)
- `display/window/stretch/aspect` = `keep`, `display/window/stretch/scale_mode` = `integer`
- `rendering/textures/canvas_textures/default_texture_filter` = `Nearest`
- Pikseli tam konuma oturtmak için 2D snap ayarları
- `viewport` modunda arayüz de düşük çözünürlükte çizilir. Bu durumda yazılar 8-10 px piksel fontla yazılmalı.
- Doküman: https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html

## Hazır asset kaynakları
| Kaynak | İçerik | Lisans |
|---|---|---|
| [Kenney Pixel Vehicle Pack](https://kenney.nl/assets/pixel-vehicle-pack) | ~50 araç ve karakter | CC0 (yan görünüş olup olmadığı doğrulanmadı) |
| [Kenney katalog](https://kenney.nl/assets) | UI, font, ses | Genelde CC0 |
| [OpenGameArt](https://opengameart.org) | Karışık | Dosyaya göre değişir (CC0 / CC-BY / GPL) |
| [itch.io vehicles](https://itch.io/game-assets/tag-vehicles) | Çok sayıda araç paketi | Pakete göre değişir |
| CraftPix | Ücretli ve ücretsiz | Kendi lisansı. Yeniden dağıtım genelde yasak |

- itch.io'daki ücretli "Pixel Vehicle Pack" ile Kenney'nin CC0 paketini karıştırma.
- CC-BY lisanslı asset'ler Credits ekranında anılmalı. Hazır asset'ler `assets/third_party/` altında, lisans notuyla birlikte tutulur.
- Bazı ücretsiz paketlerde "yeniden dağıtım yasak" şartı var. Repo herkese açıksa buna dikkat et.

## Piksel fontlar (Türkçe karakterler mutlaka test edilecek: ğ ş ı İ ç ö ü)
Kenney Fonts (CC0), Pixelify Sans, Press Start 2P, Silkscreen (SIL OFL).

## Çizim araçları
| Araç | Fiyat | Not |
|---|---|---|
| [Pixelorama](https://github.com/orama-interactive/pixelorama) | Ücretsiz, MIT | Katman, animasyon, palet. **Başlangıç için önerilen** |
| Aseprite | ~20 USD | Sektör standardı |
| LibreSprite | Ücretsiz, GPL | Eski Aseprite'ın çatalı, bakımı yavaş |
| Piskel | Ücretsiz, web | Hızlı denemeler için |

## Yeni başlayan için
- **Boyutlar (480×270 ölçeğinde):** araba ~48×24, kamyon ~64×32, tır ~96×32, memur ~24×32, belge kartı ~120×80 px
- **Palet:** [Lospec](https://lospec.com/palette-list) üzerinden 16-32 renklik tek bir palet. Bütün asset'ler aynı paleti kullanır.
- **Kurallar:** tek ışık yönü, siyah yerine koyu renkli dış hat, sprite başına 3-4 ton, anti-aliasing yok, ölçüler 8'in katı.
- **Öğrenme kaynakları:** MortMort, Adam C. Younis (YouTube), Pedro Medeiros (saint11), Slynyrd Pixelblog, Lospec tutorials.

## İlk 5 asset
1. Bir araba (yandan görünüş) ve yol zemini. Önce hazır paketten, sonra kendi çizimimiz.
2. Kulübe ve bariyer direği (kendimiz).
3. Belge kartı şablonu ve masa dokusu (kendimiz).
4. GEÇ / GEÇME damgaları, damga izi (kendimiz) ve damga sesi (Kenney Audio, CC0).
5. Türkçe karakter destekli piksel font ve memur sprite'ı.

## Belirsiz kalanlar
- PP'nin gerçek iç çözünürlüğü ve paleti doğrulanmadı.
- Kenney araçlarının yandan görünüş olup olmadığı doğrulanmadı.
- Aseprite, CraftPix ve font lisansları ile eğitmen önerileri modelin belleğinden geliyor, güncelliği kontrol edilmeli.

## Kaynaklar
- https://en.wikipedia.org/wiki/Papers,_Please
- https://www.gamedeveloper.com/design/designing-the-bleak-genius-of-i-papers-please-i-
- https://github.com/orama-interactive/pixelorama · https://gamefromscratch.com/pixelorama-pixel-art-tool/
- https://kenney.nl/assets/pixel-vehicle-pack · https://opengameart.org/content/pixel-vehicle-pack
- https://itch.io/game-assets/tag-vehicles · https://lospec.com/palette-list
