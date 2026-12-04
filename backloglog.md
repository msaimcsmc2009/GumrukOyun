# Backlog Log — Biten İşler

> `backlog.md`'den tamamlanan işler buraya taşınır. En yeni kayıt en üstte.

<!--
Kayıt şablonu:

## YYYY-MM-DD — [İş başlığı]
- **Özet:** Ne yapıldı
- **Değişen dosyalar:** ...
- **Notlar:** (varsa) önemli kararlar
-->

## 2026-12-04 — GitHub reposu oluşturma (GumrukOyun, public)
- **Özet:** `git init -b main`, `.gitignore`, `.env` (ignored) + `.env.example` hazırlandı; GitHub CLI kuruldu,
  `gh auth login` yapıldı (hesap: `msaimcsmc2009`). Git kimliği noreply adresiyle ayarlandı
  (`268425852+msaimcsmc2009@users.noreply.github.com`). İlk commit atıldı ve
  `gh repo create GumrukOyun --public --push` ile yüklendi: https://github.com/msaimcsmc2009/GumrukOyun
- **Doğrulama:** Repo PUBLIC, varsayılan dal `main`, yerel ↔ `origin/main` senkron; uzakta `.env` yok, 16 dosya yüklü.
- **Değişen dosyalar:** `.gitignore`, `.env.example`, (yerel, ignored) `.env`
- **Notlar:** Repo adında Türkçe karakter kullanılamadığı için ad `GumrukOyun`.
