# GümrükOyun — Papers, Please İncelemesi ve Geliştirme Planı

> Onay: 2026-12-04. Uygulama faz faz yapılır; her fazın ilerlemesi `backlog.md`'de takip edilir.

## Context

Kullanıcı, oyunun referansı olan **Papers, Please**'in iyi yaptıklarını ve eksiklerini, bunlardan bizim
oyunumuza nelerin alınabileceğini öğrenmek ve buna göre bir yol haritası istiyor. Mevcut durum:

- Ekran kullanıcının çizimine göre kuruldu: üstte sahne (araç soldan gelir, kulübede oyuncu), altta boş
  **İşlem Alanı** (`scripts/ui/main.gd`).
- Oyun mantığı hazır ama ekrana bağlı değil: `scripts/data/game_data.gd` (GameData), `scripts/logic/`
  (VehicleCase, RuleChecker, CaseGenerator, DayState) + 65 headless test (`tests/`).
- Görseller placeholder; asset'ler kullanıcıdan gelecek.

Kapsam ölçülü tutulacak: özellik yığmak değil, çekirdek döngüyü sağlamlaştırıp her gün biraz
zorlaştırmak. Papers, Please'ten **yalnızca mekanik** alınır; isim, karakter, hikâye ve görsel kimlik özgün kalır.

---

## 1. Papers, Please'te ne var?

| Alan | Ne yapılmış |
|---|---|
| Çekirdek döngü | Başvuran gelir → belgeleri masaya bırakır → oyuncu kurallarla karşılaştırır → ONAY/RET damgası → sıradaki |
| Kural kitabı | Her gün **yeni kural/belge** eklenir. Kural kitabı sayfa sayfa büyür, oyun yavaş yavaş zorlaşır |
| İnceleme modu | İki alana (ör. belgedeki tarih ↔ bugünün tarihi) tıklanınca tutarsızlık işaretlenir, ardından sorgu açılır |
| Araçlar | Parmak izi karşılaştırma, vücut tarayıcı (X-ray), ağırlık kontrolü, eksik belge isteme, gözaltı |
| Masa fizikselliği | Belgeler sürüklenir, üst üste konur, masa dar (bilinçli baskı), belgeler geri verilir |
| Zaman baskısı | Gün saatle sınırlı. Ne kadar çok doğru kişi geçirirsen o kadar çok para |
| Hata sistemi | Hatalar "uyarı" (citation) olarak gelir: günde ilk 2 uyarı cezasız, sonrası maaştan kesilir |
| Ekonomi + ahlak | Gün sonunda kira, yemek, ısınma, ilaç gibi aile masrafları. Rüşvet ve ahlaki ikilemler |
| Hikâye | Tekrar gelen karakterler, gizli örgüt, saldırılar, 20 farklı son |
| Diğer | Kulübe yükseltmeleri (kısayollar), gün başı gazetesi, sonsuz mod |

## 2. Neleri yapmamış ya da zayıf kalmış?

- **Geç oyunda tekrar:** Kritikler ve oyuncular ikinci yarıda döngünün monotonlaştığını söylüyor. Çeşitliliği
  büyük ölçüde günlük kural değişimi taşıyor.
- **Müzik ve ses tekrarı:** En çok şikâyet edilen nokta.
- **Dar masa:** Bilinçli bir tasarım, ama belge sayısı arttıkça sürükle-yerleştir hantallaşıyor.
- **Tek tür "nesne":** Sadece insan ve kâğıt var. Fiziksel bir şeyi tartma veya tarama sınırlı.
  → **Bizim farkımız:** araç + yük. Tartı, X-ray ve konteyner mühürü doğal mekanikler.
- **Hatayı geç öğrenme:** Hata, uyarı kâğıdıyla anında bildiriliyor ama neden yanlış olduğu kısa geçiliyor.
  Öğrenme eğrisi sert.
- **Erişilebilirlik / zorluk ayarı yok:** Hikâye modunda tek zorluk var.

## 3. Bizim oyuna ne alıyoruz? (karar)

**Alınacaklar:**
1. Günlük **kural ilerlemesi**: 1. gün az kural, her gün bir yeni kontrol. En önemli çeşitlilik kaynağı.
2. **İnceleme modu**: iki alanı seçip tutarsızlık işaretleme. RET verirken neden seçmek de buna bağlı.
3. **Uyarı/ceza sistemi**: günde 2 uyarı cezasız, sonrası kesinti. Hata nedeni açıkça gösterilir
   (PP'nin zayıf yanını düzeltir).
4. **Zaman + para baskısı**: saat akar, doğru geçen araç başına para.
5. **Gün sonu özeti**: basit gelir/gider. Aile masrafı yerine şimdilik sadece "günlük gider".
6. **Araca özgü kontroller** (PP'de olmayan, bizim kimliğimiz): plaka, tartı ↔ beyan ağırlığı, yük türü,
   X-ray, sonradan konteyner mühürü ve araç ruhsatı.
7. **Sahne geri bildirimi**: GEÇ → araç sağa gider, GEÇME → araç geri döner (sola). Ekrandaki sahnenin işlevi.

**Şimdilik alınmayacaklar** (sonra düşünülebilir): hikâye/karakterler/çoklu son, rüşvet, aile, sorgu
diyaloğu, gözaltı, kulübe yükseltmeleri, köpek, sonsuz mod.

---

## 4. Yol haritası

Her faz bitince: testler geçer, ekran görüntüsüyle kontrol edilir, commit'lenir. Uygulamayı `kodlama-ajani`,
doğrulamayı `test-ajani` yapar, orkestratör denetler.

### Faz 1 — Çekirdek döngüyü İşlem Alanı'na bağla
Amaç: mevcut mantıkla tek günlük oynanabilir döngü, yeni ekran yerleşiminde.

> **Kapsam değişikliği (kullanıcı kararı, 2026-12-09):** MVP'de **yalnızca plaka** kontrol edilir.
> Plaka, **Giriş İzni ↔ Konşimento** arasında karşılaştırılır (araç üstünde plaka gösterilmez).
> X-Ray, tartı/ağırlık toleransı, izin tarihi ve yasaklı yük MVP'den çıkarıldı. **Kodları ve testleri
> silinmez, kapalı tutulur**; Faz 3'te günlük kural ilerlemesiyle açılır.

- **Aktif kural mekanizması:** `RuleChecker` ve `CaseGenerator` bir "aktif kurallar" listesi alır.
  MVP'de liste yalnızca plaka kuralıdır: generator yalnızca plaka tutarsızlığı üretir (~%50 temiz),
  checker plakayı izin ↔ konşimento olarak kontrol eder. Tüm kurallar açıkken eski davranış (ve 65 test) aynen
  korunur. Faz 3'teki `DayRules` Resource'u bu listenin üstüne kurulur.
- Araç sahneye gelip durunca İşlem Alanı'nda iki belge **kart** olarak gösterilir. Yerleşim sabit,
  sürükleme yok: **Giriş İzni** (sürücü, plaka) ve **Konşimento** (plaka).
- İşlem Alanı'nda **GEÇ / GEÇME** damgaları ve küçük bir bilgi satırı (saat, araç x/8, para, hata).
- Karar sonrası araç sağa çıkar (GEÇ) ya da sola geri döner (GEÇME), sıradaki araç soldan gelir.
- Gün sonu özeti (mevcut özet mantığı) İşlem Alanı'nın üstüne açılır.
- ~~X-Ray "Tara" butonu~~, ~~tartı ağırlığı~~, ~~Kurallar özeti kartı~~: MVP'de yok (Faz 3).
- **Yeniden kullanılacaklar:** `DayState.start/submit_decision/tick`, `RuleChecker.check/reasons_to_text`,
  `CaseGenerator.generate_day`, `GameData.format_*`. Eski UI'daki belge içerikleri git geçmişinden
  (`c880959` → `scripts/ui/main.gd` `_build_*_doc`) uyarlanır.
- **Dosyalar:** `scripts/ui/main.gd` (sahne + akış), yeni `scripts/ui/work_area.gd` (kartlar, damgalar),
  yeni `scripts/ui/document_card.gd` (tek belge kartı. Sprite'a geçişte değişecek tek yer).

### Faz 2 — İnceleme modu + uyarı sistemi
- İnceleme modu: "İncele" tuşu/butonu → iki alana tıkla (ör. sahnedeki plaka ↔ izindeki plaka, tartı ↔
  beyan ağırlığı) → eşleşmiyorsa iki alan kırmızı çizgiyle bağlanır ve "Tutarsızlık: plaka" etiketi çıkar.
  Eşleşiyorsa "Tutarlı" yazar.
- GEÇME damgası için en az bir tutarsızlık işaretlenmiş olmalı. İşaretlenen neden, ret nedeni olarak kaydedilir.
- **Karar (2026-12-10):** İNCELE başlangıçta kilitli, gün sonu özetinden satın alınır (`GameData.INSPECT_PRICE`, geçici 60 ₺); kilitliyken GEÇME işaretsiz verilir, alınınca GEÇME işaret ister.
- Uyarı sistemi: yanlış kararda "UYARI: <neden>" bildirimi. Günde ilk 2 uyarı cezasız, sonrası −5 ₺.
- **Mantık:** `RuleChecker`'a alan çifti karşılaştırma (`compare(field_a, field_b) -> reason|null`),
  `DayState`'e uyarı sayacı ve ceza eşiği. Bunlara test eklenir.

### Faz 3 — Günler ve kural ilerlemesi
- Çoklu gün: gün sonu → sonraki gün. Para günler arasında taşınır, günlük gider düşülür.
  Para 0'ın altında 2 gün kalırsa oyun biter.
- Gün başında "Gümrük Bülteni" kartı: o günün yeni kuralı.
- Örnek ilerleme (data-driven, `Resource` ile tanımlanır, kod değişmeden ayarlanabilir):
  1. gün: plaka + izin tarihi
  2. gün: + yasaklı yük türü
  3. gün: + tartı/ağırlık toleransı
  4. gün: + X-Ray
  5. gün: + konteyner mühür numarası (konşimento ↔ araç)
  6. gün: + araç ruhsatı (araç türü/plaka)
- `CaseGenerator` yalnızca o gün aktif kurallardan tutarsızlık üretir.
- **Uygulama kararları (orkestratör, 2026-12-09; MVP kararıyla 1. gün yalnız plaka):**
  1. gün plaka · 2. + izin tarihi · 3. + yasaklı yük · 4. + ağırlık (tartı sahnede) · 5. + X-Ray ·
  6. + konteyner mühür no (konşimento ↔ araç üstündeki mühür etiketi) · 7. + araç ruhsatı (ruhsat plaka ↔ izin,
  ruhsat araç türü ↔ sahnedeki araç). 7. gün bitince "Oyun tamamlandı" ekranı. Günde 8 araç. Günlük gider **40 ₺** (test-ajani gözlemi: 30 ₺ ile oynayarak iflas imkânsızdı; 40 ₺ ile 4/8 doğru = −10 ₺, iki kötü gün iflas).
- **Dosyalar:** yeni `scripts/logic/day_rules.gd` (Resource: aktif kurallar), `data/days/day_01.tres`…;
  `CaseGenerator` ve `RuleChecker` aktif kurallara göre filtrelenir; `DayState` → çoklu gün için
  `CareerState` (para, gün no). İlgili skill'ler: `resource-pattern`, `save-load`, `state-machine`.

### Faz 4 — Cila (asset'ler geldikçe)
- ~~Placeholder'ları sprite'larla değiştirme~~ **Yapıldı (2026-12-10, Faz 4a):** kullanıcı kararıyla sprite'lar
  koddan üretiliyor (`tools/sprite_gen/`, Endesga 32, ×4). Ekran PP ana ekranının aydınlık uyarlaması: üstte kuşbakışı
  gümrük sahası, sol altta gişe + tezgâh + cihaz şeridi, sağ altta masa (ayrıntı `notes.md`).
- Basit sesler (damga, araç, uyarı) — koddan sentez (`tools/sfx_gen/`, 2026-12-10'da başlandı). Müzik yok/minimal.
- Kayıt/yükleme **yapıldı (2026-12-11):** `SaveSystem`, `user://save.cfg`. Ana menü + Krediler + Esc duraklatma **yapıldı (2026-12-11)**.
- Bekleyen kullanıcı kararları (`backlog.md`): oyunun İngilizce adı + piksel logo, İNCELE fiyatı, sürücü/el fikri.

---

## 5. Doğrulama (her faz için)
- `GODOT --headless --path . --script res://tests/run_tests.gd` → çıkış 0. Yeni mantık için yeni testler
  (`tests/test_*.gd`, `extends "res://tests/base_test.gd"`).
- `GODOT --headless --path . --quit-after 120` → `SCRIPT ERROR` yok.
- `--write-movie` ile 1920×1080 ekran görüntüleri, sahne ve İşlem Alanı'nın göz kontrolü.
- Faz 1 ve 3 sonunda programatik tam gün oynatma (8 araç → özet). İsteğe bağlı Beckett MCP ile
  `play_scene` + `screenshot`.

## 6. Kaynaklar
- [Game Developer — Designing the bleak genius of Papers, Please](https://www.gamedeveloper.com/design/designing-the-bleak-genius-of-i-papers-please-i-)
- [GDC 2015 Narrative Review — Papers, Please (PDF)](https://media.gdcvault.com/gdc2015/GameNarrativeReview/Skaggs_PapersPlease.pdf)
- [Game Studies — Morrissette, Papers, Please analizi](https://gamestudies.org/1701/articles/morrissette)
- [gamevironments — Discrepancy Detected](https://journals.suub.uni-bremen.de/index.php/gamevironments/article/view/87)
- [Giant Bomb wiki — Papers, Please](https://www.giantbomb.com/games/3030-41931/)
- [Electron Dance — Papers, Please](https://www.electrondance.com/counterweight-7-papers-please/)
- [Metacritic kullanıcı yorumları](https://legacy.prod.metacritic.com/game/pc/papers-please/user-reviews)
- [Contraband Police — araç inceleme benzeri (RAWG)](https://rawg.io/games/contraband-police)
