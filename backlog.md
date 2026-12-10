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

## Plomba (gümrük mührü) — deneme, geri alınabilir
- **Başlangıç:** 2026-12-10
- **Amaç:** `notes.md` → "Plomba / Gümrük Mührü". Kullanıcı görüp karar verecek; tek anahtarla kapatılabilir olmalı.
- **Yapılanlar:** Uygulandı ve ayrı commit olarak push edildi (221/221 test). Gün 1-7 serileri GM-47, GM-18, GM-63, GM-35, GM-82, GM-29, GM-56.
- **Kalanlar:** KULLANICI KARARI BEKLENİYOR (kalsın mı, hangi günden başlasın). Vazgeçerse
  `scripts/data/game_data.gd` → `static var SEAL_FEATURE := false` ya da plomba commit'ini revert et. Kalırsa başlangıç
  günü için `data/days/day_0N.tres` → `seal_required`.
- **İlgili dosyalar:** `scripts/ui/{work_area,main}.gd`, `scripts/logic/`, `scripts/data/game_data.gd`, `data/days/*.tres`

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

## Para göstergesi: kasa mı günlük kazanç mı (beklemede)
- **Durum:** Cihaz ekranındaki "₺" yalnız günün kazancı (her gün 0'dan başlar), toplam kasa yalnız gün sonu özetinde
  görünür; kullanıcı "para gelmiyor" sandı. "Kasa ₺X · Bugün +Y" + karar anında "+10 ₺" önerildi; kullanıcı
  2026-12-10'da "şu an kasayı karıştırma" dedi. Kullanıcı tekrar açmadan dokunma.
- **İlgili dosyalar:** `scripts/ui/device_strip.gd`, `scripts/logic/{day_state,career_state}.gd`
