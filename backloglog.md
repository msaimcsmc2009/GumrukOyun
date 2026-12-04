# Backlog Log — Biten İşler

> `backlog.md`'den tamamlanan işler buraya taşınır. En yeni kayıt en üstte.

<!--
Kayıt şablonu:

## YYYY-MM-DD — [İş başlığı]
- **Özet:** Ne yapıldı
- **Değişen dosyalar:** ...
- **Notlar:** (varsa) önemli kararlar
-->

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
