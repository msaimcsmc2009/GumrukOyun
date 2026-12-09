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
- **Ekran yerleşimi (kullanıcının çizimi, 2026-12-04):**
  - Üst ~%55: **sahne**. Araç soldan gelir ve kulübenin solunda durur. Ortanın biraz solunda direk üstünde
    **kulübe** var, **oyuncu kulübede** oturur.
  - Yol çizgisi sahneyi alttan ayırır.
  - Alt kısım: **İşlem Alanı**. Oyunun işlemleri burada yapılacak; içeriği henüz belirlenmedi, şimdilik boş.
  - Çizimde olmayan bir şey eklenmez. Önceki prototipteki üst bilgi çubuğu, belge sekmeleri ve GEÇ/GEÇME
    kaldırıldı; mantık (`scripts/logic/`) duruyor, işlemler belirlenince İşlem Alanı'na bağlanacak.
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

## Açık Sorular / Henüz Belirlenmedi

- Gün yapısı, puanlama, para sistemi, ceza sistemi
- Belge türlerinin tam listesi ve kurallar
- Hikâye / ülke / dönem
