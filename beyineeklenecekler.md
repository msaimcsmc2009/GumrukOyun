---
title: GümrükOyun — 10 Aralık 2026 çalışma günü
date: 2026-12-10
tags:
  - gumrukoyun
  - oyun-gelistirme
  - godot
  - pixel-art
  - gunluk
proje: GümrükOyun
motor: Godot 4.7.2 (GDScript)
repo: https://github.com/msaimcsmc2009/GumrukOyun
---

# GümrükOyun — 10 Aralık 2026 çalışma günü

> [!info] Bu not ne?
> Staj bilgisayarında Claude Code ile GümrükOyun üzerinde yapılan bir günlük çalışmanın tam özeti.
> Kaynak: projenin `backloglog.md` dosyası, git geçmişi ve oturum konuşmaları. Repo'daki bu dosya geçicidir,
> Obsidian'a aktarıldıktan sonra repo'dan silinecek.

## Proje kısaca

- **Ne:** Gümrük temalı 2D piksel art oyun. Oyuncu tek şeritli bir gümrük kulübesindeki memur; gelen araçların
  belgelerini kontrol edip **GEÇ** ya da **GEÇME** kararı veriyor.
- **İlham:** *Papers, Please* — ama görseller ve mekanikler kopyalanmıyor, sadece fikir alınıyor.
  Ton **aydınlık ve sıcak**; PP'nin karanlık/gri havası bilerek alınmadı.
- **Teknoloji:** Godot 4.7.2, GDScript. Arayüz koddan kuruluyor (`scripts/ui/main.gd`), oyun mantığı sahneden bağımsız
  (`scripts/logic/`). Headless test sistemi var (framework yok, `tests/run_tests.gd`).
- **Çalışma düzeni:** Claude Code "orkestratör" (Opus) + alt ajanlar: `kodlama-ajani`, `arastirma-ajani`, `test-ajani`,
  `basit-gorev-ajani`. Yarım işler `backlog.md`, bitenler `backloglog.md`. İki bilgisayar (ev + staj), GitHub üzerinden
  senkron.
- **Oyun akışı:** 7 günlük kariyer, her gün 8 araç. Her sabah "Gümrük Bülteni" yeni kuralı duyurur. Doğru karar +10 ₺,
  yanlış karar uyarı (günde 2 uyarı cezasız, sonrası −5 ₺), gün sonunda 40 ₺ günlük gider düşülür. Para eksiye düşerse
  iflas.

## Günün özeti (tek bakışta)

| # | İş | Sonuç |
|---|---|---|
| 1 | Zip olarak gelen proje klasörü var olan GitHub reposuna bağlandı | ✅ |
| 2 | "İlk günler çok kolay" geri bildirimi → İNCELE kilitli başlıyor, satın alınıyor | ✅ |
| 3 | Kulübe içinden görünüm, 2×2 ekran, Tartı Fişi belgesi | ✅ (sonra yerleşim tekrar değişti) |
| 4 | Faz 4a: koddan piksel art sprite'lar, fontlar, asset altyapısı | ✅ |
| 5 | Gümrük sahası + yakın plan araç | ✅ |
| 6 | Sol sütun: gişe camı + belge yuvası + tezgâh | ✅ |
| 7 | **Yeni ana ekran:** PP ana ekranının aydınlık uyarlaması | ✅ |
| 8 | Koddan sentezlenen ses efektleri + bağımsız doğrulama testleri | ✅ |
| 9 | Belge görselleri: kapalı nesne + açık evrak | ✅ |
| 10 | Kaşe — önce süs, sonra **gerçek mekanik**: "doğru belgeye kaşe" | ✅ |
| 11 | Plomba (gümrük mührü) mekaniği denendi | ❌ kaldırıldı |
| 12 | Oyun adı ve logo için beyin fırtınası | ⏸ beklemede |

Test sayısı gün içinde **137 → 209** oldu (plomba denemesinde 221'e çıkıp geri indi). Her adım commit'lenip push edildi.

---

## 1. Git: zip klasörünü var olan repoya bağlama

- Proje bu bilgisayara zip olarak gelmişti (git bağlantısı yoktu).
- Çözüm: klasör, GitHub'daki var olan `msaimcsmc2009/GumrukOyun` reposuna (`main` dalı) bağlandı; artık her oturum
  başında `git pull`, değişiklikler anlamlı parçalar halinde commit + push.

## 2. İNCELE modu kilitli başlıyor (zorluk ayarı)

**Sorun (oyunu oynayınca fark ettim):** İlk günler fazla kolaydı. İNCELE'ye basıp iki alanı seçip karar veriyordun, hiç
zorluk kalmıyordu.

**Çözüm:**
- İNCELE oyunun başında **kilitli**. Buton "İNCELE (kilitli)" yazıyor, Space kısayolu çalışmıyor.
- Kilitliyken GEÇME **işaretsiz** verilebiliyor (kuralı ihlal eden araca GEÇME doğru, temiz araca GEÇME hata).
- **Gün sonu özetinde** "İNCELE satın al (60 ₺)" butonu var. Para yetmiyorsa eksik tutarı yazıyor. Alınınca kariyer
  boyunca açık kalıyor, yeni oyunda sıfırlanıyor.
- Bülten, kilitliyken satın alınabileceğini; alındıktan sonraki gün de kurulduğunu duyuruyor.
- **Fiyat 60 ₺ geçici** — kesin fiyat sonra belirlenecek (bekleyen karar).

## 3. Kulübe içinden görünüm + Tartı Fişi

- Kendi çizdiğim şemaya göre ekran 2×2 yeniden kuruldu: sol üst pencere (araç soldan gelir, tartıda durur), sağ üst
  kulübe iç duvarı (sonra **cama** çevrildi), sol alt belge tepsisi, sağ alt **İşlem Alanı**.
- **Belgeler fareyle sürüklenip** İşlem Alanı'na taşınıyor, orada açılıyor; üst üste binebiliyor, tıklanan öne geliyor,
  tepsiye geri sürüklenebiliyor.
- **Araç çıkışı:** GEÇ verilen araç sağdan devam ediyor, GEÇME verilen geldiği yerden (sola) geri dönüyor.
- **Tartı sistemi:** Ayrı bir tartı göstergesi yerine, ağırlık kuralının olduğu günlerde (4. gün+) **Tartı Fişi** belgesi
  geliyor (plaka, ağırlık, tarih, saat). Konşimento'daki beyan edilen ağırlıkla İNCELE ile karşılaştırılıyor (%5 tolerans).

> Bu yerleşim gün içinde iki kez daha değişti; son hâli aşağıda (madde 7).

## 4. Faz 4a — Asset'ler: piksel art, font, ses

### Asset nereden gelecek? (araştırma + kararlar)
- Seçenekler araştırıldı: hazır ücretsiz paketler, kendimiz çizmek, AI.
- **Kararlarım:**
  - **Karma yol**, ama pratikte her şey **koddan üretildi**: Claude'un yazdığı Godot betikleri piksel piksel PNG çiziyor.
  - **Repo herkese açık** → sadece yeniden dağıtılabilir lisanslar (CC0, OFL, atıflı CC-BY). "Yeniden dağıtım yasak"
    paketler kullanılmaz.
  - **AI ile asset üretimi yok.**
  - PP'nin sanatı kopyalanmaz, sadece fikir.
- Staj ağı `kenney.nl` ve `opengameart.org`'u **SSL sertifika hatasıyla** engelliyor (şirket ağı). Sertifika kontrolünü
  kapatmadık (güvenlik). Bu yüzden hazır paket indirilemedi → hepsi koddan.

### Görsel stil kuralları
- **Palet:** Endesga 32 (32 renk). Bir test, palet dışı renk kullanılırsa yakalıyor.
- **Ölçek:** sprite'lar küçük çiziliyor, **×4** büyütülüyor (`GameData.PIXEL_SCALE = 4`), ekran 1920×1080, Nearest filtre.
- **Fontlar (ikisi de OFL):**
  - **Pixelify Sans** → başlıklar, butonlar.
  - **VT323** → plaka, sayı, tarih gibi **değerler**. Sebep: Pixelify'da Z/2, S/8/5 birbirine karışıyordu; plaka
    karşılaştırması yapılan bir oyunda bu ölümcül. Ayrıca Pixelify'da ₺ yok, VT323'te var.
- `scripts/ui/art.gd` (`Art`): sprite yoksa düz renkli placeholder'a düşüyor, oyun hiç kırılmıyor.
- Lisanslar: `assets/LICENSES.md`.

### Sprite üretici
- `tools/sprite_gen/` — headless Godot betiği, **deterministik** (her çalıştırmada byte'ı byte aynı PNG).
- Komut: `GODOT --headless --path . --script res://tools/sprite_gen/generate.gd` → `assets/generated/*.png`.
- Dosyalar: `palette.gd`, `draw.gd`, `vehicles.gd`, `env_art.gd`, `ui_art.gd`, `topdown_art.gd`, `doc_art.gd`, `remap.gd`
  (ileride hazır paket gelirse palete eşlemek için).

### Sesler (koddan sentez)
- Kenney sesleri de indirilemediği için sesler de koddan: `tools/sfx_gen/generate.gd` → 12 WAV
  (44,1 kHz, 16-bit mono, deterministik, tepe < 0,95 yani bozulma yok).
- Sesler: `stamp_pass`, `stamp_reject`, `click`, `paper`, `warning`, `coin`, `barrier`, `engine_arrive`,
  `engine_leave`, `scan`, `inspect_link`, `bell`.
- `scripts/ui/sfx.gd` (`Sfx.play(id)`): 6 oynatıcılı havuz, −9 dB, aynı ses için 70 ms bekleme. **M tuşu = sessiz.**
- **Müzik yok** (PP'nin tekrar eden müzik sorunundan kaçınmak için minimal tutuldu).
- Not: sesler kulakla dinlenmedi; oyunda denge ayarı gerekebilir.

## 5–7. Ekran yerleşiminin son hâli (PP ana ekranının aydınlık uyarlaması)

Gün içinde ekran üç kez evrildi. İki referans verdim: PP'de belgelerin geldiği bölüm ve PP'nin ana ekranı.
İstek: "Bu görüntünün bizim oyuna uyarlanmış hâli, ama karanlık havası olmadan."

**Son yerleşim (1920×1080):**

```
┌───────────────────────────────────────────────────────────┐
│  ÜST ŞERİT (y 0-320): kuşbakışı gümrük sahası              │
│  kuyruk (≤5 araç) → DUR çizgisi → bariyer → çıkış          │
│  giriş şeridi (sağa) / dönüş şeridi (sola)                 │
├──────────────────┬────────────────────────────────────────┤
│ SOL: gişe camı   │ SAĞ: büyük ahşap masa = İşlem Alanı     │
│ yakın plan araç  │ belgeler burada açılır                  │
│ ─ belge yuvası ─ │                         [GEÇ] [GEÇME]  │
│ tezgâh (kapalı   │                          kaşeleri       │
│ belgeler)        │                         [İNCELE] [TARA] │
│ cihaz şeridi     │                                         │
└──────────────────┴────────────────────────────────────────┘
```

- **Üst — kuşbakışı saha (`YardView`):** kuyrukta en fazla 5 araç, kulübe çatısı, DUR çizgisi, bariyer (4 kare animasyon)
  ve lamba, bina çatıları, bayraklar, park, ağaçlar, yolda "GÜMRÜK" yazısı.
  - GEÇ → bariyer kalkar, araç sağa çıkar, bariyer iner.
  - GEÇME → araç dönüş şeridine geçer, aynalanır, sola gider.
- **Sol — gişe:** camın arkasında yanaşmış aracın **yakın planı** (kabin/kapı; sürücü yok). Kamyon/tırda **mühür
  etiketi** görünür ve İNCELE'de tıklanabilir. Altında ahşap **belge yuvası** (belgeler buradan kayarak gelir), altında
  **tezgâh** (gelen belgeler kapalı durur), en altta **cihaz şeridi**: `tarih saat` · `G1/7 A1/8` (gün/araç) ·
  `₺0 H0 U0/2` (günlük para, hata, uyarı).
- **Sağ — masa:** uzun açık renkli tahtalardan ahşap masa (ilk hâli tuğla duvara benziyordu, yeniden çizildi).
- **Bağımsız doğrulama:** test ajanı 7 günlük oyunu baştan sona İNCELE'li ve İNCELE'siz oynattı. Bir hata buldu:
  kamyon/tırın tıklama alanı pencerenin 28 px üstüne taşıyordu → düzeltildi.

## 9. Belge görselleri: kapalı nesne + açık evrak

PP'den iki referans verdim: tezgâhta duran küçük pasaport kapağı ve masaya taşınınca açılan detaylı sayfa.
"Aynısını yapma, referans olsun. Önce internette ücretsiz var mı bak, yoksa kendin yap."

- **Araştırma sonucu:** uygun ücretsiz paket yok. Tek PP tarzı belge paketi ücretli ve açık repoya konamaz; ücretsizler
  sadece genel kâğıt ikonları. → Koddan üretildi (`tools/sprite_gen/doc_art.gd`).
- **Tezgâhta (kapalı) — her belge ayrı, tanınır bir nesne:**

| Belge | Kapalı hâli | Açık hâlinin özelliği |
|---|---|---|
| Giriş İzni | Lacivert cüzdan, **kendi amblemimiz** (bariyer + mühür halkası; gerçek devlet amblemi değil) | Lacivert başlık bandı, damga kutusu, araç türüne göre araç resmi, seri no |
| Konşimento | Kraft zarf | Kahverengi bant, barkod, belge no |
| Kurallar | Kırmızı spiralli kitapçık | Kırmızı bant, spiral sol kenarda (ortada olsa yazıyı bozardı) |
| Ruhsat | Yeşil laminasyonlu kart | Çip + hologram |
| Tartı Fişi | İnce makbuz şeridi | Tırtıklı kenarlı beyaz makbuz |
| X-Ray | Koyu mavi film | Koyu zemin üstünde açık renk, okunur yazı |

- Hangi gün hangi belgeler geliyor: G1 Giriş İzni + Konşimento → G2-3 + Kurallar → G4 + Tartı Fişi → G5-6 + X-Ray
  (TARA'dan sonra) → G7 + Ruhsat (6 belgenin hepsi).

## 10. Kaşe: süsten mekaniğe

### Aşama 1 — Görsel kaşe (yetersiz bulundu)
- GEÇ/GEÇME butonuna basınca açık Giriş İzni'nin damga kutusuna yeşil "GEÇ" / kırmızı "GEÇME" mürekkebi basılıyordu,
  belgeler 0,6 sn masada kalıyordu.
- **Değerlendirmem:** "Güzel oldu ama oyuna bir şey katmadı, sadece görünüş. PP'de kaşeyi kendin oturtup basıyorsun.
  Oyuncuya bir şey yaptıracak bir kaşe sistemi olsun ama PP'den çalınmış gibi olmasın."

### İki fikir önerildi
1. **Doğru belgeye kaşe** → seçildi.
2. **Plomba (gümrük mührü)** → denendi, kaldırıldı (madde 11).

### Aşama 2 — "Doğru belgeye kaşe" (son hâl, oyunda)
- **GEÇ/GEÇME butonları kalktı.** Masanın sağ üstünde iki **fiziksel, saplı lastik kaşe** var (yeşil GEÇ, kırmızı GEÇME).
- Kaşeyi fareyle tutup **masada açık** bir belgenin üstüne bırakıyorsun; mürekkep **bıraktığın yere** basılıyor.
  (PP'den fark: PP'de kaşe kolu sabit konumda basar.)
- Kapalı belgeye, boş masaya ya da pencereye bırakırsan hiçbir şey olmaz, kaşe yerine döner.
- **Asıl yenilik — hangi belgeye kaşe basılacağı bir kural:**

| Gün | Araba | Kamyon / Tır |
|---|---|---|
| 1 | Giriş İzni | Giriş İzni |
| 2+ | Giriş İzni | **Konşimento** (kaşe yükü onaylar) |
| 4+ (Tartı Fişi günleri) | + Tartı Fişi | + Tartı Fişi |

- İlk bastığın kaşe **kararı kilitler**, karşı kaşe söner. Gereken tüm belgeler kaşelenince araç gider.
- **Yanlış belgeye kaşe = "usul hatası":** normal uyarı/ceza kuralı (2 cezasız, sonra −5 ₺), araç başına en fazla 1 ceza.
  Kararın doğruluğunu etkilemez.
- İNCELE satın alındıysa GEÇME kaşesi yine en az bir işaretli tutarsızlık istiyor.
- Bülten ve Kurallar kitapçığı o günün kaşe kuralını yazıyor.
- Kod: `scripts/logic/stamp_rules.gd` (`StampRules`), `scripts/ui/stamp_tool.gd` (`StampTool`),
  `DayRules.stamp_by_type / stamp_slip` (gün dosyalarında, kod değişmeden ayarlanabilir), `DayState.procedure_error()`.
- Bilinen: mürekkep alan değerlerinin üstüne binebiliyor (tasarım gereği); sönük kaşe düşük kontrastlı; gerçek fareyle
  elle denenmesi gerekiyor.

## 11. Plomba (gümrük mührü) — denendi, kaldırıldı

- **Gerçek hayatta:** Kamyon/tır yük kapısına takılan, numaralı, kırılmadan açılamayan güvenlik mührü. Gümrük, geçen
  araca kendi mührünü takar.
- **Denenen mekanik:** GEÇ alan kamyon/tır için masada **Mühür Kutusu** açılıyor, 4 plomba (1 doğru seri + 3 benzer
  sahte: GM-18'e karşı GM-81, GM-19, GM-17). Doğru plombayı penceredeki aracın yük kapısına sürüklüyorsun. Yanlış seri =
  usul hatası. Günün serisi bültende.
- "Görüp karar vermem için ilk günden ekle, geri alınabilir olsun" dedim → tek anahtarla (`GameData.SEAL_FEATURE`)
  kapatılabilir ve **ayrı commit** (`59bf55c`) olarak eklendi.
- Denedikten sonra **"eklediğin gibi kaldır"** → commit geri alındı (`975e391`), oyun kaşe sistemi hâline birebir döndü.
- **Ders:** Deneme amaçlı özellikleri ayrı commit + açma/kapama anahtarıyla eklemek, vazgeçmeyi çok kolaylaştırdı.

## 12. Oyun adı ve logo (beklemede)

- Kural: İngilizce olacak; **var olan bir oyunun adı alınamaz**; logo ad kesinleşmeden yapılmayacak.
- Elenenler: Türkçe adlar (GEÇME!, Mühür, Son Kapı, Bariyer…), *Nothing to Declare* ve *Borderline* (aynı adda oyun
  var), Clearance, Lane 7, Weighbridge, Border Shift, Manifest, Stamped, Hold the Line, Last Gate, Fine Print.
- Son öneriler (henüz yorum yok): **Stampline, Lanekeeper, Waybill, Haulpass, Sealcheck, Five Percent.**
- Kimlik taslağı: tek şeritli kulübede gümrük memuru, "kapıdaki son göz", ciddi ama abartısız ton, Türk gümrüğü havası,
  gerçek yer/siyaset yok.

---

## Bekleyen kararlar / sonraki adımlar

- [ ] **Oyun adı + piksel logo**
- [ ] **İNCELE fiyatı** (şu an geçici 60 ₺)
- [ ] **Para göstergesi:** cihaz şeridindeki "₺" sadece günün kazancı, toplam kasa değil (her sabah 0'dan başlıyor;
      "para gelmiyor" sandım). "Kasa ₺X · Bugün +Y" önerildi; şimdilik **dokunulmayacak**.
- [ ] **Sürücü ve belge uzatan el** fikri (şimdilik sadece araç görünüyor)
- [ ] Kaşe sistemini gerçek fareyle oynayıp hissini değerlendirmek
- [ ] Ses dengesini oyunda dinleyip ayarlamak
- [ ] Faz 4'ün kalanı: kayıt/yükleme, ana menü + Credits ekranı
- [ ] Kozmetik: yakın plan araba hafif kırpılıyor, kuşbakışı araçlar az detaylı, 6 belge masada/tezgâhta üst üste biniyor

## Teknik notlar / öğrenilenler

- **Godot editörü `.md` dosyalarını bozuyor:** Godot'ta açık kalan `.md` dosyalarının girintilerini kaydederken sekmeye
  çeviriyor. Çözüm: `.md` sekmelerini Godot'ta kapatmak.
- **Şirket ağı SSL engeli:** kenney.nl, opengameart.org, itch.io sayfaları sertifika hatası veriyor. Sertifika denetimi
  kapatılmamalı; asset'leri evde indirmek ya da koddan üretmek.
- **Deterministik üretim:** sprite ve ses üreticileri her çalıştırmada aynı dosyayı üretiyor → git'te gereksiz fark yok,
  sonuçlar tekrarlanabilir.
- **Test kültürü:** 137 → 209 test. Her büyük değişiklikten sonra headless testler + açılış kontrolü + ekran görüntüsü.
  Bağımsız test ajanı gerçek hatalar yakaladı.
- **Komutlar:**
  - Test: `GODOT --headless --path . --script res://tests/run_tests.gd` (çıkış 0 = geçti)
  - Sprite: `GODOT --headless --path . --script res://tools/sprite_gen/generate.gd`
  - Ses: `GODOT --headless --path . --script res://tools/sfx_gen/generate.gd`
  - Komut satırından çalıştırırken `BECKETT_ENABLE=0` (açık editördeki Godot MCP ile port çakışmasın).

## Günün commit'leri (eskiden yeniye)

| Commit | Açıklama |
|---|---|
| `a349db6` | Backlog: ilk günlerde İNCELE'yi kaldırma geri bildirimi |
| `5f1c7a9` | Kulübe içinden görünüm: 2×2 yerleşim, belge tepsisi, sürükle-bırak, Tartı Fişi |
| `a27e804` | Sağ üst bölme kulübe camı oldu |
| `1617526` | İNCELE kilitli başlar, gün sonunda satın alınır (geçici 60 ₺) |
| `fd3dfed` | Faz 4a görsel: koddan piksel art, Pixelify Sans + VT323, asset altyapısı |
| `ebb1a76` | Gümrük sahası: yakın plan araç, kanopi, bariyer, kuyruk, bina, çit |
| `ac6ece6` | Backlog: oyun adı ve logo beklemede |
| `d864d63` | Sol sütun: cam, belge yuvası, ahşap tezgâh |
| `756532e` | Yeni ana yerleşim: kuşbakışı saha, gişe + cihaz şeridi, büyük masa |
| `acd2205` | Faz 4a dokümanları |
| `158c0a0` | Koddan sesler, bağımsız yerleşim testleri, İNCELE alanı düzeltmesi |
| `aaec593` | Belge görselleri: kapalı nesneler, açık evrak |
| `b353304` | GEÇ/GEÇME kaşesi açık Giriş İzni'ne basılır (görsel) |
| `b00beac` | **Kaşe sistemi:** sürüklenen kaşeler, doğru belgeye kaşe kuralı, usul hatası |
| `59bf55c` | Plomba denemesi |
| `975e391` | Plomba kaldırıldı |

## İlgili

- [[GümrükOyun]] · [[Papers, Please]] · [[Godot]] · [[Pixel Art]] · [[Claude Code]]
