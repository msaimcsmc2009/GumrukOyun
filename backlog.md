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
- **Yapılanlar:** Web araştırması bitti. Adım 1-5 (görsel) bitti ve commit'lendi (bkz. backloglog 2026-12-10).
- **Kalanlar:** Adım 6 (sesler: Kenney CC0, `scripts/ui/sfx.gd`; staj ağında kenney.nl SSL hatası veriyor → ev
  bilgisayarında indir ya da jfxr benzeri koddan üret) ve adım 7 (`notes.md` Görsel Stil, `plan.md` Faz 4 güncelleme).
  İsteğe bağlı: damgaları oyunda kullanmak, kozmetik cilalar.
- **İlgili dosyalar:** `assets/`, `tools/sprite_gen/`, `scripts/ui/*`, `scripts/data/game_data.gd`, `tests/`
- **Notlar:** Kapsam dışı: kayıt/yükleme, ana menü + Credits.

## İNCELE fiyatını belirleme (kullanıcı "sonra düşünürüz" dedi)
- **Başlangıç:** 2026-12-10
- **Amaç:** İNCELE satın alma sistemi bitti (bkz. backloglog 2026-12-10); fiyat şimdilik geçici 60 ₺.
- **Yapılanlar:** Fiyat tek sabitte: `GameData.INSPECT_PRICE`.
- **Kalanlar:** Kullanıcıyla fiyatı/detayları belirle (ör. sabit mi, güne göre mi, taksit/kira?), sabiti güncelle,
  testlerdeki 60 varsayımlarını kontrol et (`tests/test_inspect_unlock.gd`), para dengesini oynayarak dene.
- **İlgili dosyalar:** `scripts/data/game_data.gd`, `scripts/logic/career_state.gd`, `tests/test_inspect_unlock.gd`
- **Notlar:** Denge: iyi günde ~80 ₺ kazanç − 40 ₺ gider = ~40 ₺ net.
