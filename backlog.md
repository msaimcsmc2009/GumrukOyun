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

## İlk günlerde İNCELE modunu kaldırma (zorluk ayarı)
- **Başlangıç:** 2026-12-10
- **Amaç:** Kullanıcı oyunu oynadı. Geri bildirimi: Papers, Please'e göre ilk günler çok kolay, çünkü İNCELE
  (Space) ile iki alanı seçince tutarsızlık hemen görünüyor ve karar vermek zahmetsizleşiyor. İlk günlerde
  İNCELE modu olmasın; oyuncu belgeleri gözüyle karşılaştırsın. Sonraki günler kullanıcıya göre "fena değil",
  onlara dokunulmayacak.
- **Yapılanlar:** Sadece geri bildirim kaydedildi, kod değişikliği yok.
- **Kalanlar:**
  1. İNCELE'nin hangi günden itibaren açılacağına kullanıcıyla karar ver (ör. Gün 3 veya 4'ten sonra) ve açıldığı
     gün Gümrük Bülteni'nde duyur.
  2. `DayRules` (`data/days/day_01..07.tres`) içine İNCELE'nin açık olup olmadığını belirten bir alan ekle
     (ör. `inspect_enabled`). Kapalı günlerde Space'i ve İNCELE butonunu devre dışı bırak.
  3. **Önemli:** Şu an GEÇME ancak işaretli bir tutarsızlıkla yapılabiliyor (Faz 2 kuralı). İNCELE kapalı günlerde
     GEÇME doğrudan verilebilmeli; yanlış GEÇME (temiz araca) da hata sayılmalı (şu an pratikte imkânsız).
  4. Testleri güncelle/ekle (`tests/test_day_rules.gd`, `tests/test_ui_flow.gd`, `tests/test_warnings.gd`).
  5. Bu değişiklik ilk günlerin para dengesini (günlük gider 40 ₺, uyarı −5 ₺) etkileyebilir; oynayarak kontrol et.
- **İlgili dosyalar:** `scripts/logic/day_rules.gd`, `data/days/*.tres`, `scripts/ui/main.gd`,
  `scripts/ui/inspect_overlay.gd`, `scripts/ui/work_area.gd`, `plan.md` (Faz 2/3), `notes.md`
- **Notlar:** Kullanıcı "sonra yapmak için kaydet" dedi; başlamak için onayını bekle.
