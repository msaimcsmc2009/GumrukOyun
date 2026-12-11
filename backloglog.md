# Backlog Log — Biten İşler

> `backlog.md`'den tamamlanan işler buraya taşınır. En yeni kayıt en üstte.

<!--
Kayıt şablonu:

## YYYY-MM-DD — [İş başlığı]
- **Özet:** Ne yapıldı
- **Değişen dosyalar:** ...
- **Notlar:** (varsa) önemli kararlar
-->

## 2026-12-11 — Belge sürüklemede tezgâh -> masa geçişi yumuşatıldı
- **Özet:** Belge masada açıldığı anda `docs_rect`'e sert sıkıştırılıyordu; fare ~200 px ilerleyene kadar belge
  sınırda (x=630) takılı kalıyordu. Artık sürüklerken belge fareyi izler, alan dışına lastik gibi dirençle taşar
  (`EDGE_GIVE`), açılınca fare belgenin sol kısmını tutar (`OPEN_GRAB_MAX_X`), bırakınca 0,16 sn'de alan içine kayar
  (`DROP_SETTLE_SECONDS`). Ayrıca `test_real_save_untouched_by_tests` gerçek kayıt varken de doğru çalışacak şekilde
  düzeltildi (kullanıcı oyunu oynayınca düşüyordu). 254/254 test; yeni test eski kodda takılmayı yakalıyor.
- **Değişen dosyalar:** `scripts/ui/document_desk.gd`, `tests/test_ui_flow.gd`, `tests/test_save_scenarios.gd`

## 2026-12-11 — Ana menü, Krediler, Esc duraklatma (Faz 4)
- **Özet:** Açılış sahnesi artık `scenes/menu.tscn` (`MainMenu`): Devam Et (yalnız kayıt varsa, "Gün X/7 · Y ₺"),
  Yeni Oyun (kayıt varken onay, kaydı siler), Krediler (yapım, Godot MIT, Pixelify Sans + VT323 OFL, Endesga 32;
  `LICENSES.md`'den), Çıkış (web'de gizli). Oyunda Esc = `PauseMenu` (Devam / Ana Menü onaylı / Çıkış; ağaç
  duraklar, saat ve tween'ler durur, sürüklenen kaşe karar vermeden bırakılır). Oyun sonu ekranına "Ana Menü"
  butonu. Başlık/alt başlık/yapımcı `GameData.GAME_TITLE` vb. sabitlerde (ad kesinleşince tek yerden değişir).
  Kodu kodlama-ajani yazdı, orkestratör inceledi, test-ajani doğruladı. Onun bulgularıyla: yeni oyun hemen
  1. günü kaydeder (gün ortası çıkışta Devam Et görünsün), duraklatma uyarısı duruma göre doğru metin verir,
  gecikmeli sesler duraklatmada beklemeye alındı. 253/253 test.
- **Değişen dosyalar:** `scenes/menu.tscn`, `scripts/ui/{main_menu,pause_menu,menu_ui}.gd` (yeni), `scripts/ui/{main,work_area,
  stamp_tool,document_card,document_desk,sfx}.gd`, `scripts/data/game_data.gd`, `project.godot` (`run/main_scene`),
  `tests/test_main_menu.gd` (yeni), `tests/test_save_system.gd`, `plan.md`, `CLAUDE.md`/`AGENTS.md`
- **Notlar:** M (sessiz) duraklatmada da çalışır (bilerek). Menüde müzik yok. Başlık düz yazı, piksel logo bekliyor.

## 2026-12-11 — Kayıt/yükleme sistemi (Faz 4)
- **Özet:** Kariyer `user://save.cfg`'ye kaydediliyor (ConfigFile, `[career]`, `version=1`). Kayıt yalnız gün
  aralarında yazılır ve her zaman "oynanacak sıradaki gün"ü tutar: gün sonu özetinde ve İNCELE alımında
  `save_after_day`, sonraki güne geçişte `save`. Gün ortası kaydedilmez. Özette çıkıp aynı günü tekrar oynamak
  mümkün değil. İflas ya da 7. gün tamamlanınca kayıt silinir. Açılışta kayıt varsa oyun kaldığı günden devam
  eder (ana menü henüz yok; gelince "Devam Et"e taşınacak). Yazma atomik (önce `.tmp`, sonra taşıma). Bozuk,
  eksik ya da gelecek sürüm kayıtta oyun çökmez, yeni oyun başlar. test-ajani bağımsız doğruladı (+14 senaryo testi).
  Sonuç: 234/234 test geçti.
- **Değişen dosyalar:** `scripts/logic/save_system.gd` (yeni), `scripts/logic/career_state.gd` (`to_dict`/`from_dict`),
  `scripts/ui/main.gd`, `tests/run_tests.gd` (testler `user://test_save.cfg` kullanır, her testten önce siler),
  `tests/test_save_system.gd`, `tests/test_save_scenarios.gd` (yeni), `tests/test_inspect_unlock.gd`, `plan.md`, `CLAUDE.md`/`AGENTS.md`
- **Notlar:** Bilinen sınır: `delete()` başarısız olursa (kilitli dosya) hata yutulur. Kalan: ana menü + Credits.

## 2026-12-10 — Günün özeti Obsidian'a aktarıldı, geçici dosya silindi
- **Özet:** `beyineeklenecekler.md` ev bilgisayarında Obsidian kasasına (`C:\Notlar\Beynim`) aktarıldı:
  `🏰 300-Projects/GümrükOyun/2026-12-10 Çalışma Günü.md` oluşturuldu, `2026-12-10` günlük notu ve proje notu
  güncellendi. Geçici dosya repodan silindi (`ef1328c`).
- **Değişen dosyalar:** `beyineeklenecekler.md` (silindi), `backlog.md`, `backloglog.md`

## 2026-12-10 — Plomba (gümrük mührü) denendi ve kaldırıldı
- **Özet:** Kullanıcı isteğiyle ilk günden açık, `GameData.SEAL_FEATURE` ile kapatılabilir plomba mekaniği eklendi
  (`59bf55c`: mühür kutusu, 4 plomba 1 doğru + 3 benzer, kapıya sürükle, yanlış seri = usul hatası). Kullanıcı
  denedikten sonra "eklediğin gibi kaldır" dedi → commit revert edildi; oyun kaşe sistemi hâline (`b00beac`) döndü.
  `notes.md`'ye "denendi, kaldırıldı" notu düşüldü.

## 2026-12-10 — Kaşe sistemi: doğru belgeye kaşe (Fikir 1)
- **Özet:** Kullanıcı kaşenin oynanışa bir şey katmasını istedi (PP kopyası olmadan). GEÇ/GEÇME butonları kalktı;
  masada sürüklenen iki fiziksel kaşe (`scripts/ui/stamp_tool.gd`, sprite `ui/stamp_tool_*`). Mürekkep, bırakılan
  yerde masada açık belgeye basılır. Kural `scripts/logic/stamp_rules.gd` + `DayRules.stamp_by_type/stamp_slip`:
  Gün 1 hepsi Giriş İzni; Gün 2+ Kamyon/Tır Konşimento; Gün 4+ Tartı Fişi de. İlk kaşe kararı kilitler, gerekenler
  bitince karar tamamlanır. Gerekmeyen belgeye kaşe = usul hatası (`DayState.procedure_error`, araç başına 1
  ceza, normal uyarı/ceza kuralı, wrong_count etkilenmez). İNCELE açıkken GEÇME yine işaret ister. Bülten ve
  Kurallar kitapçığı kuralı yazar. Testler yeni API (`stamp_card`, `decide_by_stamps`) ile; 209/209.
- **Notlar:** Gerçek fareyle elle denenmeli. Mürekkep alan değerlerinin üstüne binebilir (tasarım gereği).
  Sönük kaşe düşük kontrastlı. İleride Fikir 2 (plomba) onay bekliyor.

## 2026-12-10 — GEÇ/GEÇME kaşesi Giriş İzni'ne basılıyor
- **Özet:** Kullanıcı onayladı ("evet ekleyelim"). Karar düğmesine basınca, Giriş İzni masada açıksa damga kutusunun
  yerine yeşil GEÇ / kırmızı GEÇME mürekkebi basılır (küçük "pat" animasyonu), belgeler 0,6 sn sonra toplanır (araç bu
  arada çıkmaya başlar). Tezgâhta kapalıysa kaşe basılmaz; oynanış/zorunluluk değişmedi. Mürekkep aşınması %22 → %9
  (okunurluk). 189/189 test (yeni: kaşe türü/konumu/temizlenmesi, kapalı belgeye kaşe yok).
- **Değişen dosyalar:** `scripts/ui/{document_card,work_area,main}.gd`, `tools/sprite_gen/ui_art.gd`,
  `assets/generated/ui/stamp_*_ink.png`, `tests/{test_documents,test_layout_verify}.gd`

## 2026-12-10 — Belge görselleri: tezgâhta kapalı nesne, masada açık evrak
- **Özet:** Kullanıcı PP'deki kapalı pasaport kapağı / açık vize sayfasını referans verdi ("aynısı değil, referans;
  önce ücretsiz asset ara, yoksa kendin yap"). `arastirma-ajani`: uygun CC0/CC-BY belge paketi yok (tek PP tarzı paket
  ücretli, açık depoya konamaz; ağ itch/OGA sayfalarını SSL'le engelledi) → koddan üretildi. Yeni
  `tools/sprite_gen/doc_art.gd` (`assets/generated/doc/`): kapalı nesneler (Giriş İzni lacivert amblemli cüzdan —
  kendi bariyer+mühür amblemimiz, Konşimento kraft zarf, Tartı Fişi makbuz, Ruhsat laminasyonlu kart, Kurallar
  spiralli kitapçık, X-Ray film), açık 9-slice zeminler + başlık bantları, damga kutusu, araç ikonu (türe göre),
  barkod, çip/hologram, tırtıklı kenar. `DocumentCard` yeniden yazıldı (API aynı; kapalı kart = nesne boyutu = tıklama
  alanı), `DocumentDesk` tezgâh/masa dizilimi, `WorkArea` tür/genişlik + deterministik seri no. 187/187 test.
- **Değişen dosyalar:** yeni `tools/sprite_gen/doc_art.gd`, `assets/generated/doc/*`, `tests/test_documents.gd`;
  `tools/sprite_gen/generate.gd`, `scripts/ui/{document_card,document_desk,work_area}.gd`
- **Notlar:** Kurallar'da spiral sol kenarda (ortası metni bozardı). 6 belge masada/tezgâhta üst üste biniyor
  (sürüklenerek açılır). Damga kutusu boş — ileride GEÇ/GEÇME damgası basılabilir. Seri no yalnız süs.

## 2026-12-10 — Faz 4a kapanışı: koddan ses efektleri + bağımsız yerleşim doğrulaması
- **Özet:** Kullanıcı "yarım işleri backlog'dan tamamla" dedi. Kenney sesleri staj ağında SSL'e takıldığı için sesler
  koddan sentezlendi: `tools/sfx_gen/generate.gd` (deterministik, 44,1 kHz 16-bit mono) → `assets/audio/generated/`
  12 WAV (stamp_pass/reject, click, paper, warning, coin, barrier, engine_arrive/leave, scan, inspect_link, bell; tepe
  < 0,95). `scripts/ui/sfx.gd` (`Sfx.play`, 6 oyunculu havuz, -9 dB, 70 ms cooldown, M = sessiz). Olaylara bağlandı.
  Müzik yok. `test-ajani` yeni yerleşimi bağımsız doğruladı (`tests/test_layout_verify.gd`, 11 test: 7 günlük tam
  kariyer kilitli/açılmış İNCELE ile, kuyruk, cihaz şeridi, sürükle-bırak); kamyon/tır `vehicle_hit` alanının pencere
  üstüne 28 px taştığını buldu → orkestratör düzeltti (`main.gd` `_layout_vehicle`). Dokümanlar (`notes.md` Görsel
  Stil/Teknoloji, `plan.md` Faz 4) güncellendi. 182/182 test (iki koşu).
- **Değişen dosyalar:** yeni `tools/sfx_gen/generate.gd`, `assets/audio/generated/*.wav`, `scripts/ui/sfx.gd`,
  `tests/{test_sfx,test_layout_verify}.gd`; `scripts/ui/{main,work_area,document_desk,inspect_overlay,yard_view}.gd`,
  `assets/LICENSES.md`, `CLAUDE.md`/`AGENTS.md`, `notes.md`, `plan.md`
- **Notlar:** Sesler kulakla dinlenmedi; denge oyunda ayarlanmalı (özellikle engine/scan/barrier). Karar anında
  stamp + engine_leave + barrier üst üste binebilir. Mute kalıcı değil.

## 2026-12-10 — Yeni ana yerleşim: PP ana ekranının aydınlık uyarlaması (/goal)
- **Özet:** Kullanıcı PP ana ekranını referans verdi ("uyarla ama karanlık havasını değil", kararlar orkestratörde,
  kullanıcı bilgisayar başında değildi). İki ajan paralel çalıştı (sprite + yerleşim). Yeni ekran:
  - Üst şerit (y 0-320): kuşbakışı gümrük sahası (`YardView` baştan): kuyruk (en fazla 5), kulübe çatısı, DUR çizgisi,
    bariyer (4 kare) + lamba, giriş/dönüş şeritleri, bina çatıları, bayraklar, park, ağaçlar, "GÜMRÜK". GEÇ: bariyer
    kalkar, sağa çıkış. GEÇME: dönüş şeridine geçip (aynalı) sola çıkış.
  - Sol alt: gişe penceresi 608×440 (yeni `env/close_bg` fon), belge yuvası, açık ahşap tezgâh (belgeler iki sütun),
    yeni `DeviceStrip` (tarih+saat, "G1/7 A1/8", "₺0 H0 U0/2"); `BoothGlass` silindi.
  - Sağ alt: büyük ahşap masa (`ui/desk` uzun tahta, `ui/desk_edge` pervaz) = İşlem Alanı; "İŞLEM ALANI" yazısı kalktı.
  - Orkestratör kontrolü: masa ilk hâlinde tuğla duvara benziyordu → yeniden çizdirildi. 169/169 test.
- **Değişen dosyalar:** yeni `tools/sprite_gen/topdown_art.gd`, `scripts/ui/device_strip.gd`; silinen
  `scripts/ui/booth_glass.gd`; `scripts/ui/{main,yard_view,work_area,document_desk}.gd`, `scripts/data/game_data.gd`
  (`VEHICLE_TD_SPRITES`), `tools/sprite_gen/{generate,env_art,ui_art}.gd`, `assets/generated/`, `tests/` (test_yard
  baştan, test_counter, test_ui_flow, test_verification), `notes.md`, `CLAUDE.md`/`AGENTS.md`
- **Notlar:** Bağımsız test-ajani doğrulaması kullanıcı tarafından durduruldu; orkestratör tüm testleri ve açılışı
  kendisi doğruladı. Yakın plan araba dar pencerede sağdan biraz kırpılıyor (`SPRITE_VIEW_OFFSET` ince ayar isteyebilir).
  Kuşbakışı araçlar az detaylı. Godot editörü `.md` girintilerini sekmeye çeviriyor; düzeltildi.

## 2026-12-10 — Sol sütun: gişe camı + belge yuvası + tezgâh
- **Özet:** Kullanıcı PP'nin belge gelen bölümünü referans gösterdi (fikir alındı, kopyalanmadı). Sol sütun tek parça gişe:
  üstte cam (yeni `WindowGlass`: ton + yansıma) arkasında yanaşmış araç; ortada `CounterLedge` (ahşap dudak, metal plaka,
  belge yuvası, konuşma ızgarası, pirinç plaka) eski kalın ayrımın yerine; altta ahşap tahtalı tezgâh (eski "Belge
  Tepsisi" başlığı kalktı, ipucu küçük "belge bekleniyor"). Belgeler artık tezgâh kenarının arkasından çıkıp yerine
  kayıyor (`DocumentDesk.emerge_y`). Sürükle-bırak aynı. 163/163 test (2 yeni, `tests/test_counter.gd`).
- **Değişen dosyalar:** `scripts/ui/{main,work_area,document_desk}.gd`, `tools/sprite_gen/{env_art,ui_art}.gd`,
  `assets/generated/ui/{counter_ledge,window_glass,table}.png`, `tests/test_counter.gd`
- **Notlar:** Belgeler yuvanın içinden değil plakanın alt kenarından çıkıyor; sürüklenen belge kenarın üstüne gelirse
  yarısı plakanın arkasında kalıyor; `ui/tray.png` artık kullanılmıyor. Godot editörü `backloglog.md` girintilerini
  yine sekmeye çevirdi, geri alındı.

## 2026-12-10 — Gümrük sahası: yakın plan araç + gümrük arka planı
- **Özet:** Kullanıcı isteği: otoban yerine gümrük görünümü, araç kabine yanaşmış yakın plan (sürücü yok). Sol pencere:
  araba/kamyon/tır kabin-kapı yakın plan sprite'ları (cam karanlık), mühür etiketi görünür/tıklanır, zeminde okunur
  TARTI plakası; arka plan kanopi altı, bina, çit. Sağ cam: yeni `scripts/ui/yard_view.gd` (`YardView`): kanopi +
  "GÜMRÜK" tabelaları, kolonlar, bina, tel çit, bayrak ve projektör direkleri, şerit lambası (kırmızı X / yeşil ok),
  7 kareli bariyer kolu (GEÇ'te kalkar/iner), en fazla 3 araçlık kuyruk (kalan araca göre). GEÇ'te araç pencereden
  çıkar, sahada küçük sprite'la bariyerden geçer; sıradaki araç beklemeden yanaşır. 161/161 test (8 yeni,
  `tests/test_yard.gd`). `kodlama-ajani` yaptı, orkestratör kontrol etti.
- **Değişen dosyalar:** yeni `scripts/ui/yard_view.gd`, `tests/test_yard.gd`; `scripts/ui/main.gd`,
  `tools/sprite_gen/{vehicles,env_art}.gd`, `assets/generated/` (eski env/sky|hills|road ve tam boy araçlar silindi),
  `tests/test_ui_flow.gd`, `CLAUDE.md`/`AGENTS.md`
- **Notlar:** Yakın plandan sahaya geçişte araç ölçeği değişir (tasarım tercihi). Kuyruk/saha araçları küçük ve az
  detaylı; bayraklar sıkışık. `backloglog.md` girintileri iki kez sekmeye dönmüştü; büyük ihtimalle Godot editörünün
  metin editöründe açık olduğu için (Convert Indent on Save). Geri alındı.

## 2026-12-10 — Faz 4a (görsel): piksel art sprite'lar, font, asset altyapısı
- **Özet:** Kullanıcı kararları: karma yol, sprite'ları Claude koddan üretir, depo herkese açık → yalnız serbest lisans.
  `tools/sprite_gen/` (Godot headless betiği, deterministik) 38 PNG üretir: araba, kamyon, tır+dorse, gökyüzü/tepe/yol,
  tartı, ahşap çerçeveler, cam yansıması, pano, belge kâğıdı, tepsi/masa, mühür etiketi, butonlar (9-slice), GEÇ/GEÇME
  damgaları. Palet Endesga 32, ölçek ×4 (`GameData.PIXEL_SCALE`), `scripts/ui/art.gd` (asset yoksa placeholder'a düşer).
  Font: başlık/buton Pixelify Sans (OFL); plaka/sayı/tarih/pano değerleri VT323 (OFL, ₺ içerir) — Pixelify'da Z/2, S/8/5
  karışıyordu (orkestratör kontrolde yakaladı). `assets/LICENSES.md`. 153/153 test. `kodlama-ajani` yaptı.
- **Değişen dosyalar:** yeni `assets/`, `tools/sprite_gen/`, `scripts/ui/art.gd`, `tests/test_art.gd`; `project.godot`,
  `scripts/data/game_data.gd`, `scripts/ui/{main,booth_glass,work_area,document_card}.gd`, `CLAUDE.md`/`AGENTS.md`,
  `references/arastirma-gorsel-ve-asset.md`
- **Notlar:** Hazır araç paketi kullanılamadı: staj ağı kenney.nl / opengameart.org'u SSL hatasıyla engelledi (sertifika
  denetimi kapatılmadı); `tools/sprite_gen/remap.gd` ileride paket eklemek için hazır. Damga sprite'ları üretildi ama
  oyunda kullanılmıyor. Kozmetik: çamlar küçük, "TARTI" kontrastı düşük, bülten/özet panelleri düz renk.

## 2026-12-10 — İNCELE kilitli başlar, gün sonu özetinden satın alınır
- **Özet:** Kullanıcı geri bildirimi (ilk günler çok kolay) üzerine İNCELE başlangıçta kilitli. Kilitliyken buton
  "İNCELE (kilitli)", Space çalışmaz, GEÇME işaretsiz verilir (ihlalliye GEÇME doğru, temize GEÇME hata). Gün sonu
  özetinde "İNCELE satın al (60 ₺)" butonu (yetmezse eksik tutarı yazar); alınınca kariyer boyunca açık, new_game sıfırlar.
  Bülten kilitliyken satın alınabileceğini, alındıktan sonraki gün kurulduğunu duyurur. İNCELE açıkken davranış eski gibi.
  `kodlama-ajani` yaptı, orkestratör kontrol etti. 146/146 test (9 yeni). Ayrıca sağ üst bölme duvardan cama çevrildi
  (orkestratör, `a27e804`).
- **Değişen dosyalar:** `scripts/data/game_data.gd` (`INSPECT_PRICE`), `scripts/logic/career_state.gd`,
  `scripts/ui/{main,work_area}.gd`, yeni `tests/test_inspect_unlock.gd`, `tests/{test_ui_flow,test_verification}.gd`,
  `notes.md`, `plan.md`
- **Notlar:** Fiyat (60 ₺) ve satın alma yeri (gün sonu özeti) orkestratörün geçici seçimi; kullanıcı fiyatı sonra
  belirleyecek. Para dengesi oynanarak denenmedi. Satın almada ayrı "-60 ₺" satırı yok, yalnız toplam para düşer.

## 2026-12-10 — Kulübe içinden görünüm: 2×2 ekran yerleşimi + Tartı Fişi
- **Özet:** Kullanıcının çizimine göre ekran yeniden kuruldu: sol üst pencere (araç soldan gelir, tartı platformunda
  durur; GEÇ → sağa çıkar, GEÇME → sola döner, kırpan çerçeve), sağ üst kulübe iç duvarı (raf, saat, pano; göstergeler
  duvardaki panoda), sol alt belge tepsisi (belgeler kayarak gelir, kapalı), sağ alt İşlem Alanı (belgeler fareyle
  sürüklenip açılır, üst üste biner, tıklanan öne gelir, tepsiye geri sürüklenebilir; GEÇ/GEÇME/İNCELE/TARA sağ kenarda).
  Tartı göstergesi kaldırıldı; ağırlık kuralı açık günlerde "Tartı Fişi" belgesi (plaka, ağırlık, tarih, saat) gelir,
  Konşimento ağırlığıyla İNCELE ile bağlanır. `kodlama-ajani` yaptı, orkestratör kontrol etti. 137/137 test.
- **Değişen dosyalar:** yeni `scripts/ui/{booth_wall,document_desk}.gd`; `scripts/ui/{main,work_area,document_card,
  inspect_overlay}.gd`, `scripts/logic/rule_checker.gd` (yalnız `FIELD_SLIP_WEIGHT` takma adı), `tests/test_ui_flow.gd`,
  `tests/test_verification.gd`, `notes.md`, `CLAUDE.md`/`AGENTS.md`
- **Notlar:** Sürükleme testlerde programatik doğrulandı, gerçek fareyle henüz denenmedi. İstisna: mühür etiketi ve araç
  gövdesi pencerede İNCELE hedefi olarak kaldı (Gün 6-7 kuralları için). X-Ray kartı TARA'dan sonra tepsiye gelir.
  Bülten/gün sonu/oyun sonu panelleri yalnız alt satırı kaplar.

## 2026-12-09 — Faz 2 + Faz 3: İNCELE modu, uyarı sistemi, 7 günlük kariyer
- **Özet:** Kullanıcı hedefiyle ("Faz 3 sonuna kadar subagent'larla komuta et, izin isteme") orkestratör yönetti.
  - Faz 2 (`0f6a1bf`): `RuleChecker.compare` (alan çifti), İNCELE modu (Space; kırmızı çizgi + Tutarsızlık;
    GEÇME yalnız işaretli tutarsızlıkla), uyarı sistemi (günde 2 ücretsiz, sonra −5 ₺).
  - Faz 3a (`a37a844`): `DayRules` + `data/days/day_01..07.tres` (1 plaka, 2 izin tarihi, 3 yasaklı yük,
    4 ağırlık, 5 X-Ray, 6 mühür, 7 ruhsat), `CareerState` (para taşınır, gider, iflas, oyun tamamlandı),
    mühür/ruhsat veri ve kuralları (eski rng dizisi korunarak).
  - Faz 3b (`6ca2fee`): Gümrük Bülteni, aktif kurallara göre kartlar (İzin, Konşimento, Kurallar, Ruhsat, X-Ray/TARA),
    türe göre araç silueti, tartı, mühür etiketi, gün sonu kariyer özeti, iflas / Oyun tamamlandı ekranları.
  - test-ajani bağımsız doğrulama: 16 test, gerçek hata yok. Gözlemi üzerine günlük gider 30 → 40 ₺ (30 ile
    oynayarak iflas imkânsızdı).
  - 130/130 test. UI üzerinden programatik 7 günlük kariyer tamamlanıyor.
- **Değişen dosyalar:** `scripts/logic/*` (yeni `day_rules.gd`, `career_state.gd`), `scripts/ui/*` (yeni
  `inspect_overlay.gd`), `data/days/`, `tests/` (yeni `test_compare`, `test_warnings`, `test_day_rules`,
  `test_career`, `test_ui_flow`, `test_verification`), `plan.md`, `CLAUDE.md`/`AGENTS.md`
- **Notlar:** Temiz araca GEÇME arayüzden yapılamaz (işaret gerektiği için). Yanlış karar pratikte yalnız ihlalli
  aracı geçirmek. Kayıt/yükleme, ses, sprite'lar Faz 4. Kullanıcı henüz kendisi oynamadı.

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
