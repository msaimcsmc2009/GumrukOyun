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

## GitHub reposu oluşturma (GumrukOyun, public)
- **Başlangıç:** 2026-12-04
- **Amaç:** Projeyi `GumrukOyun` adlı **public** GitHub reposuna yüklemek; `.env` git'e gitmemeli.
- **Yapılanlar:**
  - `git init -b main` yapıldı.
  - `.gitignore` oluşturuldu (`.env`, `.env.*` hariç `.env.example`, `.claude/settings.local.json`, OS/editör dosyaları, build çıktıları).
  - `.env` (boş, ignored — doğrulandı) ve `.env.example` oluşturuldu.
  - GitHub CLI `winget` ile kuruldu (v2.106.1, `C:\Program Files\GitHub CLI\gh.exe`).
- **Kalanlar:**
  1. Kullanıcı terminali yeniden başlatıp `gh auth login` ile giriş yapmış olmalı → `gh auth status` ile kontrol et.
  2. `git config --global user.name/user.email` ayarlı değil. Repo public olduğu için kişisel e-posta yerine
     GitHub noreply adresi kullan: `gh api user` ile `id` ve `login` al →
     `user.email = <id>+<login>@users.noreply.github.com`, `user.name` = GitHub profil adı (yoksa login).
     Kullanıcıya ne ayarlandığını söyle.
  3. `git status --ignored` ile `.env`'in hâlâ ignored olduğunu doğrula, sonra `git add -A` + ilk commit.
  4. `gh repo create GumrukOyun --public --source=. --remote=origin --push`
  5. Repo URL'sini kullanıcıya ver; bu kaydı `backloglog.md`'ye taşı ve buradan temizle.
- **İlgili dosyalar:** `.gitignore`, `.env`, `.env.example`
- **Notlar:** Repo adında Türkçe karakter kullanılamadığı için ad `GumrukOyun` olarak kararlaştırıldı.
