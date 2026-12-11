---
title: GümrükOyun — 11 Aralık 2026 çalışma günü
date: 2026-12-11
tags:
  - gumrukoyun
  - oyun-gelistirme
  - godot
  - kayit-sistemi
  - gunluk
proje: GümrükOyun
motor: Godot 4.7.2 (GDScript)
repo: https://github.com/msaimcsmc2009/GumrukOyun
---

# GümrükOyun — 11 Aralık 2026 çalışma günü

> [!info] Bu not ne?
> Staj bilgisayarında Claude Code ile GümrükOyun üzerinde yapılan bir günlük çalışmanın özeti.
> Kaynak: `backloglog.md`, git geçmişi ve oturum konuşmaları. Repo'daki bu dosya geçicidir,
> Obsidian'a aktarıldıktan sonra repo'dan silinecek.

## Günün özeti (tek bakışta)

| # | İş | Sonuç | Commit |
|---|---|---|---|
| 1 | Bağlantı kontrolü: Godot MCP, skill'ler, GitHub | ✅ hepsi bağlı | — |
| 2 | Projede kalan işlerin dökümü | ✅ | — |
| 3 | **Kayıt/yükleme sistemi** | ✅ | `b6ad543` |
| 4 | Kayıt klasörü adı hatırlatması (`notes.md` + `backlog.md`) | ✅ | `25d77ef` |
| 5 | **Ana menü + Krediler + Esc duraklatma** | ✅ | `d3fd73e` |
| 6 | Belge sürüklemede tezgâh → masa takılması giderildi | ✅ | `05f4715` |

Test sayısı gün içinde **220 → 254** oldu. Her iş commit'lenip GitHub'a push edildi.
Bununla plandaki **Faz 4** (cila) bitti. Geriye yalnız kullanıcı kararı bekleyen işler kaldı.

---

## 1. Bağlantı kontrolü

- **Godot MCP (Beckett):** bağlı, Godot 4.7.2-stable yanıt verdi.
- **Skill'ler:** `.claude/skills/` altında 12 Godot skill'i yüklü.
- **GitHub:** `gh` CLI giriş yapmış, `main` dalı `origin/main` ile aynı.
- `project.godot`'taki değişiklik yalnızca editörün `[gui]` bölümünün yerini değiştirmesiydi (içerik aynı).

## 2. Projede kalanlar (gün başındaki döküm)

- **Yapılmamış (Faz 4):** kayıt/yükleme, ana menü + Credits, müzik (plana göre minimal/yok).
- **Kullanıcı kararı bekleyen (backlog):** İngilizce oyun adı + piksel logo, İNCELE fiyatı (geçici 60 ₺),
  para göstergesi (kasa / günlük kazanç), camda sürücü + belge uzatan el.
- **Bilerek ertelenen:** hikâye/karakterler, rüşvet, aile, sorgu, gözaltı, kulübe yükseltmeleri, köpek, sonsuz mod.

## 3. Kayıt/yükleme sistemi

**Soru:** "Veri tabanı mı bağlayacağız?" → **Hayır.** Tek kişilik, çevrimdışı oyun ve veri çok küçük.
Godot'un `ConfigFile`'ı ile oyuncunun bilgisayarına küçük bir dosya yazılıyor.

- **Dosya:** `user://save.cfg` → Windows'ta `%APPDATA%\Godot\app_userdata\GümrükOyun\save.cfg`
  (Not Defteri ile okunabilir). Biçim: `[career]` bölümü, `version=1` + 9 alan.
- **Kaydedilenler:** gün no, para, art arda eksi gün, toplam doğru/yanlış, İNCELE alındı mı / hangi gün,
  oyun bitti mi / tamamlandı mı.
- **Ne zaman:** yalnız gün aralarında: gün sonu özeti, İNCELE satın alma, sonraki güne geçiş, yeni oyun başlangıcı.
  Gün ortası kaydedilmez, yarıda çıkılırsa o gün baştan başlar (Papers, Please gibi).
- **Kural:** kayıt her zaman *oynanacak sıradaki gün*ü tutar. Özet ekranında çıkıp aynı günü tekrar oynayarak
  para kasılamaz.
- İflas ya da 7. gün tamamlanınca kayıt silinir.
- **Dayanıklılık:** bozuk, eksik ya da gelecek sürüm kayıtta oyun çökmez, yeni oyun başlar. Yazma atomik
  (önce `.tmp`, sonra yerine taşıma), yani yazarken çökme eski kaydı bozmaz.
- **Testler gerçek kayda dokunmaz:** `tests/run_tests.gd` yolu `user://test_save.cfg` yapıyor, her testten önce siliyor.

**Dosyalar:** `scripts/logic/save_system.gd` (yeni, `SaveSystem`), `scripts/logic/career_state.gd`
(`to_dict`/`from_dict`), `scripts/ui/main.gd`, `tests/test_save_system.gd`, `tests/test_save_scenarios.gd`.

**Ajanlar:** kodu orkestratör yazdı, **test-ajani** bağımsız doğruladı (+14 senaryo testi; hata bulmadı).
Onun önerisiyle atomik yazma eklendi.

### Başka cihazlarda kayıt
- Sistem oyunun kodunda; her cihazda çalışır ama **her cihazın kendi kaydı olur**, kayıtlar taşınmaz.
- Taşıma yolları: elle kopyalama · Steam Cloud (Steam'e çıkarsa, klasörü işaretlemek yeter) · kendi sunucu (gereksiz).
- Kayıt yeri: Windows `%APPDATA%\Godot\app_userdata\…`, Linux `~/.local/share/godot/app_userdata/…`,
  macOS `~/Library/Application Support/Godot/app_userdata/…`, web'de tarayıcı depolaması.

## 4. Hatırlatma: kayıt klasörü adı

> [!warning] Oyun adı kesinleşince
> Kayıt klasörünün adı `project.godot` → `config/name`'den geliyor ("GümrükOyun"). Ad değişirse oyuncuların
> kayıtları görünmez olur. Ad seçilince ve **ilk export'tan önce** `use_custom_user_dir=true` +
> `custom_user_dir_name` ile klasör adı sabitlenecek. Not `notes.md` ("Kayıt Sistemi") ve `backlog.md`'de
> (oyun adı kaydı) duruyor; Claude zamanı gelince hatırlatacak.

## 5. Ana menü, Krediler, Esc duraklatma

- **Açılış sahnesi** artık `scenes/menu.tscn` (`MainMenu`):
  - **Devam Et:** yalnız kayıt varsa, altında "Gün X/7 · Y ₺".
  - **Yeni Oyun:** kayıt varsa "Kayıtlı oyun silinecek (Gün X). Emin misin?" onayı.
  - **Krediler:** yapım (Muhammed Saim Çeşmeci), Godot (MIT), Pixelify Sans + VT323 (OFL 1.1), Endesga 32 (Lospec),
    "tüm sprite ve sesler koddan üretildi".
  - **Çıkış** (web'de gizli).
  - Arka plan: oyundaki gökyüzü/tepe/yol katmanları + araba.
- **Esc = duraklatma** (`PauseMenu`): Devam / Ana Menü (onaylı) / Çıkış. Saat, araçlar ve tween'ler durur,
  sürüklenen kaşe karar vermeden bırakılır. Ana Menü uyarısı duruma göre değişir:
  - mesai sürerken: "Bugünkü ilerleme kaydedilmez. Devam Et ile gün baştan başlar."
  - gün sonu özetinde: "Gün kaydedildi. Devam Et ile sıradaki günden sürersin."
  - bülten ekranında: "Mesai başlamadı, bir şey kaybetmezsin."
- Oyun sonu ekranına (iflas / 7. gün) **Ana Menü** butonu.
- Oyun adı, alt başlık ve yapımcı tek yerde: `GameData.GAME_TITLE` / `GAME_SUBTITLE` / `AUTHOR`.

**İş bölümü:**
1. **kodlama-ajani** kodu yazdı.
2. Orkestratör diff'i inceledi, testleri çalıştırdı, ekran görüntülerine baktı.
3. **test-ajani** uç durumları denedi: kod hatası yok, ama iki tutarsızlık buldu:
   - 1. günün ortasında çıkan oyuncu "Devam Et"i göremiyordu → yeni oyun artık 1. günü hemen kaydediyor.
   - Duraklatma uyarısı bülten/özet ekranında yanlış bilgi veriyordu → metin duruma göre düzeltildi.
   - Ek olarak gecikmeli ses efektleri duraklatmada artık çalmıyor.

**Dosyalar:** `scenes/menu.tscn`, `scripts/ui/{main_menu,pause_menu,menu_ui}.gd` (yeni), `scripts/ui/{main,work_area,
stamp_tool,document_card,document_desk,sfx}.gd`, `scripts/data/game_data.gd`, `project.godot` (`run/main_scene`),
`tests/test_main_menu.gd`.

## 6. Belge sürükleme takılması

- **Şikâyet:** belgeyi soldan (tezgâh) sağa (masa) sürüklerken ortada takılıyor, biraz daha kaydırmak gerekiyor.
- **Sebep:** belge masada açıldığı anda masanın iç kenarına (x=630) sert sıkıştırılıyordu; fare ~200 px ilerleyene
  kadar belge yerinden oynamıyordu.
- **Çözüm** (`scripts/ui/document_desk.gd`):
  - Belge sürüklerken fareyi sürekli izliyor.
  - Masanın dışına doğru lastik gibi dirençle taşıyor (`EDGE_GIVE = 0.35`).
  - Açılırken fare belgenin sol kısmını tutuyor (`OPEN_GRAB_MAX_X = 110`), belge masaya doğru uzanıyor.
  - Bırakınca 0,16 sn'de alan içine yumuşakça kayıyor (`DROP_SETTLE_SECONDS`).
- **Test:** sınırı adım adım geçen yeni bir test. Eski kodda takılmayı yakalıyor, yenisinde geçiyor.
- Gerçek fareyle his kontrolü kullanıcıda (Beckett Lite fare girdisi gönderemiyor).
- Yan düzeltme: "testler gerçek kayda dokunmaz" testi, kullanıcı oyunu oynayıp gerçek kayıt oluşunca düşüyordu.
  Artık "kayıt varsa değişmedi mi" diye kontrol ediyor.

---

## Öğrenilenler / notlar

- Tek oyunculu oyunda kayıt için veri tabanı gerekmez: `ConfigFile` + `user://` yeterli; senkron için Steam Cloud.
- Kaydı "gün sonunda, sıradaki günü" yazmak, hem özet ekranında para kasmayı engelliyor hem de akışı sade tutuyor.
- Sürüklemede "sert kenara sıkıştırma" takılma hissi yaratıyor. Çözüm: sürüklerken serbest + yumuşak direnç,
  bırakınca tween ile yerine oturtma.
- Subagent düzeni: büyük ve bağımsız işler kodlama-ajani'na, doğrulama test-ajani'na; küçük işleri ve bağlamı
  zaten elde olan işleri orkestratör yapıyor. test-ajani iki işte de kod hatası bulmadı ama tasarım
  tutarsızlıklarını yakaladı.

## Sıradaki adaylar (hepsi kullanıcı kararı bekliyor)

- İngilizce oyun adı + piksel logo (son öneriler: Stampline, Lanekeeper, Waybill, Haulpass, Sealcheck, Five Percent).
  Ad seçilince kayıt klasörü adını sabitle.
- İNCELE fiyatı (şu an geçici 60 ₺).
- Para göstergesi: ekranda kasa mı, günlük kazanç mı.
- Camda sürücü + belge uzatan el.
- Menü müziği (plana göre opsiyonel).
