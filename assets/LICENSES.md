# Asset lisansları

Depo herkese açıktır: yalnızca yeniden dağıtılabilir lisanslar (CC0, OFL, CC-BY atıfla) kullanılır.
Üçüncü taraf dosyalar `assets/third_party/<paket>/` altında kendi lisans dosyasıyla durur. AI ile üretilmiş asset yoktur.

## Üçüncü taraf

| Dosya / paket | Kaynak | Lisans |
|---|---|---|
| `fonts/PixelifySans.ttf` (Pixelify Sans, değişken ağırlık) | https://github.com/google/fonts/tree/main/ofl/pixelifysans | SIL OFL 1.1 — `fonts/OFL-PixelifySans.txt` |
| `fonts/VT323-Regular.ttf` (VT323; yalnızca ₺ için yedek font) | https://github.com/google/fonts/tree/main/ofl/vt323 | SIL OFL 1.1 — `fonts/OFL-VT323.txt` |
| Renk paleti: Endesga 32 (`palette.png`, `tools/sprite_gen/palette.gd`) | https://lospec.com/palette-list/endesga-32 (Endesga) | Lospec paletleri serbestçe kullanılabilir; telif konusu değil, atıf nezaketen |

`assets/third_party/` şu an boş: hazır araç paketleri (Kenney Pixel Vehicle Pack vb.) indirilemedi ya da
yandan görünüşlü değildi; tüm sprite'lar aşağıdaki üreticiden gelir.

## Bu projede üretilenler

`assets/generated/**` ve `assets/palette.png`, `tools/sprite_gen/` betikleriyle koddan üretilmiştir (projenin kendi eseri).
Komut: `GODOT --headless --path . --script res://tools/sprite_gen/generate.gd`

`assets/audio/generated/*.wav` (ses efektleri), `tools/sfx_gen/generate.gd` ile sıfırdan sentezlenmiştir (osilatör, zarf,
filtre; örnek/kayıt kullanılmaz; projenin kendi eseri). Komut: `GODOT --headless --path . --script res://tools/sfx_gen/generate.gd`
