# GümrükOyun

> **Senkronizasyon kuralı:** `CLAUDE.md` ve `AGENTS.md` her zaman birebir aynı içeriğe sahip olmalıdır.
> Birinde yapılan her değişiklik diğerine de aynen uygulanır. (`.claude/hooks/sync-agent-docs.js`
> hook'u Claude Code içinde bunu otomatik yapar; başka bir araçla düzenliyorsan diğer dosyayı da güncelle.)

## Proje Hakkında

Gümrük temalı, 2D bir oyun projesi: oyuncu bir sınır kapısında gümrük memurudur ve araç
geçişlerini kontrol eder. Oynanış referansı **Papers, Please**'dir. (Proje henüz başlangıç
aşamasında — teknoloji, yapı ve komutlar belirlendikçe bu dosyayı güncelleyin.)

**Oyun tasarım notları:** [notes.md](notes.md) — oyunla ilgili tüm detaylar (konsept, mekanikler,
ekranlar, görsel referanslar) burada. Oyunla ilgili bir iş yapmadan önce bu dosyayı oku.

## Teknoloji

- **Motor:** Godot 4.7.2
  - Staj bilgisayarı: `C:\Users\bilgiislem.stajyer\Desktop\Godot_v4.7.2-stable_win64.exe\`
  - Ev bilgisayarı: `C:\Users\hp\Godot\`
- **Godot MCP:** [Beckett Lite](https://github.com/beckettlab/beckett-godot-mcp) v1.17.0 (`addons/beckett/`).
  Editör açıkken `http://127.0.0.1:8770/mcp` üzerinde çalışır; Claude Code `.mcp.json` ile bağlanır
  (`/mcp` → **beckett**). `.mcp.json` ve `.beckett/` token içerir, git'e gitmez. Editör kapalıyken MCP bağlanmaz.

## Komutlar

`GODOT` = hangi bilgisayardaysan oradaki konsol sürümü:
- Staj: `C:\Users\bilgiislem.stajyer\Desktop\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`
- Ev: `C:\Users\hp\Godot\Godot_v4.7.2-stable_win64_console.exe`

Komut satırından çalıştırırken `BECKETT_ENABLE=0` ver (açık editördeki Beckett ile port çakışmasın).

- Çalıştırma: `GODOT --path .`
- Test: `GODOT --headless --path . --script res://tests/run_tests.gd` (çıkış kodu 0 = hepsi geçti).
  Framework yok; `tests/run_tests.gd` `tests/test_*.gd` içindeki `test_*` metotlarını çalıştırır. Yeni test
  dosyası `extends "res://tests/base_test.gd"` ile başlar (`class_name` değil, headless'ta bulunmaz).
- Parse/yükleme kontrolü: `GODOT --headless --path . --import` ve `GODOT --headless --path . --quit-after 120`
- Ekran görüntüsü: `GODOT --path . --resolution 1920x1080 --write-movie <klasör>/f.png --fixed-fps 10 --quit-after 10`
- Sprite üretme: `GODOT --headless --path . --script res://tools/sprite_gen/generate.gd` → `assets/generated/*.png`
  (deterministik). Hazır paket sprite'ını palete eşleme: `tools/sprite_gen/remap.gd` (kullanım dosyanın başında).
- Ses üretme: `GODOT --headless --path . --script res://tools/sfx_gen/generate.gd` → `assets/audio/generated/*.wav`
  (deterministik; sonra `--import`).
- Build: _henüz yok_

## Proje Yapısı

- `project.godot` — Godot proje dosyası
- `addons/beckett/` — Godot MCP eklentisi (üçüncü taraf kod, elle düzenlenmez)
- `scenes/menu.tscn` — açılış sahnesi (`run/main_scene`): ana menü + Krediler + "Yeni Oyun" onayı (`scripts/ui/main_menu.gd`)
- `scenes/main.tscn` — oyun sahnesi (UI `scripts/ui/main.gd` içinde koddan kurulur; Esc = `PauseMenu` duraklatma)
- `scripts/data/` — sabit veriler (`GameData`), `scripts/logic/` — sahneden bağımsız oyun mantığı
  (`VehicleCase`, `RuleChecker`, `CaseGenerator`, `DayState`, `DayRules`, `CareerState`, `StampRules` = hangi belgeye kaşe, `SaveSystem` = `user://save.cfg` kariyer kaydı; yalnız gün aralarında
  yazılır, hep "sıradaki gün"ü tutar, oyun bitince silinir; testlerde yol `user://test_save.cfg`), `scripts/ui/` — arayüz
  (`main`, `DeviceStrip`, `WorkArea`, `DocumentDesk`, `DocumentCard`, `StampTool` = masadaki sürüklenen kaşe, `InspectOverlay`, `YardView`, `Art`, `MainMenu`, `PauseMenu`, `MenuUi` = menülerin ortak düğme/panel parçaları)
- `data/days/day_01..07.tres` — günlük kural ilerlemesi ve Gümrük Bülteni metinleri (`DayRules` Resource)
- `assets/` — `generated/` (üreticiden PNG), `fonts/` (Pixelify Sans başlık/etiket, VT323 değer/sayı, OFL), `third_party/` (hazır paketler,
  kendi lisansıyla), `palette.png`, `LICENSES.md` (kaynak + lisans). `scripts/ui/art.gd` (`Art`) asset yoksa placeholder'a düşer
- `tools/sprite_gen/` — koddan piksel art üretici (`generate.gd`, `palette.gd` Endesga 32, `vehicles.gd`, `env_art.gd`,
  `ui_art.gd`, `remap.gd`)
- `tools/sfx_gen/generate.gd` — koddan ses efekti sentezi (WAV); `assets/audio/generated/` — çıktılar;
  `scripts/ui/sfx.gd` (`Sfx`) — ses havuzu: `Sfx.play(id)` (main ekler; örnek yoksa sessiz), `M` tuşu = sessize al
- `tests/` — headless testler
- `.claude/skills/` — üçüncü taraf Godot skill'leri (kaynak/lisans: `.claude/skills/THIRD_PARTY.md`)
- `notes.md` — oyun tasarım notları
- `plan.md` — Papers, Please incelemesi ve faz faz geliştirme yol haritası (yeni özellikten önce oku)
- `references/` — görsel referanslar (oyunun gerçek görünümü değil)
- `backlog.md` — yarım kalan işler
- `backloglog.md` — biten işlerin logu
- `.claude/agents/` — subagent tanımları
- `.claude/hooks/` — Claude Code hook'ları (CLAUDE.md ↔ AGENTS.md senkronu)

## Subagent Sistemi

Ana oturum **orkestratördür (Opus 5.5)**: işi planlar, uygun ajana dağıtır, çıktıları kontrol eder,
kullanıcıyla iletişimi ve `backlog.md` / `backloglog.md` takibini yürütür. Altında 4 subagent vardır
(tanımları `.claude/agents/` içinde):

| Ajan | Model | Görev | Yetki |
|---|---|---|---|
| `kodlama-ajani` | Sonnet 5.5 | Özellik, mekanik, ekran, hata düzeltme, refactor | Tüm araçlar |
| `arastirma-ajani` | Sonnet 5.5 | Kod tabanında arama, motor/kütüphane/teknik araştırma | Sadece okuma + web |
| `test-ajani` | Sonnet 5.5 | Test yazma/çalıştırma, hata bulma | Sadece test dosyalarına yazar; oyun kodunu değiştirmez, hataları raporlar |
| `basit-gorev-ajani` | Haiku 5.5 | Not güncelleme, log kaydı, taşıma/yeniden adlandırma, formatlama | Oyun mantığına dokunmaz |

**Orkestratör kuralları:**

- **Küçük işleri kendin yap.** Tek satırlık/tek dosyalık hızlı işler için ajan çağırma; ajanlar sıfırdan
  başlar ve bağlamı yeniden öğrenir. Ajan; çok adımlı veya bağımsız yürütülebilecek işler içindir.
- **Bağlam ver.** Ajana görev verirken amacı, ilgili dosyaları ve `notes.md` / `backlog.md`'den ilgili
  kısmı prompt'a ekle.
- **Kontrol et.** Kodlama ajanının çıktısını incele; gerekirse `test-ajani` ile doğrulat. Test ajanının
  bulduğu hataları düzeltme için `kodlama-ajani`'na ver.
- Bağımsız işler (ör. araştırma + basit görev) paralel çalıştırılabilir.
- Backlog güncellemesi orkestratörün sorumluluğudur (gerekirse `basit-gorev-ajani`'na yaptırılabilir).

## Backlog Kuralı

- **Oturum başında** `backlog.md`'yi oku; yarım kalmış iş varsa kullanıcıya bildir ve oradan devam et.
- Bir iş **yarıda kalırsa** (oturum biter, kullanıcı durdurur, iş birden fazla oturuma yayılır) `backlog.md`'ye
  şablona uygun kayıt ekle/güncelle: amaç, yapılanlar, kalanlar, ilgili dosyalar, notlar.
  Bir sonraki model yalnızca bu kayda bakarak devam edebilmeli.
- İş **bittiğinde** önce `backloglog.md`'nin en üstüne tarihli log olarak ekle, sonra o işin kaydını
  `backlog.md`'den temizle. **`backlog.md` dosyasının kendisi asla silinmez**; başlık ve şablon kalır,
  yarım iş kalmadıysa sonuna "_Şu an yarım kalmış iş yok._" yazılır.

## Kurallar

- Yanıtlar ve açıklamalar Türkçe olmalı.
- `CLAUDE.md` ↔ `AGENTS.md` senkron tutulmalı (yukarıdaki kurala bak).
- **Git:** Depo `https://github.com/msaimcsmc2009/GumrukOyun` (dal `main`). Proje iki bilgisayarda (ev + staj)
  çalışılır: oturum başında `git pull`, yapılan değişiklikler anlamlı parçalar halinde commit'lenip GitHub'a push edilir.
