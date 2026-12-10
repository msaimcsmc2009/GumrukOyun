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

## İNCELE fiyatını belirleme (kullanıcı "sonra düşünürüz" dedi)
- **Başlangıç:** 2026-12-10
- **Amaç:** İNCELE satın alma sistemi bitti (bkz. backloglog 2026-12-10); fiyat şimdilik geçici 60 ₺.
- **Yapılanlar:** Fiyat tek sabitte: `GameData.INSPECT_PRICE`.
- **Kalanlar:** Kullanıcıyla fiyatı/detayları belirle (ör. sabit mi, güne göre mi, taksit/kira?), sabiti güncelle,
  testlerdeki 60 varsayımlarını kontrol et (`tests/test_inspect_unlock.gd`), para dengesini oynayarak dene.
- **İlgili dosyalar:** `scripts/data/game_data.gd`, `scripts/logic/career_state.gd`, `tests/test_inspect_unlock.gd`
- **Notlar:** Denge: iyi günde ~80 ₺ kazanç − 40 ₺ gider = ~40 ₺ net.
