# Backlog — Yarım Kalan İşler

> Yarıda kalan her iş buraya yazılır. Yeni oturumda model önce bu dosyaya bakar ve kaldığı yerden devam eder.
> İş bittiğinde kaydı **buradan silinir** ve `backloglog.md`'ye log olarak eklenir.

<!--
Kayıt şablonu:

## [İş başlığı]
- **Başlangıç:** YYYY-MM-DD
- **Amaç:** Ne yapılmak isteniyor
- **Yapılanlar:** Şu ana kadar tamamlanan adımlar
- **Kalanlar:** Yapılması gereken adımlar (sırasıyla)
- **İlgili dosyalar:** ...
- **Notlar:** Kararlar, dikkat edilmesi gerekenler, açık sorular
-->

## Faz 4a — Görsel ve ses asset'leri (karma yol)
- **Başlangıç:** 2026-12-10
- **Amaç:** Placeholder'ları piksel art'la değiştirmek. Onaylı plan:
  `C:\Users\bilgiislem.stajyer\.claude\plans\tamam-imdi-yava-tan-faz-federated-brooks-of-233cfb1e-3b61-4b0f-948f-3d9d5a493acc.md`
  (o bilgisayarda yoksa özet: font + ses + uygun araçlar hazır CC0/OFL paketlerden; tır, kulübe, belge, damga, masa
  Claude'un yazdığı Godot betiğiyle (`tools/sprite_gen/`) koddan PNG; ×4 piksel ölçeği, tek palet; depo herkese açık →
  yalnız yeniden dağıtılabilir lisanslar, `assets/LICENSES.md`).
- **Yapılanlar:** Web araştırması bitti. Adım 1-5 (görsel) bitti ve commit'lendi (bkz. backloglog 2026-12-10). Adım 7
  (`notes.md` Görsel Stil/Teknoloji, `plan.md` Faz 4) güncellendi. Adım 6: Kenney SSL'e takıldığı için sesler koddan
  sentezleniyor; `kodlama-ajani` başladı (`tools/sfx_gen/`, `assets/audio/generated/`, `scripts/ui/sfx.gd`, M = sessiz).
  Paralel `test-ajani` yeni yerleşimi bağımsız doğruluyor (`tests/test_layout_verify.gd`).
- **Kalanlar:** İki ajanı kontrol et → hataları düzelttir → commit/push → bu kaydı kapat. İsteğe bağlı: damgaları
  oyunda kullanmak, kozmetik cilalar.
- **İlgili dosyalar:** `assets/`, `tools/sprite_gen/`, `scripts/ui/*`, `scripts/data/game_data.gd`, `tests/`
- **Notlar:** Kapsam dışı: kayıt/yükleme, ana menü + Credits.

## Oyun adı ve piksel logo (beklemede)
- **Başlangıç:** 2026-12-10
- **Amaç:** Oyuna İngilizce bir ad bulmak, sonra ada uygun piksel logo yapmak. Kullanıcı "şimdilik bırakalım" dedi.
- **Yapılanlar:** Elenenler: Türkçe adlar (GEÇME!, Mühür, Son Kapı, Bariyer...), Nothing to Declare ve Borderline (aynı
  adda oyun var; kural: var olan bir oyunun adı alınamaz), Clearance, Lane 7, Weighbridge, Border Shift, Manifest, Stamped,
  Hold the Line, Last Gate, Fine Print (kullanıcı beğenmedi). Son öneriler (yorum gelmedi): Stampline, Lanekeeper,
  Waybill, Haulpass, Sealcheck, Five Percent. Kimlik taslağı: tek şeritli kulübede gümrük memuru, "kapıdaki son göz",
  ciddi ama abartısız ton, Türk gümrüğü havası, gerçek yer/siyaset yok.
- **Kalanlar:** Kullanıcı dönünce yeni ad önerileri → seçilen adı Steam/itch.io'da kontrol et → logo fikirleri
  (damga, bariyer, tabela; Endesga 32 paleti) → kullanıcı onayıyla oluştur.
- **İlgili dosyalar:** —
- **Notlar:** Kullanıcı çoktan seçmeli soru diyaloglarını reddetti; düz metinle öner. Henüz hiçbir şey oluşturma.

## İleride: sürücü ve belge uzatan el
- **Başlangıç:** 2026-12-10
- **Amaç:** Kullanıcı yakın plan araçta şimdilik sürücü istemedi, "ileride düşünebiliriz" dedi: camda sürücü ve
  belgeleri uzatan el/kol animasyonu.
- **Yapılanlar:** Yok. Yakın plan araç sprite'larında cam karanlık/yansımalı (`tools/sprite_gen/vehicles.gd`).
- **Kalanlar:** Kullanıcı isteyince tasarla.
- **İlgili dosyalar:** `tools/sprite_gen/vehicles.gd`, `scripts/ui/main.gd`
- **Notlar:** —

## İNCELE fiyatını belirleme (kullanıcı "sonra düşünürüz" dedi)
- **Başlangıç:** 2026-12-10
- **Amaç:** İNCELE satın alma sistemi bitti (bkz. backloglog 2026-12-10); fiyat şimdilik geçici 60 ₺.
- **Yapılanlar:** Fiyat tek sabitte: `GameData.INSPECT_PRICE`.
- **Kalanlar:** Kullanıcıyla fiyatı/detayları belirle (ör. sabit mi, güne göre mi, taksit/kira?), sabiti güncelle,
  testlerdeki 60 varsayımlarını kontrol et (`tests/test_inspect_unlock.gd`), para dengesini oynayarak dene.
- **İlgili dosyalar:** `scripts/data/game_data.gd`, `scripts/logic/career_state.gd`, `tests/test_inspect_unlock.gd`
- **Notlar:** Denge: iyi günde ~80 ₺ kazanç − 40 ₺ gider = ~40 ₺ net.
