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

## Açık Sorular / Henüz Belirlenmedi

- Oyun motoru / teknoloji
- Gün yapısı, puanlama, para sistemi, ceza sistemi
- Belge türlerinin tam listesi ve kurallar
- Hikâye / ülke / dönem
