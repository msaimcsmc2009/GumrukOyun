# Araştırma: 2D piksel asset yolu (güncelleme 2026-12-10, ilk sürüm 2026-12-09)

> `arastirma-ajani` raporları. 2026-12-10'da web'de doğrulandı; doğrulanamayanlar en altta. Lisansları indirmeden önce
> paketin kendi sayfasında tekrar kontrol et.

## Karar (kullanıcı, 2026-12-10)
- **Karma yol:** font, ses ve uygun araçlar hazır serbest paketlerden; kimlik parçaları (tır+dorse, kulübe/cam, belgeler,
  damgalar, masa) Claude'un yazdığı Godot betiğiyle koddan üretilir (`tools/sprite_gen/`). Kullanıcı sonra elden geçirebilir.
- **Depo herkese açık:** yalnızca yeniden dağıtılabilir lisanslar (CC0, OFL; CC-BY atıfla). "Yeniden dağıtım yasak"
  paketler kullanılmaz. Her üçüncü taraf dosya `assets/third_party/` + `assets/LICENSES.md`.
- **AI ile üretim yok.**
- Piksel ölçeği: `canvas_items` 1920×1080 kalır (belge metni keskin), sprite'lar ×4 ölçeklenir; tek palet.

## Araç paketleri
| Paket | Görünüş / boyut | İçerik | Lisans |
|---|---|---|---|
| [Kenney Pixel Vehicle Pack](https://opengameart.org/content/pixel-vehicle-pack) | Açı ve boyut doğrulanamadı | Araba, SUV, pikap, minibüs, kutu kamyon, otobüs… Tır/dorse yok | CC0 |
| [2D Car Pack (devilsworkshop)](https://devilsworkshop.itch.io/free-2d-car-pack) | Yan, izometrik, üst | 3 araba, 2 pikap, 1 otobüs | CC0 |
| [Side View Cars (OGA)](https://opengameart.org/content/side-view-cars-game-assets) | Yandan | 4 araç, 3 bina, yol tile | CC0 (arama özeti) |
| [80s Pixel Cars Pack (jackburton84)](https://jackburton84.itch.io/80s-pixel-cars-pack-retro-vehicle-sprites) | Yandan, 64×32 | 11 araç | Ücretsiz ama **yeniden dağıtım yasak** → kullanılmaz |
| [Pixel Art Commercial Vehicles (realcreative)](https://realcreative.itch.io/pixel-art-commercial-vehicles-pack) | Muhtemelen yandan | 27 araç, kamyonlar | $2,50, **yeniden dağıtım yasak** → kullanılmaz |

Dorseli tır yandan görünüşte hiçbir pakette bulunamadı. Belge, damga, masa dokusu paketi de yok (ofis paketleri üst
görünüm oda tileset'i).

## Fontlar
| Font | Doğrulanan | Lisans |
|---|---|---|
| [Pixelify Sans](https://github.com/google/fonts/blob/main/ofl/pixelifysans/METADATA.pb) | latin-ext alt kümesi var | OFL |
| [Silkscreen](https://github.com/google/fonts/blob/main/ofl/silkscreen/METADATA.pb) | latin-ext | OFL |
| [Press Start 2P](https://github.com/google/fonts/blob/main/ofl/pressstart2p/METADATA.pb) | latin-ext | OFL |
Glyph düzeyinde (ğ ş ı İ ₺) Godot'ta `Font.has_char` ile kontrol edilmeli.

## Ses
| Kaynak | Lisans |
|---|---|
| [Kenney Interface Sounds](https://kenney.nl/assets/interface-sounds), [UI Audio](https://kenney.nl/assets/ui-audio) | CC0 |
| Kenney Impact Sounds (damga "thunk" adayı) | CC0 (resmi sayfa doğrulanamadı) |
| [jfxr](https://github.com/ttencate/jfxr) | Çıktı serbest |
| [Freesound](https://freesound.org/help/faq) | Dosya başına değişir; yalnız CC0 filtresi |

## Çizim araçları
| Araç | Durum |
|---|---|
| [Pixelorama](https://github.com/Orama-Interactive/Pixelorama/releases) | v1.2.4 (2026-11), MIT, GitHub/itch.io'da ücretsiz. Yeni başlayan için önerilen |
| Aseprite | Steam $19,99 |
| LibreSprite / Piskel | GPLv2 / Apache 2.0 |
Palet: [Lospec](https://lospec.com/palette-list).

## Isınarlama fiyatları (kaba, tek tek ilanlardan)
Fiverr $50-400 arası; sanatçı listelerinde tek sprite $20-50, animasyonlu $40-75. Tır/kulübe için tahmini sprite başına $30-150.

## Yapay zekâ
- Salt komuttan üretilen çıktı ABD'de telif korumasız ([Copyright Office](https://copyright.gov/newsnet/2025/1060.html)).
- Steam: oyuncunun gördüğü AI içeriği mağazada beyan edilir ([PC Gamer](https://www.pcgamer.com/software/ai/steam-updates-ai-disclosure-form-to-specify-that-its-focused-on-ai-generated-content-that-is-consumed-by-players-not-efficiency-tools-used-behind-the-scenes/)).
- Retro Diffusion ($65+, ticari şart belirsiz), PixelLab (çıktı kullanıcının).

## Godot ayarı
[Doküman](https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html) saf piksel art için
`viewport` + `integer` öneriyor (640×360 iyi taban). Biz metin keskinliği için `canvas_items` 1920×1080'de kalıp
sprite'ları tam sayı ×4 ölçekliyoruz.

## Papers, Please'ten görsel dersler (2026-12-09)
Sahne küçük, masa büyük; araç silueti yükü anlatır; 16-32 renklik palet, vurgu renkleri yalnız geri bildirimde; belgede
tek font, yüksek kontrast; damga hissi (kısa animasyon, sarsıntı, "thunk"); özgün kimlik (PP'nin gri-kırmızı havasından uzak).

## Doğrulanamayanlar
Kenney Pixel Vehicle Pack'in açısı/boyutu; fontların glyph düzeyinde Türkçe kapsamı; Side View Cars lisansı; Kenney Impact
Sounds resmi sayfası; jsfxr lisansı; r/gameDevClassifieds fiyatları; Retro Diffusion / PixelLab güncel lisansları.
