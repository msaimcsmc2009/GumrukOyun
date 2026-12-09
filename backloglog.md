# Backlog Log — Biten İşler

> `backlog.md`'den tamamlanan işler buraya taşınır. En yeni kayıt en üstte.

<!--
Kayıt şablonu:

## YYYY-MM-DD — [İş başlığı]
- **Özet:** Ne yapıldı
- **Değişen dosyalar:** ...
- **Notlar:** (varsa) önemli kararlar
-->

## 2026-12-09 — Faz 1: çekirdek döngü İşlem Alanı'na bağlandı (yalnız plaka MVP'si)
- **Özet:** Kullanıcı kararıyla MVP yalnız plaka kontrolüne indirildi: Giriş İzni ↔ Konşimento plakası
  (araç üstünde plaka yok). Aktif kural mekanizması eklendi (`GameData.MVP_RULES`; `RuleChecker`,
  `CaseGenerator`, `DayState` kural listesi alır, varsayılan tüm kurallar → eski davranış aynı). İşlem Alanı:
  iki belge kartı, GEÇ/GEÇME, bilgi satırı; araç GEÇ'te sağa, GEÇME'de sola gider; gün sonu özeti (hatalar ayrı
  sütunda, 8 hata sığıyor) + Yeniden başla. 73/73 test (8 yeni). 1920×1080 görüntüyle ve otomatik tam günle
  (hepsi yanlış senaryosu dahil) kontrol edildi. Ayrıca görsel/asset araştırması `references/` altına kaydedildi.
- **Değişen dosyalar:** `scripts/data/game_data.gd`, `scripts/logic/{rule_checker,case_generator,day_state}.gd`,
  `scripts/ui/main.gd`, yeni `scripts/ui/{document_card,work_area}.gd`, `tests/test_active_rules.gd`,
  `references/arastirma-gorsel-ve-asset.md`
- **Notlar:** X-Ray/ağırlık/izin tarihi/yasaklı yük kodu kapalı duruyor (Faz 3). Özet hata satırında oyuncunun
  gördüğü izin plakası yazılır. Açık karar: piksel art ölçeği (viewport 480×270 vs canvas_items 1920×1080)
  küçük bir denemeyle seçilecek. Sıradaki: Faz 2 (inceleme modu + uyarı sistemi).

## 2026-12-04 — Papers, Please incelemesi ve yol haritası
- **Özet:** Papers, Please'in mekanikleri ve zayıf yanları araştırıldı; alınacak/alınmayacak özellikler
  kararlaştırıldı ve 4 fazlı plan `plan.md`'ye yazıldı (kullanıcı onayladı). Uygulama henüz başlamadı.
- **Değişen dosyalar:** `plan.md`, `CLAUDE.md`/`AGENTS.md`
- **Notlar:** Sıradaki iş: Faz 1 (çekirdek döngüyü İşlem Alanı'na bağlama). Kullanıcı başlat deyince.

## 2026-12-04 — MVP prototipi (tek günlük döngü) + Godot skill'leri
- **Özet:** `notes.md` → "MVP Kapsamı"na göre tek günlük, placeholder görselli oynanabilir prototip yazıldı
  (8 araç, 4 sekmeli belge paneli, tartı, X-Ray tarama, GEÇ/GEÇME, saat/para/hata, gün sonu özeti).
  Mantık UI'dan ayrık (`scripts/logic/`). Framework'süz headless test altyapısı + 65 test (hepsi geçiyor).
  Gerçek pencerede 1920×1080 ekran görüntüsüyle kontrol edildi; tartı yazısı kırpılması düzeltildi.
  GitHub skill araştırması yapıldı; 12 skill (ziva-sh/godot-skills ×5, jame581/GodotPrompter ×7) taranıp
  `.claude/skills/`'e kopyalandı.
- **Değişen dosyalar:** `project.godot`, `scenes/`, `scripts/`, `tests/`, `.claude/skills/`, `notes.md`, `CLAUDE.md`/`AGENTS.md`
- **Notlar:** Bugün biten izin geçerli; tam %5 ağırlık sapması ihlal değil. Araştırmada önerilip kurulmayanlar:
  hibi/godot-claude-kit (bash script'leri, ileride bakılabilir), Claude-Code-Game-Studios (ağır, ajan yapımızla çakışır).
  Piksel art ölçeği (1920×1080'de mi çizilecek, 640×360'tan ×3 mü) asset'ler gelince kararlaştırılacak.

## 2026-12-04 — Godot projesi + Beckett Godot MCP kurulumu
- **Özet:** Minimal `project.godot` (Godot 4.7) oluşturuldu. Beckett Lite v1.17.0 (MIT) GitHub release'inden
  indirilip `addons/beckett/` içine kopyalandı ve etkinleştirildi (`BeckettRuntime` autoload'u eklendi).
  Headless editörle test edildi: sunucu 8770'te açıldı, MCP el sıkışması OK, 56 araç, `get_godot_version` → 4.7.2,
  token'sız istek 401 ile reddedildi.
- **Değişen dosyalar:** `project.godot`, `addons/beckett/`, `.gitignore` (`.godot/`, `.beckett/`, `.mcp.json`, `.cursor/`),
  `CLAUDE.md`/`AGENTS.md` (Teknoloji, Proje Yapısı)
- **Notlar:** `.mcp.json` URL'sinde token var, public repoya gitmemeli. MCP yalnızca Godot editörü açıkken çalışır.

## 2026-12-04 — GitHub reposu oluşturma (GumrukOyun, public)
- **Özet:** `git init -b main`, `.gitignore`, `.env` (ignored) + `.env.example` hazırlandı; GitHub CLI kuruldu,
  `gh auth login` yapıldı (hesap: `msaimcsmc2009`). Git kimliği noreply adresiyle ayarlandı
  (`268425852+msaimcsmc2009@users.noreply.github.com`). İlk commit atıldı ve
  `gh repo create GumrukOyun --public --push` ile yüklendi: https://github.com/msaimcsmc2009/GumrukOyun
- **Doğrulama:** Repo PUBLIC, varsayılan dal `main`, yerel ↔ `origin/main` senkron; uzakta `.env` yok, 16 dosya yüklü.
- **Değişen dosyalar:** `.gitignore`, `.env.example`, (yerel, ignored) `.env`
- **Notlar:** Repo adında Türkçe karakter kullanılamadığı için ad `GumrukOyun`.
