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
- **Asset'ler:** Kullanıcı ileride gönderecek. O zamana kadar her şey **placeholder** (düz renkli kutular +
  yazı). Kod, görsellerin sonradan kolayca takılacağı şekilde ayrık tutulur.

## MVP Kapsamı (şu anki hedef)

Amaç: oynanabilir **tek günlük** prototip. Detaylar MVP'den sonra belirlenecek. Aşağıdakiler **MVP varsayımlarıdır**,
istenirse değişir.

- **Gün:** 8 araç, gün saati 08:00'den akar (oyun içinde 1 sn = 1 dk), 17:00'de ya da araçlar bitince gün biter.
- **Ekran yerleşimi (kullanıcının yeni çizimi, 2026-12-10; eski 2026-12-04 çiziminin yerine geçer):**
  Oyuncu artık kulübenin **içinden** bakar (birinci şahıs). Ekran 2×2 bölme: sol sütun dar (672 px), sağ sütun
  geniş; üst satır 460 px, alt satır 620 px (1920×1080).
  - **Sol üst: dış görünüm / pencere.** Kırpan bir çerçeve içinde araç soldan gelir ve **tartı platformunun**
    üstünde durur (platform her gün çizilir; ağırlık kuralı yoksa yalnız zemin gibi durur, kuralla birlikte "TARTI"
    yazısı çıkar). **GEÇ: araç sağa, camın arkasından geçip çıkar; GEÇME: araç geldiği yere, sola geri döner.**
  - **Sağ üst: kulübenin camı** (kullanıcı kararı, 2026-12-10; önce iç duvardı). Dış görünüm (gökyüzü, tepeler, yol)
    tüm üst şeride uzanır ve camın arkasından görünür; üstünde hafif cam tonu, çizimdeki çapraz çizgiler olarak
    yansıma şeritleri, çerçeve ve cama asılı bilgi panosu (Gün, Saat, Araç, Para, Hata, Uyarı). `scripts/ui/booth_glass.gd`.
  - **Sol alt: belge tepsisi** ("Dosyalar gelecek"). Araç durunca o aracın belgeleri tepsiye soldan kayarak gelir;
    tepside kapalı/küçük (yalnız başlık), sıralı durur.
  - **Sağ alt: İşlem Alanı.** Oyuncu belgeleri **fareyle sürükleyerek** tepsiden İşlem Alanı'na taşır; orada
    açık/tam boy görünür, serbestçe yerleşir, üst üste binebilir, tıklanan öne gelir. Geri tepsiye de sürüklenebilir
    (tepsiye dönen belgenin alanları İNCELE hedefi olmaktan çıkar, o alanlara bağlı işaretler silinir).
    **İNCELE yalnızca İşlem Alanı'ndaki belgelerin alanlarıyla çalışır** (pencerede araç gövdesi ve mühür etiketi
    ilgili kurallarda tıklanabilir hedef olarak kalır). GEÇ / GEÇME / İNCELE / TARA düğmeleri İşlem Alanı'nın sağ
    kenarındadır. Karardan sonra belgeler temizlenir; sıradaki araç gelince yenileri tepsiye gelir.
    Kod: `scripts/ui/document_desk.gd` (sürükle-bırak, tepsi dizilimi), `document_card.gd` (açık/kapalı belge).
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
