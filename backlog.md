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

## Faz 2 + Faz 3 (orkestratör yönetiminde, kullanıcı hedefi: "Faz 3 sonuna kadar")
- **Başlangıç:** 2026-12-09
- **Amaç:** `plan.md` Faz 2 (inceleme modu + uyarı) ve Faz 3 (çoklu gün + kural ilerlemesi) bitecek. Kullanıcı
  bilgisayar başında değil, kararlar orkestratörde ("kararlarına güveniyorum, izin isteme").
- **Orkestratör kararları (2026-12-09):**
  - Faz 2: İncele modu (buton + kısayol `Space`); belge/sahne alanlarına tıklanır, iki alan seçilince
    `RuleChecker.compare(a, b)` → tutarsızsa kırmızı çizgi + "Tutarsızlık: <neden>", tutarlıysa "Tutarlı".
    GEÇME için en az bir tutarsızlık işaretli olmalı (ret nedeni olarak kaydedilir). Yanlış kararda "UYARI: <neden>";
    günde ilk 2 uyarı cezasız, sonrası −5 ₺. Doğru karar +10 ₺ aynen.
  - Faz 3 gün ilerlemesi (MVP kararı korunur, 1. gün yalnız plaka):
    1: plaka · 2: + izin tarihi · 3: + yasaklı yük · 4: + ağırlık (tartı sahnede) · 5: + X-Ray (Tara butonu) ·
    6: + konteyner mühür no (konşimento ↔ araç üstündeki mühür etiketi) · 7: + araç ruhsatı (ruhsat plaka ↔ izin,
    ruhsat araç türü ↔ sahnedeki araç). 7. gün bitince "Oyun tamamlandı" ekranı (sonsuz mod yok).
  - Ekonomi: günde 8 araç, günlük gider 30 ₺, para günler arası taşınır; gün sonunda para 2 gün üst üste 0'ın
    altındaysa oyun biter. Kayıt/yükleme Faz 4'te (yok).
  - Gün başında "Gümrük Bülteni" kartı (o günün yeni kuralı). Kurallar kartı (tarih, yasaklı yükler, tolerans)
    ilgili kural aktifken görünür. Kurallar data-driven: `DayRules` Resource + `data/days/day_0N.tres`.
- **Yapılanlar:** Faz 2 bitti (İNCELE modu, compare, uyarı sistemi; 91 test, 0f6a1bf). Faz 3a bitti (DayRules, CareerState, mühür/ruhsat; 108 test, a37a844). Faz 3b arayüz bitti (114 test); test-ajani bağımsız doğrulaması sürüyor.
- **Kalanlar:** 1) Faz 2 kodlama → test → commit. 2) Faz 3a mantık (CareerState, DayRules, mühür/ruhsat
  verisi ve kuralları, generator) → test → commit. 3) Faz 3b arayüz (bülten, kurallar/ruhsat/X-Ray kartları, tartı,
  mühür etiketi, araç türü silueti, gün geçişi, oyun sonu) → test → ekran görüntüsü → commit. 4) Log + kasa.
- **İlgili dosyalar:** `plan.md`, `notes.md`, `scripts/logic/*`, `scripts/ui/*`, `tests/`
- **Notlar:** Her adımda `GODOT` = `C:\Users\hp\Godot\Godot_v4.7.2-stable_win64_console.exe`, `BECKETT_ENABLE=0`.
