# GümrükOyun — Oyun Tasarım Notları

## Konsept

- Oyuncu bir **gümrük memuru**: sınır kapısında, oturduğu yerden (masasından) gümrük kontrolü yapar.
- Gümrüğe sırayla **araçlar** gelir: araba, tır, kamyon vb.
- Oyuncu her aracın bilgilerini kontrol eder ve karar verir:
  - Bilgiler **doğruysa → GEÇ** (onay)
  - Bilgiler **yanlış / tutarsızsa → GEÇME** (ret)

## Referans Oyun

- Oynanış referansı: **Papers, Please**
  - Belgeleri incele, kurallarla karşılaştır, tutarsızlığı bul, onayla/reddet döngüsü.
  - Fark: Papers, Please'de insanların pasaportları kontrol edilir; bu oyunda **araçlar ve yükleri** kontrol edilir.
- Referans yalnızca oynanış mekaniği içindir; isimler, karakterler, çizimler ve görsel kimlik oyuna özgün olacak.

## Görsel Stil

- **2D**
- **Piksel art** (Papers, Please benzeri piksel perspektif)
- **Ton (kullanıcı, 2026-12-10):** aydınlık, gün ışığı, sıcak renkler; PP'nin karanlık/gri havası **yok**.
- **Asset yolu (kullanıcı kararı, 2026-12-10):** sprite'lar ve sesler Claude'un yazdığı Godot betikleriyle koddan
  üretilir (`tools/sprite_gen/`, `tools/sfx_gen/`; deterministik). Palet **Endesga 32**, sprite ölçeği **×4**
  (`GameData.PIXEL_SCALE`). Font: başlık/buton **Pixelify Sans**, plaka/sayı/tarih değerleri **VT323** (Pixelify'da
  Z/2, S/8 karışıyor). Depo herkese açık → yalnız yeniden dağıtılabilir lisanslar (`assets/LICENSES.md`). AI ile asset
  üretimi yok. Ayrıntı: `references/arastirma-gorsel-ve-asset.md`.

## Kontrol Edilecek Bilgiler

Oyuncunun araç başına kontrol ettiği bilgiler (liste genişletilebilir):

- **Plaka**
- **Yük ağırlığı** (ör. tartıdaki ağırlık ↔ belgede yazan ağırlık)
- **Yükün türü** (belgede beyan edilen ↔ gerçekte taşınan)
- vb. (ileride eklenecek)

## Ekranlar ve Görsel Referanslar

Görseller `references/` klasöründe. Hepsi **referanstır, oyunun gerçek görünümü değildir.**

### 1. Oyuncunun masası — `references/01-oyuncu-masasi.png`

- Sol tarafta belge paneli; dikey sekmelerle belgeler arasında geçiş
  (referansta: Entry Permit, Regulations, Shipping Bill, X-Ray, Dog).
- Belgede sürücü bilgileri (isim, yaş, cinsiyet, son geçerlilik tarihi, fotoğraf).
- Onay / ret damgaları.
- Sağ tarafta tartı üzerindeki araç; plaka, tartı ağırlığı göstergesi, yanında görevli.
- Üst bilgi çubuğu: tarih, plaka, saat, para, günlük araç sayacı (ör. 12/16), hata sayacı.

### 2. Araç inceleme ekranı — `references/02-arac-inceleme-ekrani.png`

- Papers, Please tarzı masa: belgeler masaya sürüklenip açılır, üst üste konur ve karşılaştırılır.
- Belgeler arasındaki tutarsızlıklar işaretlenip sorgulanabilir.

### 3. Araç inceleme (X-Ray) — `references/03-arac-inceleme-xray.png`

- X-Ray sekmesi: butona basınca tarama yapılır.
- Tarama sonucunda yükün içindeki yasak eşya gösterilir (ör. "Illegal item was found").

## Teknoloji

- **Godot 4.7.2, GDScript** (detay: `CLAUDE.md` → Teknoloji)
- **Çözünürlük:** 1920×1080, piksel art için `nearest` doku filtresi, `canvas_items` stretch, oran korunur.
- **Asset'ler:** koddan üretilen sprite'lar (`assets/generated/`), `scripts/ui/art.gd` (`Art.tex`) ile yüklenir;
  dosya yoksa placeholder'a (düz renkli kutu) düşülür. Bkz. "Görsel Stil".

## MVP Kapsamı (şu anki hedef)

Amaç: oynanabilir **tek günlük** prototip. Detaylar MVP'den sonra belirlenecek. Aşağıdakiler **MVP varsayımlarıdır**,
istenirse değişir.

- **Gün:** 8 araç, gün saati 08:00'den akar (oyun içinde 1 sn = 1 dk), 17:00'de ya da araçlar bitince gün biter.
- **Ekran yerleşimi (2026-12-10, son hâl; kullanıcının verdiği Papers, Please ana ekranı referansının aydınlık
  uyarlaması, karanlık hava yok; önceki 2×2 çizimlerin yerine geçer):** 1920×1080, sprite'lar ×4.
  - **Üst şerit (y 0-320, tam genişlik): kuşbakışı gümrük sahası** (`scripts/ui/yard_view.gd`). Solda bekleyen araç
	kuyruğu (en fazla 5, günün kalan araçları), kulübemizin çatısı (sol sütunun üstü), DUR çizgisi, bariyer ve şerit
	lambası; giriş ve dönüş şeritleri; bina çatıları, bayraklar, park yeri, ağaçlar, yola boyalı "GÜMRÜK". Araç DUR
	çizgisinde durur. **GEÇ: bariyer kalkar, araç sağa çıkar. GEÇME: araç dönüş şeridine geçip sola döner.**
  - **Sol alt (x 0-608): gişe.** Pencere (y 320-760): camın arkasında yanaşmış aracın yakın planı (sürücü yok; mühür
	etiketi ve araç gövdesi İNCELE hedefi; ağırlık günlerinde zeminde TARTI). Belge yuvası (y 760-840). Tezgâh: araç
	durunca kapalı belgeler yuvadan kayarak gelir. En altta cihaz şeridi (`scripts/ui/device_strip.gd`): tarih+saat,
	gün/araç, para/hata/uyarı dijital ekranları.
  - **Sağ alt (x 608-1920, y 320-1080): masa = İşlem Alanı.** Oyuncu belgeleri **fareyle sürükleyerek** tezgâhtan
	masaya taşır; orada açık/tam boy görünür, serbestçe yerleşir, üst üste binebilir, tıklanan öne gelir. Geri
	tezgâha da sürüklenebilir (dönen belgenin alanları İNCELE hedefi olmaktan çıkar, bağlı işaretler silinir).
	**İNCELE yalnızca masadaki belgelerin alanlarıyla çalışır** (pencerede araç gövdesi ve mühür etiketi ilgili
	kurallarda hedef kalır). GEÇ / GEÇME / İNCELE / TARA masanın sağ kenarında. Bülten, gün sonu özeti ve oyun sonu
	panelleri masa bölgesinde. Kod: `scripts/ui/document_desk.gd`, `document_card.gd`, `work_area.gd`.
  - **Tartı = "Tartı Fişi" belgesi (kullanıcı kararı).** Ağırlık kuralı aktif günlerde (4. gün ve sonrası) eski tartı
	göstergesi yoktur; tartı bir belge üretir: plaka, tartılan (gerçek) ağırlık, tarih, saat. Fiş de tepsiye gelir,
	İşlem Alanı'na taşınır ve Konşimento'daki beyan ağırlığıyla İNCELE ile bağlanır (tolerans: tam %5 sapma ihlal
	değil). Ağırlık kuralı kapalı günlerde fiş gelmez. (`RuleChecker.FIELD_SLIP_WEIGHT` = eski `scene.scale` kimliği.)
  - Çizimde olmayan büyük öğe eklenmez; görseller placeholder, her parça ayrı node.
- **Tek kontrol: plaka (kullanıcı kararı, 2026-12-09).** MVP'de yalnızca plaka kontrol edilir.
  - **Belgeler (İşlem Alanı'nda kart):** **Giriş İzni** (sürücü adı, plaka) ve **Konşimento** (plaka).
  - Oyuncu iki belgedeki plakayı karşılaştırır: aynıysa **GEÇ**, farklıysa **GEÇME**. Aracın üstünde plaka
	gösterilmez; karşılaştırma yalnızca iki belge arasındadır.
  - Araçların ~%50'si temiz, kalanında iki belgedeki plaka farklı.
- **MVP'den çıkarılanlar (kodda duruyor, kapalı):** X-Ray tarama, tartı/ağırlık toleransı, izin son geçerlilik
  tarihi, yasaklı yük. Mantıkları ve testleri `scripts/logic/` + `tests/` içinde korunur; `plan.md` Faz 3'te
  günlük kural ilerlemesiyle tek tek açılacak.
- _(Önceki MVP'de belgeler: Kurallar, Giriş İzni, Konşimento, X-Ray sekmeleri ve 5 tutarsızlık türü vardı;
  commit `c880959`.)_
- **Puan:** doğru karar +10 ₺, yanlış karar = hata (+1 hata, −5 ₺). Gün sonunda özet ekranı + "Yeniden başla".
- **MVP dışında:** sürükle-bırak masa, köpek, sorgu, hikâye, ses, kayıt, çoklu gün.

## İNCELE Satın Alma (karar: 2026-12-10)

- Oyun İNCELE (Space) olmadan başlar; ilk günler kullanıcı geri bildirimiyle çok kolaydı. Oyuncu para biriktirip İNCELE'yi **gün sonu özeti ekranındaki** "İNCELE satın al" düğmesinden alır; alınca kariyer boyunca (yeni oyuna kadar) açık kalır.
- Fiyat geçici: 60 ₺ (`GameData.INSPECT_PRICE`, ayrıntı sonra). Satın alma end_day'den sonra yapılır (gider zaten düşülmüş paradan); oyun sonu ekranında yok.
- Kilitliyken GEÇME doğrudan verilir (temiz araca GEÇME = yanlış karar); açıkken GEÇME işaretli tutarsızlık ister. Bülten kilitliyken satın alınabileceğini duyurur, alınan günden sonraki ilk gün kurulum notu gösterir.

## Açık Sorular / Henüz Belirlenmedi

- Gün yapısı, puanlama, para sistemi, ceza sistemi
- Belge türlerinin tam listesi ve kurallar
- Hikâye / ülke / dönem

## Kaşe Sistemi (karar: 2026-12-10)

Kullanıcı: kaşe yalnız görüntü olmasın, oyuncudan iş istesin; PP'den çalınmış gibi de olmasın. Seçilen: **"Doğru belgeye kaşe"**.
- GEÇ/GEÇME butonları kalkar; masada iki fiziksel kaşe (yeşil GEÇ, kırmızı GEÇME) durur. Oyuncu kaşeyi sürükleyip
  **masada açık** bir belgenin üstüne bırakır; mürekkep bırakılan yere basılır (PP'deki sabit kaşe kolundan farkı).
- **Hangi belgeye kaşe basılacağı kuraldır** (bülten + Kurallar kitapçığı duyurur):
  Gün 1: her araç → Giriş İzni. Gün 2+: Kamyon/Tır → Konşimento (araba yine Giriş İzni). Gün 4+ (Tartı Fişi): Tartı
  Fişi de kaşelenir.
- İlk kaşe kararı belirler; gereken tüm belgeler aynı kararla kaşelenince araç gider. Gerekmeyen belgeye kaşe = usul
  hatası (uyarı, normal uyarı/ceza kuralıyla). Zıt kaşe sonradan basılamaz.
- İNCELE açıksa GEÇME kaşesi yine işaretli tutarsızlık ister.
- İleride (Fikir 2, onay bekliyor): geçen kamyon/tıra numaralı gümrük mührü (plomba) takma.

## Plomba / Gümrük Mührü — denendi, kaldırıldı (2026-12-10)

GEÇ alan kamyon/tıra doğru seri plombayı yük kapısına takma mekaniği denendi (commit `59bf55c`), kullanıcı oynadıktan
sonra "eklediğin gibi kaldır" dedi → revert edildi. Kullanıcı tekrar istemedikçe önerme.

## Kayıt Sistemi (2026-12-11)

- Kariyer `user://save.cfg`'de tutulur (`scripts/logic/save_system.gd`). Her cihazın kendi kaydı olur; kayıtlar
  cihazlar arasında taşınmaz. Taşımak gerekirse: elle kopyalama ya da (Steam'e çıkarsa) Steam Cloud.
- ⚠️ **Oyunun adı kesinleşince kullanıcıya hatırlat:** Kayıt klasörünün adı `project.godot` →
  `application/config/name`'den gelir (şu an "GümrükOyun"). Ad değişirse oyuncuların kayıt klasörü de değişir ve
  eski kayıtlar görünmez olur. Ad seçilince ve **ilk dışa aktarımdan (export) önce**
  `application/config/use_custom_user_dir=true` + `application/config/custom_user_dir_name="<sabit klasör adı>"`
  ile klasör adını sabitle. Böylece oyunun görünen adı sonradan değişse bile kayıt yeri değişmez.
