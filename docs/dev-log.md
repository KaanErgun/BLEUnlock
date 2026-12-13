# Geliştirme ölçüm günlüğü

Bu dosya tarihli kanıt arşividir; güncel durum yalnız `../To-Do.md` içindedir.

## 2026-10-19 — Faz 1

Başlangıç `c02632d`; davranışı koruyan çıkarım `1159fe2`; RSSI düzeltmesi `cd1c871`;
son ölçülen kod `24ca799`. Xcode 27.1 (27A9275), macOS 27.2 (26B5112a).

### Komut ve sonuçlar

| Ölçüm | Sonuç | Yerel kanıt |
|---|---|---|
| Başlangıç `./scripts/check.sh` | exit 0, 3,57 s; yalnız unsigned build, test yok | `build/evidence/f1/baseline-check.log` |
| Çıkarım sonrası `./scripts/check.sh` | exit 0, 5,23 s; 121 kontrol, 2 grup | `build/evidence/f1/extraction-check.log` |
| Son kod `./scripts/check.sh` | exit 0, 27,61 s; 352 kontrol, 4 grup; kaynak korumaları geçti | `build/evidence/f1/final-native-check.log` |
| Yerelleştirme | 8 locale, 38 Localizable anahtarı, 4 AboutBox anahtarı; plist ve Swift referans paritesi geçti | aynı gate çıktısı |
| Önbellekten bağımsız build | exit 0, `BUILD SUCCEEDED`; arm64 + x86_64, minimum macOS 12.0 | `build/evidence/f1/fresh-build.log` |
| Diff biçim kontrolü | `git diff --check`: exit 0 | yerel git çıktısı |

Son bağımsız derleme komutu:

```sh
xcodebuild -project BLEUnlock.xcodeproj -scheme BLEUnlock -configuration Debug \
  -destination 'generic/platform=macOS' -derivedDataPath build/f1-fresh \
  CODE_SIGNING_ALLOWED=NO build
```

Normal artifact: `build/check/Build/Products/Debug/BLEUnlock.app`.
Bağımsız artifact: `build/f1-fresh/Build/Products/Debug/BLEUnlock.app`.
Normal Debug binary SHA-256:

```text
BLEUnlock: 9031b3bdb1d7dfcb3a38df01238fd41c226ae9fd4900594387f61834bb593188
BLEUnlock.debug.dylib: a8bc36a0681bdb8d1ba3b777f5f5c734109ec78f67a3f7129f80343f1f92543e
```

Debug yürütülebilir dosyası giriş sarmalayıcısıdır; asıl kodu taşıyan debug dylib de
ayrıca hash'lendi. Gate ve bağımsız derleme uygulamayı çalıştırmaz veya imzalamaz.

### Test kapsamı ve negatif kanıt

- Unlock: 200 kontrol; 64 guard birleşimi, UTF-16 blok eşdeğerliği, zaman sınırı,
  bütün geçerli eşikler ve geçersiz girişler.
- RSSI: 28 kontrol; 127/0/pozitif/hata reddi ve negatif ölçümlerin korunması.
- AppRuntime: 96 kontrol; üretimdeki 11 yöntemin aynı gövdesiyle gerçek Foundation Timer,
  toplam üç uyandırma isteği, beş saniyelik aralık, yeniden kurma ve iptal yolları;
  blok/Return öncesi kilit kontrolü, olay üretimi başarısızlığı.
- BLESampling: 28 kontrol; üretimdeki üç yöntemin aynı gövdesiyle ilk geçersiz okumada
  polling'in sürmesi, geçersiz örneğin tazeliği yenilememesi, 10 saniye sonrası pasife
  dönüş, geçerli örnekle sürenin uzaması ve pasif/izlenmeyen cihaz ayrımı.
- Test kaynak çıkarımı yalnız test sınırıdır: gerçek app başlatılmaz; CGEvent, BLE,
  uygulama, Keychain ve IOKit yan etkileri taklit edilir. Yöntem bulunamazsa derleme
  öncesinde hata verir. Üretimde scheduler/DI katmanı eklenmedi.
- İzole geçici kopyalarda eksik/fazla çeviri anahtarı, bozuk plist, Swift referans
  uyuşmazlığı, sıfır test dosyası ve Swift derleme hatası exit 1 verdi.
- Kasıtlı başarısız assert, dördüncü wake isteğine izin veren değişiklik ve ilk RSSI
  öncesi polling kurulumunu kaldıran değişiklik exit 133 verdi; çıkarılacak yöntemin
  kaybolması exit 1 verdi. Geçici kopyalar kaldırıldı.
- Logger interpolasyonları incelendi: yalnız sabit enum nedeni, RSSI, sayısal durum/hata
  kodu ve deneme sayısı. Parola, isim, MAC, UUID veya ham hata açıklaması yok.

### UI önce/sonra

Gerçek `setRSSIThreshold` yöntemi sentetik `-70` başlangıç ayarı ve yalnız bellek içi
preferences ile ayrı AppKit penceresinde çalıştırıldı. Kaynak dil tablosu `tr.lproj`.
BLE, Keychain ve gerçek UserDefaults kullanılmadı.

- Önce: `build/evidence/f1/threshold-before.png`; `initial= placeholder=-70`, boş OK
  sonrası `after_empty=0 saved=Optional(0)`.
- Sonra: `build/evidence/f1/threshold-after.png`; `initial=-70 placeholder=`, boş OK
  sonrası `after_empty=-70 saved=nil`.
- Çıktılar: `threshold-before.log`, `threshold-after.log` (aynı kanıt dizini).
- Görseller AppKit içerik görünümü render'ıdır; native materyal/başlık çubuğu tam pencere
  görüntüsü olarak değerlendirilmez. Değişen metin alanı iki görüntüde de incelendi.

### Ortam tanılaması ve sınırlar

Sandbox derlemesi ve daha sonra normal Xcode erişimiyle incremental derleme exit 0
vermesine rağmen `error: the following command failed with exit code 0 but produced no
further output` mesajını bastı. Mesaj kaynak hatası olarak kabul edilmedi; yeni
`build/f1-fresh` dizininde bağımsız derleme yapıldı. Bu derleme `BUILD SUCCEEDED` verdi
ve söz konusu hata satırı bulunmadı. Xcode ayrıca iOS CoreSimulator sürüm uyumsuzluğunu
bildirdi; macOS hedefi derlendi. Deprecated API ve mevcut Run Script uyarıları kaldı;
yeni implicit-capture uyarısı giderildi. Ortam bileşenleri değiştirilmedi.

Canlı BLE/telefon, gerçek kilit/açma, uyku/uyanma assertion ömrü, izin ve imzalı kurulum
senaryoları çalıştırılmadı. Gerçek parola kullanılmadı. Bu ölçümler için Faz 2 güvenlik
çalışması ve test imzası kararı beklenir. SDK `IOPMAssertionDeclareUserActivity`
açıklaması assertion'ın ekran uyku ayarına bağlı olduğunu belirtir; 60 saniyede sıfır
assertion beklentisi plandan çıkarıldı. Burada kanıtlanan özellik yeni wake çağrılarının
sınırlı olmasıdır; gerçek ekranın uyanması değildir.

## 2026-10-19 — onaylı yerel kurulum

Kod: `3b274a4`, `master`. Kullanıcının kurulumu tamamlama onayıyla eski uygulama
durduruldu; yedekleme, Release imzası, kurulum ve canlı kontrol yapıldı.
`checkAccessibility` artık açma kapalı veya yalnız uyandırma durumunda izin istemez;
sentetik Fn olayları kaldırıldı. Açma etkinse SDK'daki resmi event-post izin API'leri
kullanılır. Gerçek metot çıkarımına dört senaryo/12 kontrol eklendi.

### Ölçülen sonuçlar

| Kontrol | Sonuç | Kanıt (`build/evidence/local-install/`) |
|---|---|---|
| `./scripts/check.sh` | exit 0; 4 grup, 364 kontrol; 8 locale paritesi ve kaynak korumaları geçti | `check.log` |
| Release, generic macOS | exit 0, `BUILD SUCCEEDED`; x86_64 + arm64 | `release-final.log` |
| İç helper, ardından ana uygulama imzası | Developer ID Application: Kaan ERGUN, Team `NG4TFJYB52`, hardened runtime | `signature.log` |
| Kurulu paket `codesign --verify --deep --strict` | exit 0; disk ve designated requirement geçerli | `installed-signature.log` |
| Kurulu paket/build karşılaştırması | 28 dosyanın tamamının SHA-256 değeri eşit | bağımsız dosya karşılaştırması |
| Çalışan süreç | PID 14114, `/Applications/BLEUnlock.app/Contents/MacOS/BLEUnlock`, 12 dakika 35 saniye yaşam süresi anlık ölçüldü | `process-sample.txt`, `ps` |
| Bluetooth ve bağlantı | 21:58:22 state=5; 21:58:26 yakın sinyal -44; 21:58:27 bağlantı kuruldu ve aktif moda geçti | `runtime-latest.log` |
| Sürekli RSSI | 22:00:43–49 arasında dört okuma (-59, -59, -58, -57), 2 saniye aralık; her biri kabul edildi | `rssi-live.log` |
| Gerçek kilit | İlk başlatmada henüz radyo hazır/sinyal yokken 30 saniyelik timeout; 21:47:57 `lock_verified` bildirimi | `runtime-latest.log` |
| Parola yolu | Kayıtlarda `unlock_attempt`/`password_typed` yok; kalıcı tercihler açmayı kapatıyor | filtrelenmiş loglar ve `defaults read` |

364 kontrolün dağılımı: Unlock 200, RSSI 28, AppRuntime 108, BLESampling 28.
Gate donanım/TCC davranışını taklit eder; canlı kanıt yalnız tabloda ölçülen kapsamdır.
Ekranın sonradan açıldığına dair bildirim, uygulamanın parolayı yazdığı anlamına gelmez.
İlk kilit bir kontrollü telefon uzaklaştırma testi değildir; Bluetooth kullanılabilir
olmadan da mevcut sinyal-timeout davranışının devreye girdiğini gösterir.

İmza içten dışa ve ayrı entitlement dosyalarıyla, `--options runtime --timestamp=none`
kullanılarak atıldı. Notarization veya ağda yayın yapılmadı. Sandbox içinden eski
uygulama için alınan imza hatası normal kullanıcı bağlamında tekrarlanmadı; eski ve
yeni imzaların sonuçları normal kullanıcı bağlamında ölçüldü.

Kurulu ana binary SHA-256:

```text
6b7f9b0ae87a75e8d864b76c4d984d73a34925e3292e0c98b3279ac55b20543f
```

Paket sürüm alanı `1.12.2 (796)` olarak kaldı; yeni bir genel release/tag oluşturulmadı.
Bu yerel derlemenin kimliği commit + binary hash'tir. Tercihler: `unlockRSSI=1`,
`wakeWithoutUnlocking=true`; eski `lockRSSI=-75`, cihaz seçimi ve `launchAtLogin=true`
korundu. Otomatik parola yazma ve yakınlıkla uyandırma bu modda kapalıdır. Keychain
parolası okunmadı/değiştirilmedi. TCC veritabanına yazılmadı, korumalar gevşetilmedi.

### Yedek ve geri dönüş

Özel kullanıcı dizini:
`~/Library/Application Support/BLEUnlock/Backups/20261019-2143/`.

- `BLEUnlock.app`: önceki doğrulanmış uygulama kopyası; `original-installed.app`:
  kurulum sırasında taşınan asıl eski paket.
- `preferences.plist`: önceki ayarların `defaults export` çıktısı; parola/token/secret
  anahtarı bulunmadı. Cihaz seçimi içerdiğinden repo dışında ve özel dizindedir.
- `SHA256.json`: ilk uygulama kopyası ve ayarların 53 dosyalık manifesti; tüm hash'ler
  doğrulandı. Ayar dosyası `plutil -lint` kontrolünden geçti.
- Uygulama geçici dizine `ditto` ile geri açıldı; imza ve binary byte eşitliği geçti.
  Deneme dizini kontrol sonrası kaldırıldı. Gerçek tercih geri yükleme çalıştırılmadı.

Gerekirse aşağıdaki yerel geri dönüş, uygulama menüden kapatıldıktan sonra uygulanır.
Yeni paketi de yedeğe taşır; kayıtlı parolaya dokunmaz. Eski tercihler içindeki otomatik
parola girişini yeniden açmamak için iki güvenli tercih tekrar uygulanır.

```sh
set -e
backup="$HOME/Library/Application Support/BLEUnlock/Backups/20261019-2143"
stage='/Applications/.BLEUnlock-restore.app'
if pgrep -x BLEUnlock >/dev/null; then
  echo 'Quit BLEUnlock before restoring.' >&2
  exit 1
fi
test ! -e "$stage"
test ! -e "$backup/replaced-3b274a4.app"
ditto "$backup/BLEUnlock.app" "$stage"
codesign --verify --deep --strict "$stage"
mv /Applications/BLEUnlock.app "$backup/replaced-3b274a4.app"
if ! mv "$stage" /Applications/BLEUnlock.app; then
  mv "$backup/replaced-3b274a4.app" /Applications/BLEUnlock.app
  exit 1
fi
defaults import jp.sone.BLEUnlock "$backup/preferences.plist"
defaults write jp.sone.BLEUnlock unlockRSSI -int 1
defaults write jp.sone.BLEUnlock wakeWithoutUnlocking -bool true
codesign --verify --deep --strict /Applications/BLEUnlock.app
```

### Eksik görsel ve oturum doğrulaması

Bilgisayar aracı uygulama/Finder yüzeylerinde `timeoutReached` ve `cgWindowNotFound`
verdi. Menü görseli alınamadı; yeni kurulumun görsel doğrulaması tamamlanmış sayılmaz.
`getApp` çağrısı uygulamayı başlatmış olsa da AX okuması başarısız oldu; çalışma
kanıtı süreç, imza ve uygulamaya filtrelenmiş loglardır. Geniş tanılama logu silindi;
yalnız ilgili uygulamanın güvenli sayısal/sabit mesajları saklandı. Yeniden oturum açma,
login item, kontrollü tam uzaklaşma/yaklaşma matrisi ve parola ile otomatik açma
çalıştırılmadı. Uygulama yalnız kilitleme modunda açık bırakıldı.

## 2026-10-19 23:24–23:28 — yaklaşınca ekranın açılmaması

Kurulu kod `3b274a4`; repo HEAD `497a360`. Kullanıcı uzaklaşınca ekranın kilitlendiğini,
geri dönünce açılmadığını bildirdi; ardından Bluetooth cihazlarının çalışmaya devam
ettiğini netleştirdi. Salt okunur süreç, tercih, kaynak ve log incelemesi yapıldı.

- `bluetoothd` PID 604, başlangıç 2026-10-18 21:47:50; launchd `runs=1`,
  `last exit code=(never exited)`. Servis çöküp yeniden başlamış görünmüyor.
- BLEUnlock PID 14114, başlangıç 21:47:26; kurulu binary SHA-256 önceki kurulumla aynı.
- İnceleme başında `unlockRSSI=1` bulundu. `AppDelegate.updatePresence` ve
  `startWakeAttempts` bu değerde uyandırmayı engelliyor. İlk kurulumdaki yalnız
  kilitleme seçimi bildirilen davranışı açıklıyor; Bluetooth çökmesi çıkarımı yapılmadı.
- Kullanıcı inceleme sırasında eşiği menüden değiştirdiğini doğruladı. Salt okunur
  ölçümlerde sırasıyla 1, -30 ve -55 görüldü; 23:27:52'de -55 sabit kaldı.
  `wakeWithoutUnlocking=true` ve `wakeOnProximity=true`, `lockRSSI=-75` ölçüldü.
- 23:26:43–49 canlı log akışında dört geçerli RSSI okuması (-51, -51, -50, -51)
  iki saniye aralıkla alındı. Bu sinyal -30 eşiğine ulaşmaz, -55 eşiğini karşılar.
- Son 90 dakikanın filtrelenmiş uygulama geçmişi olay dökümü vermedi; olay anı
  yakınlaşması doğrudan logdan yeniden kurulamadı. Bluetooth hata filtresindeki watchdog
  kurma/kaldırma mesajları bir çökme veya timeout kanıtı olarak değerlendirilmedi.

İnceleme sırasında uygulama/servis durdurulmadı; ayar veya kod değiştirilmedi. Derleme
ve testler yeniden çalıştırılmadı. Yeni -55 ayarıyla fiziksel uzaklaşma/yaklaşma çevrimi
henüz doğrulanmadı; uyandırma ayarlardan etkin, otomatik parola girişi kapalıdır.

## 2026-10-19 23:29–23:33 — otomatik açma davranışının geri getirilmesi

Kullanıcı yaklaşınca yalnız ekranın uyanmasını değil, uygulamanın kayıtlı parolayla
kilidi açan asıl işlevini istedi. Kurulumda bu işlevin kapatılması kullanım beklentisini
karşılamamıştı. Kurulu kod `3b274a4` değiştirilmeden yalnız `wakeWithoutUnlocking`
tercihi false yapıldı. Son okumalar: `unlockRSSI=-55`, `lockRSSI=-75`,
`wakeOnProximity=true`, `wakeWithoutUnlocking=false` (23:33:09).

Sonradan erişilebilen olay kaydı, önceki sorunu doğrudan gösterdi:

- 23:27:37.922: `wake_request attempt=1 status=0`.
- 23:27:38.016: `display_wake`; ardından `unlock_skipped reason=wakeWithoutUnlocking`.

Sistem Ayarları → Privacy & Security → Device Control and Data Access ekranındaki
BLEUnlock anahtarı açık görüldü; izin anahtarı değiştirilmedi. Sistem TCC veritabanının
salt okunur sorgusu `authorization denied` verdi; bunun yerine izin arayüzü kullanıldı.
BLEUnlock menüsünün AX okuması yine `timeoutReached` verdi; tam uygulama menüsü
görsel kontrolü yapılmış sayılmaz.

Doğrulanmış eski BLEUnlock süreci PID 14114 durduruldu ve aynı kurulu paket yeniden
başlatıldı: PID 29772, başlangıç 23:32:11. 23:32:20'de Bluetooth state=5,
23:32:26'da `connection_established` ve aktif moda geçiş görüldü. 23:32:47 süreç
örneği ana thread'in normal AppKit olay döngüsünde olduğunu gösterdi; başlangıçta
Keychain veya izin modalında bekleme saptanmadı. Parola araçlarla okunmadı/girilmedi;
uygulamanın mevcut normal Keychain başlangıç akışı kullanıldı. Bluetooth servisi
aynı PID 604 olarak çalışmayı sürdürdü.

Kaynak değişmediğinden derleme/headless testler tekrarlanmadı. Ayarların etkin olması,
henüz gerçek parola gönderimi veya başarılı kilit açma kanıtı değildir; yeni ayarla
fiziksel uzaklaşma/yaklaşma çevrimi beklenir. Faz 2'de kayıtlı CGEvent yarışları ve
gecikmiş callback sınırlamaları bu tercih düzeltmesiyle çözülmüş sayılmaz.

## 2026-10-19 23:34–23:46 — imza değişiminden sonra otomatik açma izninin onarımı

Kurulu kod `3b274a4`, inceleme başlangıcı repo HEAD `5be7704`. Kullanıcı makinenin
uyandığını fakat parmak iziyle kendisinin açmak zorunda kaldığını bildirdi.

### Kök neden ve onarım

- 23:34 ve 23:35'teki iki gerçek çevrimde `display_wake` → `unlock_attempt` →
  `password_typed` → `unlock_still_locked` izlendi. Sonradan gelen `unlock_ok`
  kullanıcı Touch ID müdahalesiydi. Gönderme çağrısına ulaşılması teslim kanıtı değil.
- 23:34:36.704'te macOS TCC, BLEUnlock PostEvent isteğini eski geliştirici Team ID'si
  `42LGPQYC7M` ile doğrulamaya çalıştı; `SecStaticCodeCheckValidity()` sonucu
  `-67050`, `PostEvent → Accessibility` sonucu `Auth:Denied (Service Policy)` oldu.
  Kurulu paket Team ID'si `NG4TFJYB52`. Ayarlar anahtarının açık görünmesi, yeni
  imzanın yetkili olduğunu göstermiyordu. Tuş kodu veya zamanlama değişikliği yapılmadı.
- Kullanıcı izin yenilemesini açıkça onayladı ve macOS doğrulamasını Touch ID ile
  tamamladı. Sistem Ayarları → Device Control and Data Access içindeki yalnız
  BLEUnlock kaydı kaldırıldı, tam `/Applications/BLEUnlock.app` yeniden eklendi.
  Yeni satırın açık olduğu AX arayüzünden doğrulandı; TCC veritabanı düzenlenmedi.
- PID 29772 kimliği doğrulanarak normal sonlandırıldı. Aynı paket 23:41:45'te
  PID 31676 ile başlatıldı. `codesign --verify --deep --strict` çıkış 0;
  Team ID `NG4TFJYB52`, binary SHA-256
  `6b7f9b0ae87a75e8d864b76c4d984d73a34925e3292e0c98b3279ac55b20543f` değişmedi.
  Bluetooth servisi aynı PID 604 olarak çalıştı; tanılama araçlarıyla parola
  okunmadı/değiştirilmedi. Uygulama kendi normal Keychain açma akışını kullandı.

### Ölçülmüş sonuç

- 23:41:45.476: yeni imzaya `status: 0`, PostEvent için `Auth:Allowed (System Set)`.
- 23:42:47.383: gerçek yaklaşma algısı `rssi=-55`; `.480`: `display_wake` ve
  `unlock_attempt`; `.991`: WindowServer isteğinde de yeni imza kabulü ve
  `Auth:Allowed`; `.992`: `password_typed`.
- 23:42:48.408: `unlock_ok source=notification` — gönderme çağrısından 416 ms sonra.
  Bir saniyelik kontrolde `unlock_still_locked` gelmedi. Kullanıcı aynı denemede
  Touch ID kullanmadan açılma için “denedim sıkıntısız çalışıyor” dedi.
- İzleme sürerken ikinci çevrim: 23:43:23.385 `presence=false` ve `lock_requested`,
  `.478` `lock_verified`, 23:43:28.595 `display_sleep`; 23:43:41.382 `presence=true`,
  `.453` `display_wake`, `.960` `password_typed`; 23:43:42.278 `unlock_ok`.
  İkinci açılmada parola gönderme çağrısından bildirime 318 ms ölçüldü.
- Üçüncü çevrim: 23:44:55.494 `lock_verified`, 23:45:00.625 `display_sleep`,
  23:45:01.476 `display_wake`, `.982` `password_typed`, 23:45:02.288 `unlock_ok`;
  üçüncü açılmada 306 ms ölçüldü.
- Kanıt: `build/evidence/local-install/unlock-permission-renewed.log` ve
  `build/evidence/local-install/unlock-after-permission-repair.log`; filtreli yerel
  tanılama dosyalarıdır, parola/cihaz kimliği içermez.

Uygulama kodu değişmediği için build ve headless testler yeniden çalıştırılmadı.
İlk TCC reddini dar zaman aralığında yeniden dışa aktarma denemesi sıfır kayıt verdi;
iki satır bekleyen assertion çıktı 1 ile durdu ve kanıt dosyası yazmadı. Teşhis daha
önce başarıyla okunan olay kaydına, onarım kanıtı canlı log akışına dayanır.
Bilgisayar aracının uygulama AX çağrısı `timeoutReached`, ekran görüntüsü çağrısı
`SCStreamErrorDomain -3811` verdi; ekran görüntüsü elde edilmedi. İzin arayüzünün
AX durumu, çalışan paket/imza, TCC sonucu ve gerçek açma bildirimi ayrı doğrulandı.
Tam donanım/oturum matrisi ve Faz 2 yarış koşulu düzeltmeleri bu onarıma dahil değildir.

## 2026-10-29 — çalışan sürüm ve yapılacaklar doğrulaması

Repo HEAD `620c419`; uygulama kodu `3b274a4`. Çalışma ağacındaki önceki belge
değişiklikleri korundu. `To-Do.md` güncellendi; yeni faz uygulamasına başlanmadı.

- Salt okunur süreç incelemesi: PID 1562, başlangıç 20 Ekim 2026;
  yürütülebilir dosya `/Applications/BLEUnlock.app/Contents/MacOS/BLEUnlock`.
- Kurulu sürüm `1.12.2 (796)`, bundle ID `jp.sone.BLEUnlock`, Developer ID
  Application: Kaan ERGUN (`NG4TFJYB52`), Intel ve Apple Silicon evrensel paket.
  `codesign --verify --deep --strict --verbose=2` çıkış 0, `valid on disk` ve
  `satisfies its Designated Requirement`.
- Kurulu paket ile `build/local-install/Build/Products/Release/BLEUnlock.app`
  altındaki 28 dosyanın SHA-256 manifesti eşit. Ana binary SHA-256:
  `6b7f9b0ae87a75e8d864b76c4d984d73a34925e3292e0c98b3279ac55b20543f`.
  Önceki kurulum kanıtıyla da aynı; yeniden kurulum gerekmedi.
- `git diff --name-only 3b274a4 -- BLEUnlock BLEUnlock.xcodeproj Launcher Tests scripts`
  boş çıktı: mevcut kaynaklarda kurulu sürümden sonra değişiklik yok.
- `./scripts/check.sh` çıkış 0: unsigned Debug build, 8 locale / 38 anahtar /
  4 AboutBox anahtarı; dört test paketi, toplam 364 kontrol (108 AppRuntime,
  28 BLESampling, 28 RSSI, 200 Unlock); kaynak korumaları geçti.
  Kanıt: `build/evidence/status-2026-10-29/check.log`. Xcode ortam/provisioning,
  birden fazla destination ve build phase uyarıları verdi; gate başarısız olmadı.
- Eski `/private/tmp/BLEUnlock-upstream-pr` klasörü yok; `git worktree list`
  kaydı prunable. Katkı dalı ve `5447451`, `7cfd984` commitleri hâlâ mevcut.
  Listede geçici çalışma kopyasının hazır olduğu ifadesi düzeltildi.

Uygulama, tercihler ve izinler değiştirilmedi; çalışan süreç yeniden başlatılmadı.
Bu turda GUI, gerçek kilitleme/açma ve login item çevrimi çalıştırılmadı. Headless
testlerin platform yan etkileri taklittir; güncel TCC veya donanım kabul testi
yerine geçmez. Belge değişiklikleri commit edilmedi, push yapılmadı.

## 2026-10-29 — yaklaşınca açılmama / gecikme teşhisi

HEAD `620c419`, kurulu kod `3b274a4`, PID 1562. Kullanıcı yaklaşınca açılmama veya
gecikme bildirdi. Uygulama ve güç kayıtları salt okunur incelendi.

- Mevcut tercihler: `unlockRSSI=-60`, `lockRSSI=-70`, `lockDelay=2`,
  `wakeOnProximity=true`, `wakeWithoutUnlocking=false`.
- 12:17:28.640 `presence=false reason=away`, ardından kilit isteği;
  12:17:28.791 kilit bildirimi, 12:17:33.864 ekran uykusu.
- 12:17:40 ve 12:18:13 `read_timeout`; arada bağlantı kuruldu ve yeniden
  bağlantı istekleri görüldü. Bu kesintilerin radyo/cihaz kök nedeni belirlenmedi;
  geçmiş debug RSSI örnekleri bulunmadığından dönüş anı geriye dönük ölçülemedi.
- 12:18:56 uygulamaya sistem uykusu bildirimi. `pmset`: 12:19:01 pilde
  `Idle Sleep`, 12:19:08 kısa `DarkWake`, 12:19:13 `Maintenance Sleep`.
  12:19:34 gerçek uyanma nedeni `pwrbtn ... /UserActivity Assertion`.
- 12:19:34.598 ekran uyanışında `unlock_skipped reason=absent`.
  12:19:35.446 kilit açılma bildirimi; 12:19:35.589 ilk yakınlık `rssi=-53`.
  12:19:35.823 açma denemesi planlandı; 12:19:36.324 `not_locked` ile atlandı.
  Bu olayda uygulama parola göndermedi; kilit yakınlık algısından önce açıldı.
- 40 saniyelik canlı akış çıkış 0: 20 RSSI okuması, -59 ile -51 dBm,
  yaklaşık 2 saniye aralık. Bu ölçümde tüm örnekler -60 açma eşiğini karşıladı.
- Güç tercihlerinde pil için `sleep=1`, adaptör için `sleep=0` ölçüldü.
  Kaynakta `wakeDisplay()` yalnız ekranı uyandırma isteği yapıyor; otomatik
  sistem uykusunu önleyen assertion yok. Sistem uyurken `startWakeAttempts`
  ve `tryUnlockScreen` kapıları kapalı.

Sonuç: incelenen olayda tam sistem uykusu yakınlıkla uyanmayı engelleyen doğrulanmış
bir koşuldur. Bu, uyku öncesi bağlantı kesintilerinin veya tüm gecikmelerin nedeninin
çözüldüğü anlamına gelmez. README ekran uykusu / sistem uykusu sınırını açıklıyor.

Olası değişiklik: kullanıcı seçimiyle, yakınlıkla uyandırma açıkken otomatik idle
uykusunu engellemek; ekran uykusunu serbest bırakmak. Apple'ın
`kIOPMAssertionTypePreventUserIdleSystemSleep` sözleşmesi kapak kapatma, menüden
uyku ve düşük pil uykusunu engellemez:
https://developer.apple.com/documentation/iokit/kiopmassertiontypepreventuseridlesystemsleep
Pilde ek tüketim nedeniyle bu davranış henüz uygulanmadı; kullanıcı kararı gerekiyor.

Kanıtlar: `build/evidence/trigger-2026-10-29/incident.log`, `power.log`, `live.log`.
Uygulama kodu/ayar/izin/güç politikası değiştirilmedi. Gerçek yeni kilit/açma çevrimi
yapılmadı. Yalnız belgeler değiştiği için build ve test tekrarlanmadı;
`git diff --check` çıkış 0.

## 13 Aralık 2026 — Menü paneli ve yerel değişim

Yerel uygulama kodu `32a4c0f` (önceki yerel taban `ae7a65a`). Orijinal proje tabanı
`2eeb35d`, katkı dalı `contrib/menu-panel`, kodu `8d551bf`. Xcode 27.2 ve macOS 27.2
kullanıldı. Aşağıdaki yerel kanıtlar `build/evidence/menu-20261213/` dizinindedir.

| Kontrol | Ölçüm | Kanıt |
|---|---|---|
| `./scripts/check.sh` | Çıkış 0. İmzasız Debug derlendi. AppRuntime 108, BLESampling 28, Menu 36, RSSI 28, Unlock 200 olmak üzere 400 kontrol geçti. 8 dilde 55 anahtar ve 4 AboutBox başlığı doğrulandı. | `check-installed-source.log` |
| Orijinal proje | Ayrı, geçici kaynak kopyasında imzasız Debug derlendi. Xcode 27 için komutta `MACOSX_DEPLOYMENT_TARGET=12.0` kullanıldı. Saf menü testinde 36 kontrol geçti. Orijinal 10.13 hedefi, sürüm ve workflow dosyaları değiştirilmedi. | `pr-build.log`, `pr-tests.log` |
| Önce ve referans | Kurulu eski menü ile bu Mac’teki Vorssaint paneli görüntülendi. | `before.png`, `vorssaint.png` |
| Yalıtılmış arayüz | Gerçek panel kaynakları sentetik cihaz ve etkisiz sistem işlemleriyle çalıştırıldı. Türkçe sekmeler, eşik sınırı, 5 saniyeden 15 saniyeye gecikme seçimi, yalnız uyandırma, uzun cihaz adı, Almanca açık tema ve kapalı eşikler incelendi. | `panel-tr.png`, `behavior-tr.png`, `settings-tr.png`, `rssi.png`, `behavior-second.png`, `wakeoff.png`, `long-tr.png`, `empty-light.png` |
| Konum ve kapanma | İlk denemede panelin üst kenarı −73 pt idi. İçerik boyutu açılmadan önce hesaplanınca üst kenar 29 pt oldu. Aynı simgeye yeniden basma, Esc ve başka uygulamaya geçme ile kapanma sınandı. | `clip.png`, `panel-tr.png`, `classic-tr.png` |
| İmzalı yerel derleme | `build/menu-install/Build/Products/Release/BLEUnlock.app` için arm64 ve x86_64 derlendi. Launcher ardından ana paket Developer ID ile, hardened runtime ve `--timestamp=none` kullanılarak imzalandı. | `release.log`, `signature.log` |
| Yerinde kurulum | `codesign --verify --deep --strict` çıkış 0. Önceki designated requirement ve yetkiler aynı. Kurulu 28 dosyanın SHA-256 özeti derleme ile eşleşti. Cihaz dahil 13 tercih korundu. PID 958 kapatıldı. PID 30668 yalnızca `/Applications/BLEUnlock.app` üzerinden çalıştı. | `installed-signature.log`, özel dizindeki `before.json` ve `after.json` |
| Canlı arayüz | Kurulu panelde üç sekme açıldı. Kayıtlı eşikler −80 ve −60 dBm, gecikme 2 saniye ve kayıp süresi 30 saniye göründü. Sağ tıkla klasik menü açıldı. 8 saniyede 4 BLE okuması alındı. Farklı gözlem aralığında erişilebilirlik ağacındaki panel değerleri −66, −66 ve −65 dBm oldu. | `installed-behavior.png`, `installed-settings.png`, `live-signal.log`, `panel-rssi.log` ve özel dizindeki `installed-status.png` |
| Katkı | Kullanıcı onayıyla yalnızca katkı dalı fork’a gönderildi. Fork Actions gönderimden önce ve sonra kapalıydı. [PR #199](https://github.com/ts1/BLEUnlock/pull/199) 16 dosya, tek commit ve hedef `ts1:master` ile doğrulandı. | `pr-url.txt`, `pr.md` |

Özel yedek dizini `~/Library/Application Support/BLEUnlock/Backups/menu-20261213-125304/`.
Önceki paket `BLEUnlock-before.zip` içinden geçici bir dizine açıldı. İmza doğrulandı ve
28 dosyanın tamamı eski kurulumla eşleşti. `preferences.plist` cihaz tercihi içerdiği
için yalnız bu dizindedir. Geri dönüş gerekirse uygulama kapatılır, arşivden çıkan paket
doğrulanır, çalışan paketin yerine konur ve aynı konumdan başlatılır. Tercihler otomatik
olarak geri alınmaz. Yeni ana çalıştırılabilir dosyanın SHA-256 özeti
`0b22edc7e5d3cb56c58c9d807853bf2e42714c542f6091808426600e997a2a6e`.

**Gerçek kullanım testi** bu turda yapılmadı. Açık çalışmayı kesmemek için ekran kilidi
tetiklenmedi. Eski macOS sürümleri, tam sistem uykusu, yeniden oturum açma, gerçek parola
girişi ve TCC yetkisinin uçtan uca geçerliliği bu ölçümün dışındadır. Notarization,
sürüm yayını veya yerel master gönderimi yapılmadı.

İsteğe bağlı deneme için açık belgeleri kaydedin ve parolayla elle oturum açabildiğinizden
emin olun. Cihaz yakındayken paneldeki sinyalin değiştiğini gözleyin. Mac uyanıkken
cihazı uzaklaştırın. Sinyal eşik altında kaldığında ayarlanan gecikme, tamamen kaybolduğunda
sinyal kaybı süresi sonunda kilit beklenir. Cihazı geri getirin. Kilit açma etkin ve yalnız
uyandırma kapalıysa yeterli sinyalde açılma beklenir. Sorun olursa elle oturum açıp yalnız
saati ve hangi adımın başarısız olduğunu kaydedin. Parola veya cihaz kimliği paylaşmayın.

## 13 Aralık 2026 — Çoklu cihaz kuralları ve yerinde değişim

Yerel kod `2e61978`, yerel taban `6ee7206`. Katkı dalı `contrib/device-rules` üzerindeki
`23cb9e2`, orijinal `2eeb35d` üzerine hazırlanmış menü değişikliği `8d551bf` ile birlikte
çalışır. Ölçümler macOS 27.2 ve Xcode 27.2 ile yapıldı. Aşağıdaki yerel kanıtlar
`build/evidence/rules-20261213/` altındadır.

| Kontrol | Ölçüm | Kanıt |
|---|---|---|
| Yerel doğrulama | `./scripts/check.sh` çıkış 0. İmzasız Debug derlendi. AppRuntime 220, BLESampling 114, DeviceRule 157, DeviceRuleStore 52, Menu 38, RSSI 28, Unlock 200 olmak üzere 809 kontrol geçti. Sekiz dilde 78 anahtar ve 4 AboutBox anahtarı eşleşti. | `gate-final.log` |
| Katkı dalı | Ayrı kopyada imzasız Debug derlemesi çıkış 0. Xcode komutunda hedef 12.0, orijinal projede 10.13. Menu, DeviceRule, DeviceRuleStore ve BLESampling toplam 361 kontrol geçti. Sekiz dilde parite sağlandı. Eski macOS sürümlerinde çalıştırılmadı. | `pr-check.log`, `pr-build.log` |
| Arayüz, önce ve sonra | Önceki menü tek cihaz gösteriyordu. Gerçek düzenleyici ve panel kaynakları, sanal BLE cihazlarıyla ayrı bir uygulamada çalıştırıldı. Saat yakın, telefon uzakken VEYA sağlandı ve VE sağlanmadı. İç grupta yakındaki kulaklıkla sonuç yeniden sağlandı. | `../menu-20261213/panel-tr.png`, `panel-or.png`, `panel-and.png`, `panel-nested.png` |
| Düzenleyici | Eski cihazla başlama, alt grup, zaten eklenen cihazlar, kaydetme, yeniden açma, grubu değiştirme, silme ve iptal sınandı. Eksik grupta Kaydet kapalı. Bozuk kayıt uyarısı görüldü. | `rule-single.png`, `rule-empty.png`, `rules-picker.png`, `rule-or.png`, `rule-nested.png`, `rule-reopened-light.png`, `rule-corrupt.png` |
| Geçişler | Sanal saat ve radyo ile eksik sinyal, cihaz başına zaman aşımı, bağlantı kaybı, uyku ve dönüş sınandı. Eşik veya süre değiştiğinde eski yakın kararı iptal edildi. Gecikmeli açma, Keychain dönüşü, parola parçaları ve Return için uygunluk denetimi etkisiz sistem çağrılarıyla sınandı. | `gate-final.log`, `Tests/BLESampling/main.swift`, `Tests/AppRuntime/main.swift` |
| Yerinde kurulum | `build/rules-install/Build/Products/Release/BLEUnlock.app` arm64 ve x86_64 derlendi. Launcher ve ana paket mevcut Developer ID, hardened runtime ve `--timestamp=none` ile imzalandı. Önceki imza şartı ve yetkiler aynı. Geri açılan yedekte 28 dosya eski kurulumla eşleşti. Atomik değişimin ardından yeni kurulumda da 28 dosya derlemeyle eşleşti. `codesign --verify --deep --strict` çıkış 0. | `release.log`, `signature.log`, `install.log`, `installed-signature.log` |
| Canlı doğrulama | PID 30668 kapandı. Yalnızca `/Applications/BLEUnlock.app` üzerinden PID 37434 çalıştı. Kayıtlı cihaz bağlandı, etkin izlemeye geçti ve 8 saniyede 4 ölçüm alındı. Durum panelinden Edit rule açıldı. Alt grupta cihaz seçici 5 saniyede sinyal veya eklenmiş olma bilgisi bulunan 9 satır gösterdi. İptal sonrasında eski cihaz ve çoklu kural anahtarı dahil 14 tercih karşılaştırması eşleşti. Altı saniyede üç yeni ölçüm geldi. | `live-connect.log`, `live-signal.log`, `after-cancel.log`, `live-editor.log`, özel dizinde `installed-status.png`, `installed-rule-editor.png`, `installed-group.png` |
| Üst proje | Kullanıcı onayıyla yalnızca katkı dalı gönderildi. İlk denemede geçici çalışma ağacındaki orijinal workflow için yerel kanca işlemi durdurdu. Fork istisnası doğrulandı. Ana çalışma ağacından tek dal gönderildi, workflow farkı yoktu. Fork Actions önce ve sonra kapalıydı. [PR #200](https://github.com/ts1/BLEUnlock/pull/200) hedefi `ts1:master`. İki commit ve 23 dosya, ilk commit menü PR’ı [#199](https://github.com/ts1/BLEUnlock/pull/199). Uzak master `ae7a65a` olarak kaldı. | `pr-url.txt`, `pr.md` |

Özel yedek dizini `~/Library/Application Support/BLEUnlock/Backups/rules-20261213-131733/`.
Önceki uygulama `BLEUnlock-before.zip`, tercihler `preferences.plist`, dosya özetleri
`before.json` ve `after.json` içinde. Yeni çalıştırılabilir dosyanın SHA-256 özeti
`c1d33f6b0b57c1e029404995ee070b75029e74147708c2fa9d9e1e21ba207262`.
Geri dönüşte uygulamayı kapatıp arşivden çıkan paketin imzasını doğrulayın ve
`/Applications/BLEUnlock.app` yerine koyun. Önceki sürüm grup okuyamadığı için
grup kaydedilmişse önce tek cihaza dönün veya geri dönüşte o cihazı yeniden seçin.
Sürüm numarası 1.12.2 (796) kaldı. Notarization ve dağıtım yapılmadı.

<a id="gercek-cihaz-denemesi"></a>
### Gerçek cihaz denemesi

Bu turda fiziksel olarak yalnızca kayıtlı cihaz izlendi. Başka birinin cihazını yanlışlıkla
eklememek ve oturumu kesmemek için gerçek grup kaydedilmedi ve ekran kilitlenmedi.
Gerçek parola teslimi, izinler ve sistem uykusundan sonra üç cihazın birlikte geri gelmesi
sanal deneyin kapsamı dışındadır. Kilit kontrolü ile tuş teslimi hâlâ atomik değildir.

1. **Hazırlık · 1 dk.** Açık belgeleri kaydedin. Mac’in parolasını elle girebildiğinizden
   emin olun. Cihazları Mac’in yanına getirin. Kulaklık kutudayken yayın yapmıyorsa
   çıkarın. Mac uyanık kalsın. İlk denemede “Şimdi kilitle”ye basmayın.
2. **Kurulum · 2 dk.** Menü çubuğundaki kilit simgesine tıklayıp **Durum → Kuralı düzenle…**
   (**Status → Edit rule…**) seçin. Üstte **Tümü (VE)** seçili olsun. Saat üst grupta
   kalsın. Kayıtlı cihaz farklıysa önce eksi düğmesiyle taslaktan çıkarın ve
   **Cihaz ekle** ile saati seçin. **Grup ekle** ile açılan kutuda
   **En az biri (VEYA)** seçin. Aynı kutunun içindeki **Cihaz ekle** ile telefonu,
   sonra kulaklığı ekleyin. İsimleri düzenleyin. Özette **Saat VE (Telefon VEYA Kulaklık)**
   görünüyorsa kaydedin. Emin değilseniz **İptal** mevcut seçimi korur.
3. **İlk kontrol · 1 dk.** Hepsi yakındayken kural sağlanmalı. Saati ve kulaklığı
   Mac’in yanında bırakıp telefonu uzaklaştırın. Telefon “Uzakta” veya “Algılanmadı”
   olduğunda da kural sağlanmalı. Bu aşamada Mac kilitlenmemeli.
4. **Kilit ve dönüş · 1–3 dk.** Saat yakında kalsın. Kulaklığı da uzaklaştırın.
   Bu Mac’te sinyal ortalaması −80 dBm altına indikten sonra 2 saniye, sinyal
   tamamen kaybolursa son ölçümden itibaren 30 saniye sonunda kilit beklenir.
   Telefon uzaktayken yalnız kulaklığı geri getirin. Saat ve kulaklık yakınken
   kural yeniden sağlanmalı. Açma eşiği −60 dBm. Ekran uyuyorsa ve kendiliğinden
   uyanmadıysa bir tuşla uyandırın. Gerekirse kilidi elle açın.
5. **Zorunlu cihaz · 1–2 dk.** Telefon ve kulaklık yakındayken saati uzaklaştırın.
   Kural bozulmalı ve Mac kilitlenmeli. Saati geri getirin. Tek cihaza dönmek için
   editörde diğer satırları ve boş grupları kaldırıp kaydedin. Beklenmeyen sonuçta
   yalnızca saati, adım numarasını ve yakın/uzak durumlarını kaydedin.
   Parola, cihaz adı veya kimliği paylaşmayın.

## 13 Aralık 2026 — Güvenli bölge

Yerel taban `09e6b34`, uygulama kodu `97742b0`. Üst projeye katkı için
`contrib/device-rules` dalındaki `23cb9e2` üzerine `contrib/safe-zone` dalında
`3d0f458` hazırlandı. Aşağıdaki kanıtlar macOS 27.2 ve Xcode 27.2 ile
`build/evidence/zone-20261213/` altında alındı.

| Kontrol | Sonuç | Kanıt |
|---|---|---|
| `./scripts/check.sh` | Çıkış 0. İmzasız Debug derlemesi, 10 grupta 1.172 kontrol, sekiz dilde 101 anahtar, 4 AboutBox ve 2 konum izni metni doğrulandı. | `gate-final.log` |
| Konum davranışı | SafeZone 153, SafeZoneStore 50, SafeZoneMonitor 76 kontrol. Sentetik konum ve gerçek Core Location mesafe hesabıyla sınır, doğruluk, kayıt, silme, izin değişimi, ters sırada ölçüm, uyku ve gerçek zamanlayıcıyla geçerlilik sonu sınandı. | `Tests/SafeZone*/main.swift` |
| Uygulama davranışı | AppRuntime 304 kontrol. Bekleyen kilit, betik, bildirim ve medya etkilerinin tek kez işlenmesi, yakınlık dönüşü ve elle kilitleme sınandı. Konum tek başına uyandırma veya parola girişini tetiklemedi. | `Tests/AppRuntime/main.swift` |
| Üst proje tabanı | Geçici kaynak kopyasında 7 grupta 640 kontrol ve imzasız Debug derlemesi geçti. Komutta `MACOSX_DEPLOYMENT_TARGET=12.0` kullanıldı. Projenin 10.13 hedefi, sürümü ve workflow dosyaları korundu. | `pr-check.log`, `pr-build.log`, `pr.md` |
| Yalıtılmış arayüz | Üretim düzenleyicisi ve sahte konum kaynağıyla Türkçe açık ve koyu tema, 200 m başlangıcı, 250 m’ye ayarlama, kayıt, yeniden açma, anahtar değişimi, dışarı çıkma, silme, izin reddi ve ±550 m ölçüm hatasında kaydın engellenmesi denendi. | `zone-setup-tr.png`, `zone-center-tr.png`, `zone-inside-tr.png`, `zone-toggle-tr.png`, `zone-normal-tr.png`, `zone-outside-tr.png`, `zone-remove-tr.png`, `zone-denied-tr.png`, `zone-coarse-tr.png` |
| İmzalı kurulum | arm64 ve x86_64 Release derlendi. Launcher ve ana paket aynı Developer ID ile hardened runtime ve `--timestamp=none` kullanılarak imzalandı. Yetkiler ve imza şartı eşleşti. Yedekteki 28 dosya, değişimden sonra kurulu 36 dosya SHA-256 ile karşılaştırıldı. Yeni 8 izin tablosu pakette. `codesign --verify --deep --strict` çıkış 0. | `release.log`, `signature.log`, `install.log`, `installed-signature.log` |
| Canlı uygulama | PID 37434 kapandı. Tek süreç PID 42138, `/Applications/BLEUnlock.app`. BLE yeniden bağlandı ve 8 saniyede 3 örnek geldi. Güvenli bölge ekranı açıldı, merkez seçilmemişken Kaydet devre dışıydı. İptal sonrasında 15 tercih eşleşti. | `live-connect.log`, `live-signal.log`, `live-editor.log`, `installed-editor.png`, özel dizinde `panel-before.png` ve `panel-after.png` |

Yedek ve kişisel ekran görüntüleri `~/Library/Application Support/BLEUnlock/Backups/zone-20261213-133650/`
altında. Gerekirse uygulamayı kapatıp bu dizindeki `BLEUnlock-before.zip` arşivinden
çıkan imzalı paketi `/Applications/BLEUnlock.app` yerine koyun. Önceki sürüm bölgeyi
okumaz. `preferences.plist` yalnızca geri dönüş için saklandı. Yeni çalıştırılabilir
dosyanın SHA-256 özeti `8c41620fc4ad73af1f3da2f91bc6d920b827fae9524968503eda0b4784e14ffb`.
Sürüm numarası 1.12.2 (796) olarak kaldı. Yerel master gönderilmedi.

<a id="bolge-denemesi"></a>
### Gerçek konumla deneme

Konum izni kullanıcıya bırakıldı. Kurulum sırasında gerçek konum alınmadı, bölge
kaydedilmedi ve ekran kilitlenmedi. Gerçek izin akışı, sınır geçişi, sistem uykusu,
pil tüketimi ve eski macOS sürümlerinde çalışma bu ölçümlerin dışındadır.

1. **Bölgeyi oluştur · 1–2 dk.** Güvenli saydığın yerde menü çubuğundaki kilide tıkla.
   **Status → Safe zone → Use current location** yolunu izle. Türkçe arayüzde
   **Durum → Güvenli bölge → Bu konumu kullan**. macOS izin isterse izin ver.
   Yarıçapı ölçüm hatasından büyük ve güvenli saydığın alanı aşmayacak şekilde seç.
   Doğruluk yeterli değilse tekrar ölç. **Bölgede otomatik kilitle** kapalı kalsın.
   Kaydet. Panelde otomatik kilitlemenin duraklatıldığını görmeden denemeye geçme.
2. **Bölge içinde · 1 dk.** Açık belgelerini kaydet ve parolayla elle giriş yapabildiğinden
   emin ol. Mac uyanıkken cihazını uzaklaştır. Birden çok cihaz varsa yakınlık kuralını
   bozacak cihazları uzaklaştır. Panelde cihazlar uzakta görünse de BLEUnlock kilitlememeli.
   Bu ayar macOS’un kendi ekran zaman aşımını etkilemez.
3. **İçeride kilitleme açık · 1–2 dk.** Önce cihazları geri getir. Bölgede otomatik
   kilitlemeyi açıp kaydet. Tekrar uzaklaştırdığında normal gecikmeyle kilitlenmeli.
   Cihazlar hâlâ uzaktayken ayarı açmak veya bölgeyi kaldırmak hemen kilitleyebilir.
   Denemeden sonra istediğin ayara dön. **Şimdi kilitle** iki ayarda da çalışmalı.
4. **Bölge dışında · ilk uygun çıkışta 1–2 dk.** Bölge içi kilitleme kapalıyken Mac’i
   bölge dışına götür. Ölçümün yenilenmesini ve panelin dışarıda olduğunu göstermesini bekle.
   Cihazlar uzaktayken normal kilitleme çalışmalı. Bölgeye giriş tek başına kilidi açmamalı.
   Konum hizmeti kapatılırsa veya son ölçüm 120 saniyeye ulaşırsa normal kurallar geçerlidir.
   Sonuçları paylaşman gerekirse adım ve durum bilgisi yeterli. Koordinat paylaşma.

## 13 Aralık 2026 — Cihaz başına kilitleme ve açma eşikleri

Yerel uygulama `b01557d`, üst proje için `43cfd1c`. Kullanıcı onayıyla yalnız
`contrib/device-thresholds` dalı gönderildi. [PR #201](https://github.com/ts1/BLEUnlock/pull/201)
açık olarak doğrulandı. Üst proje tabanı `master` olduğundan #199 ve #200 de farkta
görünüyor. #200 üzerindeki ek değişiklik tek commit. Üst projenin iş akışları
değişmedi, fork üzerinde Actions gönderim öncesi ve sonrasında kapalıydı.
Güvenli bölge dalı ve yerel `master` gönderilmedi.

### Otomatik testler ve görsel denetim

Kanıt dizini `build/evidence/thresholds-20261213/`.

- `./scripts/check.sh` çıkış 0. İmzasız Debug derlemesi, 10 grupta 1.503 kontrol,
  8 dilde 109 anahtar, 4 AboutBox ve 2 konum izni metni, kaynak korumaları geçti.
  Ayrıntılar `gate-b01557d.log` içinde. Süre ve radyo testlerinde benzetim kullanıldı.
- Aynı −65 dBm sinyalinde saat yakın, telefon gecikme sonunda uzak, kulaklık iki
  eşik arasında belirsiz kaldı. VE/VEYA sonucu, eşik sınırları, değişmeyen cihazın
  sayacı, eski kayıt, bozuk kayıt, genel kapatma, uyanış ve bekleyen açma işleminin
  iptali sınandı.
- Katkı dalının yalıtılmış kopyasında macOS 12 hedefli imzasız Debug derlemesi,
  4 grupta 682 kontrol ve 8 dilde 86 anahtar ile 4 AboutBox metni geçti.
  `pr-check.log`, `pr-build.log` ve `pr-verified.log` kaydedildi.
- Önceki arayüz `../rules-20261213/rule-nested.png` ve `../rules-20261213/panel-nested.png`.
  Yeni düzenleyici ve panel `calibrated-tr.png` ve `panel-custom-tr.png`.
  Yalıtılmış uygulamada saat −81/−65, telefon −75/−55 olarak kaydedildi, kulaklık
  genel ayarı izledi. Uygulama yeniden açılınca değerler korundu. Saatin sıfırlanması
  iptal edildiğinde değerler değişmedi. Kaydedildiğinde yalnız saat varsayılana döndü.
  `reopened.log`, `reset-draft.log`, `cancel.log`, `reset-saved.log` ve `reset-de.png`.
  Kapalı işlem ve yalnız uyandırma için `off-tr.png`, `wake-editor-tr.png`,
  `wake-panel-tr.png`. Tek cihazda 1 dBm değişim `single-editor-tr.png` ve
  `single-panel-tr.png` ile kontrol edildi.

### Yerinde güncelleme

İmzalı Release paketi x86_64 ve arm64 için derlendi. Uygulama ve Launcher'ın
Developer ID imza koşulları ve yetkileri önceki paketle aynı. Sürüm 1.12.2 (796).
`codesign --verify --deep --strict` başarılı. Uygulamanın çalıştırılabilir dosyasının
SHA-256 özeti `5d1b912e29ee9a9e15e8eb96b47da2e73071d31b638360f4bc2489c877fcfde1`.
`release.log`, `sign.log` ve `install.log` kaydedildi.

Önceki paket ve tercihler
`~/Library/Application Support/BLEUnlock/Backups/thresholds-20261213-135627/`
altında. Yedekten çıkarılan 36 dosya eski kurulumla, yeni kurulumun 36 dosyası
imzalı derlemeyle eşleşti. Geri dönüş gerekirse uygulamayı kapatıp
`BLEUnlock-before.zip` içindeki uygulamayı `/Applications/BLEUnlock.app` yerine koy.
Önceki sürüm cihaz başına eşikleri kullanmaz. Yedek tercihler özel veri içerir.

Güncellemeden sonra yalnızca `/Applications/BLEUnlock.app` çalışıyordu.
15 tercih anahtarı varlık ve değer bakımından yedekle aynı kaldı. İki BLE bağlantısı
kuruldu, 10 saniyede toplam 10 sinyal örneği gözlendi. `live-connect.log`,
`live-signal.log` ve `installed-controls.log` kaydedildi. İki gerçek cihazda da
ayrı kilit ve açma denetimleri ile genel −80/−60 dBm çifti görüldü. İptal ile
çıkıldı. Kişisel bilgiler içerebilen `panel-before.png`, `panel-after.png` ve
`installed-editor.png` yalnızca özel yedek dizininde tutuldu. Bu denemede gerçek
eşikler değiştirilmedi, ekran kilitlenmedi ve parola girişi sınanmadı.

<a id="esik-denemesi"></a>
### Her cihazın eşiklerini ayarlama ve gerçek deneme

1. **Hazırla · 30 sn.** Açık belgelerini kaydet. Gerektiğinde parolanla oturum
   açabildiğinden emin ol. Mac uyanık kalsın. Güvenli bölge otomatik kilitlemeyi
   duraklatıyorsa kilit denemesini bölge dışında yapabilirsin. Genel ayarlarda
   kapalı olan işlemler cihaz eşiği değişince de kapalı kalır.
2. **Ölç · 1–2 dk.** Menü çubuğundaki kilitten **Status → Edit rule…**
   (**Durum → Kuralı düzenle…**) yolunu aç. Her cihazın yanındaki dBm değerini
   masada 10–15 saniye izle. Sonra yalnız o cihazı kilitlenmesini istediğin
   mesafeye götürüp değerleri tekrar izle. İkinci cihaz için de tekrarla.
   −55 dBm, −75 dBm’den daha güçlüdür.
3. **Ayarla · 1 dk.** Örneğin bir cihaz masada −55, uzakta −82 civarında
   ölçülüyorsa **Lock / Kilitle** için −75 ve **Unlock / Kilidi aç** için −60 ile
   deneyebilirsin. Her cihaz için kendi ölçümünü kullan. Listeden değer seçebilir,
   oklarla 1 dBm değiştirebilirsin. Açma değeri kilitleme değerine eşit veya
   daha yüksek olmalı. Bir değeri değiştirip **Save / Kaydet** dediğinde ikisi
   birlikte o cihaza özel olur. Genel ayara dönmek için o satırdaki
   **Use defaults / Varsayılana dön** seçeneğini kullanıp kaydet.
4. **Dene · 1–2 dk.** İki cihaz da yakındayken birini uzaklaştır. Ortalama sinyal
   kilitleme eşiğinin altında ayarladığın gecikme boyunca kalmalı. Sinyal tamamen
   kaybolursa zaman aşımını bekle. İki cihazlı **VE** kuralında birinin uzaklaşması
   kilit için yeterli. **VEYA** kuralında ikinci cihaz da uzaklaşınca kilitlenmeli.
   Açmayı denemek için VE’de ikisini, VEYA’da birini geri getir. Açma eşiğine
   ulaşıldığında ve otomatik açma etkinse Mac açılmalı. Yalnızca uyandırma
   seçiliyse ekran uyanır, kilit kalır. Çok erken kilitleniyorsa ilgili cihazın
   kilit değerini biraz düşür. Uzaktan açılıyorsa açma değerini biraz yükselt.

## 13 Aralık 2026 — Güvenli bölge izin penceresi ve bekleme süresi

Yerel kod `5ba0250`, katkı dalı `c49870a`. Kanıtlar `build/evidence/zone-fix-20261213/`
dizininde. Önceki imzalı uygulamada **Locating…** etkin kalıyor, **Save** açılamıyordu
(`before-locating.png` ve `before-ax.log`). 14.03’te `locationd`, Hardened Runtime
açıkken konum yetkisi eksik olduğu için izin penceresini göndermediğini bildirdi
(`diagnosis.log`). İzin durumu belirsiz kaldı. Önceki sentetik konum kaynağı ve
imzasız derleme bu sorunu yakalayamazdı.

Ana uygulamaya `com.apple.security.personal-information.location` yetkisi eklendi.
Kaynak denetimi eski dosyayı reddetti (`entitlement-negative.log`). Yanıtsız izin ve
ölçüm istekleri 30 saniyede kesiliyor, kaynak sıfırlanıyor ve kullanıcı yeniden
deneyebiliyor. Önceki konum istisnayı yeniden etkinleştiremiyor. Başarısız ölçüm
taslağın yanlışlıkla kaydedilmesini engelliyor. Kayıtlı bölge korunuyor.

- `./scripts/check.sh` çıkış 0, 10 grupta 1.550 kontrol. Debug derlemesi, 8 dilde
  110 anahtar, 4 AboutBox metni, 2 konum izin açıklaması ve kaynak denetimleri geçti
  (`gate-final.log`). Sentetik yanıtsız kaynakla kısaltılmış zaman aşımı ve ikinci
  denemenin başarılı olduğu iki görünüm `timeout-tr.png` ve `retry-tr.png`.
- Üst projeye uyarlanan dalın yalıtılmış kopyasında macOS 12 hedefli imzasız Debug
  derlemesi, 7 grupta 687 kontrol ve 8 dilde yerelleştirme denetimi geçti
  (`pr-build.log`, `pr-check.log`).
- İmzalı Release 1.12.2 (796), x86_64 ve arm64. Aynı Developer ID, aynı imza koşulları,
  ana uygulamada yalnız konum yetkisi eklendi. Launcher değişmedi. Arşivden açılan
  eski paketin 36 dosyası ve yeni kurulumun 36 dosyası kendi kaynaklarıyla eşleşti.
  `codesign --verify --deep --strict` geçti. Yeniden başlatmada tek süreç çalıştı
  ve 15 tercih anahtarı aynı kaldı (`release.log`, `sign.log`, `install.log`).
  SHA-256 `2074264112305172c38db1bf98f33f5d69182fc6d5e9b55feb215fdaeb06544e`.
  Önceki paket ve ayarlar `~/Library/Application Support/BLEUnlock/Backups/zone-fix-20261213-140817/`
  altında. Geri dönüş için uygulamayı kapatıp `BLEUnlock-before.zip` içindeki paketi
  yerine koymak mümkün. Önceki sürümde konum yetkisi eksiktir.
- 14.09.11’de kullanıcı tarafından başlatılmış isteği yeni uygulamada tekrarladım.
  macOS izin istemini gösterdi ve 14.09.14’te konum ölçümü geldi. **Save** etkinleşti
  (`after-prompt.log`, `after-ax.log`). İzin yanıtını ve bölge kaydını kullanıcıya
  bıraktım. Kayıt sonrasında 14.09.21 ve 14.10.21’de arka arkaya ölçümler görüldü.
  Pencere yeniden açıldığında **Inside** doğrulandı (`periodic.log`,
  `saved-zone-status.log`, `after-inside.png`). Konum dışındaki 14 tercih aynı kaldı.
  Koordinatlar kanıtlara yazılmadı. Fiziksel sınır geçişi ve gerçek kilit/açma çevrimi
  denenmedi. Bu sürümde bölge yalnızca BLEUnlock’un otomatik kilitlemesini duraklatır.

## 13 Aralık 2026 — Doğrulanmış bölgede Mac’in kilidini açık tutma

Yerel kod `66e8074`, üst projeye katkı `be750d4`. Kullanıcının talebiyle önceki
kilitleme istisnasına isteğe bağlı konumla açma eklendi. Eski kayıtlarda ve yeni
bölgelerde ek seçenek kapalıdır. Uyarı onaylanıp kaydedilince cihaz kuralına gerek
olmadan elle kilitleme sonrasında bile kilit açma denenebilir. Mac’in yanında
başka biri varsa oturuma erişebilir. Bu ayarı yalnız erişimini denetleyebildiğin
yerlerde kullan. Bölge içinde otomatik kilitlemeyi açmak ek seçeneği de kapatır.

### Otomatik doğrulama ve görsel kanıt

Kanıt dizini `build/evidence/zone-access-20261213/`.

- İlk AppRuntime turunda `Release zone access on session change` denetimi başarısız
  oldu. Sahte izleyici, gerçek izleyicinin askıya alma bildirimini iletmiyordu.
  Deneme ortamı düzeltildi ve iki kaynakla kullanıcı geçişi yeniden sınandı.
  `./scripts/check.sh` çıkış 0. Debug derlemesi, 10 grupta 1.863 kontrol,
  8 dilde 116 anahtar, 4 AboutBox metni, 2 izin metni ve kaynak korumaları geçti
  (`gate-first.log`, `gate-final.log`).
- Üst proje dalının yalıtılmış kopyasında macOS 12 hedefli imzasız Debug derlemesi,
  7 grupta 833 kontrol ve 8 dilde yerelleştirme denetimi geçti. Katkı dalından
  çıkarılan gerçek uygulama yöntemleriyle ayrıca 151 kontrol yapıldı. Donanım,
  Keychain, oturum ve tuş teslimi bu testlerde benzetildi. `pr-check.log`,
  `pr-build.log` ve `pr-runtime.log`.
- Konumla açma için en çok 10 saniyelik doğrulanmış ölçüm aranıyor. İki farklı
  kaynaktan aynı kilit için ikinci konum denemesinin engellenmesi, cihaz
  belirsizliği, başkasının oturumu, geçersiz ayar, kayıp izin, uyku ve işlem
  sırasında koşul değişikliği denetlendi. Mevcut sistem geneli tuş teslimi ile
  kilit kontrolü atomik değildir. Eşzamanlı harici açılmada risk sürer.
- Eski arayüz `installed-before.png`. Sentetik bölge ile kapalı, onay, açık,
  kaydı yeniden açma, normal kilidi etkinleştirme ve genel açmayı kapatma
  akışları `off-tr.png`, `warning-tr.png`, `on-tr.png`, `reopened-en.png`,
  `lock-on-en.png` ve `blocked-tr.png`. Yeni kurulumun durum alanı
  `installed-after.png` ve `installed-ax.log`. Gerçek koordinatlar görüntülerde yok.

### Yerinde kurulum ve güç yönetimi

- `/Applications/BLEUnlock.app` 1.12.2 (796) x86_64 ve arm64. Developer ID imza
  koşulları, uygulama kimliği, giriş yardımcısı ve yetkiler aynı kaldı. Önceki
  arşivden açılan 36 dosya ve yeni kurulumun 36 dosyası kaynaklarıyla eşleşti.
  `codesign --verify --deep --strict` geçti. Çalışan tek süreç doğrulandı.
  `release.log`, `sign.log`, `install.log`. Çalıştırılabilir dosyanın SHA-256 özeti
  `8c5b8f27c9e7bf688583fe4163d8327844192897104b044fa47cc0b1bcf48e81`.
- Geri dönüş için uygulamayı kapatıp
  `~/Library/Application Support/BLEUnlock/Backups/zone-access-20261213-142524/BLEUnlock-before.zip`
  içindeki paketi yerine koy. Önceki sürümde konumla açma yoktur. Yedekteki
  `preferences.plist` özel veri içerir.
- İlk açılışta 15 ayar anahtarı yedekle aynıydı. Düzenleyicide yeni seçenek
  etkinleştirilip bölge yeniden kaydedildi. Bu sırada yeni konum ölçümü geldi.
  Kayıtlı merkezin birebir karşılaştırması farklı çıktı. İki merkez arasında
  yarım metreden az fark var. Son kaydı korudum. Yarıçap ve diğer 14 ayar
  değişmedi. Durum **Inside**, **Keep Mac unlocked** açık, **Auto-lock inside
  this zone** kapalı (`verify-final.log`).
- `pmset -g assertions` ile gerçek `BLEUnlock Safe Zone` kaydı doğrulandı.
  Kalan süre 65 saniyeye düştükten sonra aynı kimlikle 99 saniyeye, sonraki
  yenilemede 109 saniyeye çıktı. Tek kayıt vardı (`pmset-check.log`,
  `pmset-renew.log`, `pmset-latest.log`). Bağımsız kısa süreli güç testlerinde
  iki sürümün her birinde 57 kontrol ve bir saniye altındaki süre için 20 kontrol
  geçti (`main.log`, `upstream.log`, `fraction.log`). [Apple’ın ekran uykusu
  belgesi](https://developer.apple.com/documentation/iokit/kiopmassertiontypepreventuseridledisplaysleep)
  bu isteğin kapsamını açıklar. Kapak kapatılması, zorunlu uyku, ilk giriş veya
  FileVault açılışı için bu özellik çalışmaz. Genel güç ve kilit ayarları değiştirilmedi.

## 13 Aralık 2026 — Ekran uykusunu konumla kilit açmadan ayırma

Uygulama kodu `705a4df`, üst projeye katkı `14c8537`. Kanıtlar
`build/evidence/zone-display-20261213/` altında. Konumla kilit açma yeni bölge
taslağında seçili, ekranı açık tutma kapalı. Kayıt, merkez veya yarıçap değişikliği
için konumla açma onayı gerekiyor. Eski kayıtlar mevcut izinlerini koruyor.
Ekran tercihi olmayan eski kayıtta ekran uykusu serbest.

### Derleme ve karar kontrolleri

- `./scripts/check.sh` çıkış kodu 0. On grupta 2.173 kontrol, sekiz dilde
  119 anahtar, dört AboutBox ve iki konum izni metni geçti. İlk derlemede Xcode
  `error: the following command failed with exit code 0 but produced no further output`
  yazdı. Aynı kaynaklarla tekrar çalıştırılan son kontrolde bu ileti yok.
  `gate-first.log`, `gate-final.log`. Ayrı Release derlemesi başarılı, `release.log`.
- `contrib/safe-zone` yalıtılmış kopyada macOS 12 hedefli x86_64 ve arm64 Debug
  derlemesini geçti. Yedi grupta 1.097 kontrol, sekiz dilde 111 anahtar, dört
  AboutBox ve iki konum izni metni doğrulandı. Üretimden alınan 26 uygulama
  metoduyla 206 ek kontrol geçti. `pr-check.log`, `pr-build.log`, `pr-runtime.log`.
  İki kaynak ağacında da izlenen Info.plist değişmedi.
- Uyuyan ekranda yeni konum, kilit bildirimi, BLE gelişi ve bekleyen uyandırma
  zamanlayıcısı denendi. Ekran uyandığında eski konumun yenilenmesi, ekran
  tercihinin yetki vermemesi ve bölge dışına çıkış da kapsandı. Bu kontroller
  gerçek parola, klavye girişi, Bluetooth ya da fiziksel konum kullanmadı.
- Önceki ekran `../zone-access-20261213/installed-after.png`. Yalıtılmış
  düzenleyicide `default-tr.png`, `warning-tr.png`, `reopened-en.png`,
  `awake-en.png`, `display-only-tr.png`, `normal-lock-tr.png`, `cleared-tr.png`.
  İlk kayıtta onay penceresi görüldü. Pencere kapanınca test aracı
  `AXError -25205` döndürdü. Kaydedilen üç ayar ve yeniden açılan pencere
  ayrı ayrı doğrulandı. Bölge içinde kilitlemeyi açmak her iki seçimi de temizliyor.

### Kurulu sürüm ve güç ayarları

- `/Applications/BLEUnlock.app` 1.12.2 (796), x86_64 ve arm64. Ana uygulama
  ve giriş yardımcısı aynı Developer ID imza şartlarını ve yetkileri koruyor.
  `codesign --verify --deep --strict` geçti. Önceki arşiv ve kurulan paket için
  36’şar dosya özeti doğrulandı. Tek süreç çalışıyor. Bölge kaydı dahil 15
  tercih anahtarı değişmedi. `sign.log`, `install.log`. Çalıştırılabilir dosya
  SHA-256 özeti `5b40adc4e90a14a97a83a8567f22d512868c6f31c3d56ec497098bc7757358d9`.
- Geri dönüş için uygulamayı kapatıp
  `~/Library/Application Support/BLEUnlock/Backups/zone-display-20261213-150112/BLEUnlock-before.zip`
  içindeki paketi yerine koy. Yedekteki `preferences.plist` özel veri içerir.
  Önceki sürüm konumla açma etkinken ekranı da açık tutar.
- Kurulu uygulamada **Inside** görüldü. **Auto-lock inside this zone** kapalı,
  **Unlock by location** açık, **Keep display awake** kapalı. Görüntü
  `installed-after.png` ve `installed-ax.log` koordinat içermiyor. Ekran uykusunu
  engelleyen `BLEUnlock Safe Zone` isteği güncelleme öncesinde bir taneydi.
  Sonrasında ilk ölçümde ve bir dakika boyunca 10 saniye arayla yapılan altı
  ölçümde sıfırdı. `assertions.before`, `assertions.after`, `assertions-later.log`.
  İki dakikadan sonra yeniden **Inside** görüldü ve istek sayısı sıfır kaldı
  (`installed-final-ax.log`).
  `pmset -g custom` ile pilde 60, adaptörde 90 dakikalık ekran kapanma süreleri
  aynı kaldı. `displaysleep.before`, `displaysleep.after`.

## 13 Aralık 2026 — Güvenli bölgede iki dakika sonra ekran uykusu

Yerel uygulama `4c4f855`, üst proje katkısı `f98d85a`. Kanıt dizini
`build/evidence/zone-idle-20261213/`.

### Teşhis ve düzeltme

- Önceki sürümde ekranı açık tutma isteği yoktu. 15.44.00’da ekran koruyucu
  başladı ve kilit bildirimi geldi. 15.44.01’de BLEUnlock kilidi açmayı denedi,
  ekran koruyucu kapandı ve oturum açıldı (`before-events.log`). Bu sıra,
  ekran kapanmadan önce sentetik girdilerin boşta kalma süresini yeniden
  başlatabildiğini gösterdi. Günlükte bu aralıkta bir örnek var.
- Bölge doğrulandığında ve bölge içi otomatik kilitleme ile ekranı açık
  tutma kapalı olduğunda ilk kontrol 120 saniye sonra yapılır. Son girdi
  daha yeniyse kalan süre beklenir. Konum yenilenmesi sayacı başa almaz.
  Ekran uykusu engelleniyorsa veya süre okunamıyorsa 15 saniye sonra
  yeniden bakılır. Yalnızca son girdiden bu yana geçen süre okunur.
- Kapanma isteğiyle macOS’un uyku bildirimi arasında ve ekran koruyucu
  etkin olduğu sürece bekleyen kilit açma iptal edilir. Bluetooth ve konum
  bu sırada tuş olayı üretmez. macOS uyku bildirmezse geçiş için konan
  bekleme beş saniyede biter. Dönüşte oturum ve yetki yeniden değerlendirilir.

### Doğrulama

- `./scripts/check.sh` çıkış kodu 0. On grupta 2.363 kontrol, 8 dilde 119
  anahtar ve kaynak denetimleri geçti. Xcode ilk koşuda
  `error: the following command failed with exit code 0 but produced no further output`
  yazdı. Son koşuda hata satırı yok. `gate-first.log`, `gate-final.log`, `release.log`.
- Üst proje dalı macOS 12 hedefli x86_64 ve arm64 Debug derlemesini geçti.
  Yedi grupta 1.097 kontrol, 31 üretim metodunda 396 ek kontrol ve 8 dilde
  111 anahtar doğrulandı. `pr-check.log`, `pr-build.log`, `pr-runtime.log`.
  Zamanlayıcıların iptalini, izin kaybını, farklı bildirim sıralarını ve
  bekleyen kilit açmayı simüle ettik. İki ağacın güç denetiminde ayrı ayrı
  yedi kontrol geçti. Gerçek ekran uykusu engeli konduğunda kod bekledi,
  engel kalktığında uykuya izin verdi (`idle-probe.log`).
- Aynı Developer ID imzası, uygulama kimliği ve yetkiler kullanıldı.
  `/Applications/BLEUnlock.app` 1.12.2 (796) tek süreçle çalıştı. Eski ve yeni
  pakette 36’şar dosya, 15 tercih ve `codesign --verify --deep --strict`
  doğrulandı. SHA-256 özeti
  `be77a46fe67db1c47631602cbb62a33c311fea684946f516b7276536a13bb3de`.
  `sign.log`, `install.log`. İlk denemeden önceki çalışan sürüme dönmek için uygulamayı kapatıp
  `~/Library/Application Support/BLEUnlock/Backups/zone-idle-20261213-160417/BLEUnlock-before.zip`
  içindeki paketi yerine koy. Yedekteki tercihler özel veri içerir.
- Aynı bölgenin önceki ayarları `../zone-display-20261213/installed-after.png`,
  yeni açıklama `installed-after.png`, doğrulanmış içeride durumu `installed-ax.log`.
  Genel ekran süreleri pilde 60, adaptörde 90 dakika olarak kaldı.
  `power-before.txt` ve `power-after.txt` eşleşiyor.

### Ekran uykusu ölçümü

- İlk sürümde (`066c1b0`, katkı `7e9956f`) mevcut `IORequestIdle` yolu
  16.06.52,956’da çağrıldı. Boşta kalma süresi 183,86 saniyeye ulaşana dek
  `CGDisplayIsAsleep` sıfır kaldı. Gözlem çıkış kodu 2. Ekran uykusu bildirimi
  gelmedi. Bu sırada powerd geçici bir `delayDisplayOff` isteği taşıyordu.
  `ioreg-after-events.log`, `ioreg-observe.log`. Bu sürümün yedeği
  `~/Library/Application Support/BLEUnlock/Backups/zone-idle-20261213-160815/`
  altında.
- İkinci sürüm yalnız güvenli bölgedeki zamanlayıcı için
  `/usr/bin/pmset displaysleepnow` kullanıyor. Sürekli bir sistem tercihi
  yazılmıyor. Elle kilitleme ve bölge dışı zamanlamalar değişmedi.
- Son girdi üzerinden 119,53 saniye geçtiğinde `CGDisplayIsAsleep` sıfır,
  120,53 saniye geçtiğinde bir döndürdü. Art arda on ölçümde ekran uykudaydı.
  16.10.35,460’ta istek gönderildi. 61 ms sonra ekran uykusu bildirimi geldi.
  macOS güç günlüğünde aynı saniyede `Display is turned off` yazdı. Oturum
  16.10.35,637’de kilitlendi. 16.11.13’e kadar ekran uyanışı veya otomatik
  açma girişimi kaydedilmedi. Gerçek kullanıcı dönüşü için ekran uyandırılmadı.
  `observe.log`, `pmset-after.log`, `after-events.log`, `verify-installed.log`.

<a id="konumla-acma-denemesi"></a>
### Gerçek kilit denemesi

Oturum elle kilitlenmedi. Gerçek parola ile açma ve fiziksel sınır geçişi
için test adımları aşağıdadır.

1. **Hazırlık · 30 sn.** Özel bir ortamda, parolanla giriş yapabileceğinden emin ol.
   Açık belgeleri kaydet. **Durum → Güvenli bölge** altında **Bölge içinde** ve
   **Konumla kilidi aç** etkin, **Ekranı açık tut** kapalı olmalı. Genel otomatik açma etkin ve
   **Kilidi açmadan uyandır** kapalı olmalı.
2. **Bölge içinde · 1–2 dk.** Kuraldaki tüm cihazları uzaklaştır. Durum panelinde
   cihaz kuralının sağlanmadığını gör. Mac kendiliğinden kilitlenmemeli. Mac’in
   başındayken Control + Command + Q ile kilitle. Ekranda yazı yazmadan bekle.
   Konuma dayalı tek açma denemesi beklenir. Konum yenileniyorsa 30 saniyeye kadar
   bekle. Açılmazsa parolanla gir. Sonucu aktarırken saati ve gözlemini belirt.
   Parola, cihaz kimliği veya konum paylaşma.
3. **Ekran uykusu · 2–3 dk.** Ekranı açık tutan videoyu veya sunumu durdur.
   **Bölge içinde** durumunda klavyeye, fareye ve izleme dörtgenine iki dakika
   dokunma. Ekran kapandıktan sonra en az 10 saniye bekle. İzleme dörtgenine
   bir kez dokun. macOS oturumu kilitlediyse ve konum hâlâ doğrulanabiliyorsa
   BLEUnlock tek açma denemesi yapmalı. Parola kutusuna yazmadan önce 30 saniye
   bekle. Oturum kilitlenmemişse açma yolu sınanmış olmaz.
4. **Bölge dışında · ilk uygun çıkışta 1–2 dk.** Cihazları önce yanına al.
   Panelde konumun dışarıda olduğunu gör. Cihazları uzaklaştırıp normal gecikmeyi
   bekle. Mac kilitlenmeli ve cihaz kuralı sağlanana kadar konumla açılmamalı.
   Denemeyi güvenli bir yerde yap. Bölgeden çıkışın algılanması anlık değildir.

<a id="inceleme-20261213"></a>
## 13 Aralık 2026 — Proje incelemesi

İncelenen yerel HEAD `5bb71dd`, uygulama kodu `4c4f855`. Bu iki commit
arasında yalnız belgeler değişmiş. macOS 27.2, Xcode 27.2. [Düzeltme planı](PLAN.md#inceleme-20261213)
kabul senaryolarını içerir. Ham kontrol çıktıları bu makinede
`build/evidence/review-20261213/` altındadır. Geçici deneyler uygulama
koduna eklenmedi. Çıkış kodu 0 olan bir gözlem deneyi de hatalı davranış
gösterebilir. Bu deneyler normal test sayısına eklenmedi.

### Mevcut sürüm

- `./scripts/check.sh` iki kez 0 döndürdü. Her koşuda 10 grup ve 2.363 kontrol,
  sekiz dilde 119 anahtar, dört AboutBox ve iki konum izni metni doğrulandı.
  İlk geçişte Xcode iki kez `error: the following command failed with exit code 0 but produced no further output`
  yazdı. İkinci geçişte hata satırı yok. `check.log`, `check-repeated.log`.
- `/Applications/BLEUnlock.app` için `codesign --verify --deep --strict`
  çıkış kodu 0. Çalıştırılabilir dosya SHA-256 özeti
  `be77a46fe67db1c47631602cbb62a33c311fea684946f516b7276536a13bb3de`
  kurulum kaydıyla eşleşti. Uygulama yeniden başlatılmadı.
- Önceden oluşmuş günlükte 16.32.24 ve 16.38.58 uyanışlarından sonra birer
  parola gönderim kaydı ve birer açılma bildirimi var. İkinci uyanışta iki
  `unlock_attempt` satırı var, tek gönderim kaydı var. Kaynak BLE veya konum
  olarak ayırt edilemiyor. Bu kayıt cihazların uzakta olduğunu veya açılışı
  hangi yöntemin tamamladığını kanıtlamaz. 16.34.26’da ekran uykusu ve kilit
  bildirimi art arda gelmiş. `session-events.log` yalnız olay adlarını ve
  zamanlarını içerir.
- İki açılmadan sonra güncelleme isteği 404 döndürmüş. Fork üzerinde
  `releases/latest` isteği ayrıca HTTP 404 döndürdü. Yayın listesi boştu.
  `checkUpdate.swift:31–34` son deneme zamanını yalnız sürüm etiketi okunursa
  kaydediyor. Bu nedenle tekrarlanan istekler 24 saatlik aralıkla sınırlanmıyor.

### Üretim yöntemleriyle yalıtılmış deneyler

Aşağıdaki deneylerde gerçek parola, tuş gönderimi, fiziksel radyo veya
gerçek konum kullanılmadı. Üretim karar kodu, sahte platform yanıtları ve
denetlenebilir saatle çalıştırıldı.

| Kanıt | Deney | Gözlem |
|---|---|---|
| `radio.log` | VE kuralında A yakındı, bağlantısı koptu. 55 saniye sonra B yakına geldi. | 55,5 saniyede A hâlâ yakın sayıldı, toplu `close` oluştu. 60. saniyede `lost` geldi. Bu ölçüm BLE kararını gösterir. |
| `radio.log` | Kilit gecikmesi 300 saniye, A’nın sinyali −95 dBm, B yeni yaklaştı. | A 240,5 saniyede hâlâ yakın sayıldı, `close` oluştu. |
| `radio.log` | VEYA kuralında A kayboldu. B sürekli iki eşik arasındaydı. | 3.600 sanal saniye sonunda durum belirsiz, yeni kilit olayı yok. Mevcut üç durumlu kuralla uyumlu. Üst süre sınırı ürün kararıdır. |
| `location.log` | Başarılı ölçüm, konum hatası, aynı eski ölçüm. Ayrı denemede aynı zaman damgasıyla dışarı ve içeri ölçümleri. | Her iki durumda içeride kararı ve birer sahte parola okuma oluştu. Yeni merkez için 119,9 saniyelik örnek de kabul edildi. |
| `location.log` | Kilit anında 9,8 saniyelik örnek, arada BLE gelişi, ardından 0,5 saniyelik beklemenin bitmesi. | Parola okunmadı. Yeni ölçüm talebi ve bekleyen açma kalmadı. İlk anda eski veriyle giriş engelleniyor, geçerli gelişin yeniden değerlendirilmesi eksik. |
| `runtime-probe.log` | Kilit çağrısına rağmen oturum açık kaldı. Ters yönde de giriş sonrasında oturum kilitli kaldı. | İlk durumda bir bildirim ve bir betik, ikinci durumda `unlocked` betiği ve bir medya devam çağrısı oluştu. |
| `runtime-probe.log` | Aynı kilit ve kesintisiz BLE yakınlığında ikinci ekran uyanışı. Yeni konumun BLE denemesinin yerini aldığı ayrı kontrol. | İlkinde iki sahte parola okuma ve iki başarı betiği oluştu. Konum tek başına aynı kilitte bir kez okudu. BLE’den taze konuma geçişte ilk zamanlayıcı iptal oldu ve tek okuma gerçekleşti. |
| `runtime-probe.log`, `location.log` | Konsol değişti ama oturum bildirimi henüz gelmedi. Ayrı deneyde boş parola verildi. | Konsol değişiminde parola okunmadı. Ayrı yollarda Esc, ekran uyandırma ve kilitleme isteği oluştu. Boş veride metin yokken Return çifti ve başarı betiği oluştu. |
| `menu.log`, `radio.log` | Pasife geçiş, liste eşiği ve takip süresi değişimi, bozuk genel eşik. | Seçici bağlantısı açık kaldı. −40 filtresinde −91 satırı kaldı. Takip örneği yokken editör ifadesi eski −55 değerini döndürdü. Geçersiz −101 açma eşiğinde kayıp sonrası kilit olayı oluşmadı. Arayüz ifadesi sahte veriyle değerlendirildi. |
| `sqlite-probe.log` | İki veritabanı yolu `:memory:` ile değiştirilmiş `LEDeviceInfo.swift`. Boş tablolarda 100 sentetik arama. | `sqlite3_next_stmt` ile sayılan kapanmamış sorgu sayısı 0’dan 200’e çıktı. Sistem Bluetooth veritabanlarına erişilmedi. |

**Kod incelemesiyle sınırlı bulgular** — Anahtar Zinciri öğesinin silinip
eklenmesi, geçersiz UTF-8 için zorunlu açma, giriş öğesi dönüş değerinin göz
ardı edilmesi ve dağıtım betiğindeki ekip kimliği kaynakta görüldü. Gerçek
Anahtar Zinciri hatası, oturum değiştirme, imzalı yayın veya fiziksel sınır
geçişi bu incelemede tetiklenmedi.

### Katkı dallarının birlikte çalışması

- `ts1/BLEUnlock` ana dalı `2eeb35d`, fork ana dalı `ba0cabb`.
  #199, #200 ve #201 açık. Fork Actions kapalı. `contrib/safe-zone`
  yerel HEAD `f98d85a`. #201 başı `43cfd1c` ile ortak tabanı `23cb9e2`.
- `git merge-tree --write-tree --name-only contrib/device-thresholds contrib/safe-zone`
  çıkış kodu 1. AppDelegate, BLE, sekiz dil tablosu ve iki README olmak üzere
  12 dosya çakıştı. Çalışma ağacında birleştirme yapılmadı.
  `merge-simulation.log`.
- #201 depolama koduyla bellek içinde tek özel eşik kaydedildi. Güvenli
  bölge dalında salt okuma sonrasında eşik sayısı 1 kaldı. Aynı dalda cihaz
  kuralı yeniden kaydedilince 0 oldu. Bu, iki ayrı sürüm arasında kayıt
  uyumsuzluğudur. Kurulu birleşik sürümde veri kaybı gözlenmedi.
  `branch-roundtrip.log`.
- `git archive contrib/safe-zone` ile oluşturulmuş geçici kopyada imzasız
  Debug derlemesi varsayılan hedefle 65 döndürdü. Xcode çıktısı
  `The macOS deployment target 'MACOSX_DEPLOYMENT_TARGET' is set to 10.13, but the range of supported deployment target versions is 12.0 to 27.2.x.`
  Başka bir geçici kopyada `MACOSX_DEPLOYMENT_TARGET=12.0` ile x86_64 ve arm64
  derlendi. Sürüm fazı bu dalda geçici Info.plist’i değiştirdi. Yerel projenin
  Info.plist’i değişmedi. `pr-default-target.log`, `pr-target-12.log`.

<a id="hafta-sonu-20261213"></a>
## 13 Aralık 2026 — İmzalı yerel düzeltme ve üst proje hazırlığı

Yerel kod `b26b334`, katkı dalı `contrib/safe-zone-and-lock-safety` üzerinde
`0521959`. Deney kayıtları `build/evidence/final-20261213/` altında. Xcode
27.2 ve macOS 27.2 kullanıldı. Önceki inceleme için
[ilk deneylere](#inceleme-20261213) bakılabilir.

### Otomatik kontroller

- İki ağaçta da `./scripts/check.sh` iki koşuda 0 döndürdü. Her koşuda 13
  grup, 3.046 Swift kontrolü, sekiz dilde 125 anahtar, dört AboutBox ve iki
  izin metni doğrulandı. Ana uygulamanın 826 kontrolü üretim yöntemlerini
  benzetilmiş sistem çağrılarıyla çalıştırdı. 249 radyo ve 44 Anahtar Zinciri
  kontrolü gerçek aygıt veya parola kullanmadı. 317 SQLite kontrolü geçici
  veritabanlarında sorguların kapanmasını da kapsadı.
- İlk geliştirme koşularında `a returning alternative restores the rule`
  ve `An interrupted match cannot be sustained by intermediate samples: weak`
  başarısız oldu. Eski veriden erişim bekleyen senaryo yeni ölçümle ayrıldı.
  Kopuş, zayıflama veya örnek eskimesi ardından arada kalan dalın kilitlemeyi
  engellemesi düzeltildi. Kesintisiz histerezis korunuyor.
- Temiz derlemede Xcode, `-quiet` altında bazı uyarılardan önce
  `error: the following command failed with exit code 0 but produced no further output`
  yazdı. İki tekrarın da çıkış kodu 0, hata satırı yok. Tam Release derlemesi
  `BUILD SUCCEEDED` verdi. Eski bildirim ve giriş öğesi API uyarıları sürüyor.
  Kayıtlar `check-final.log`, `check-repeated.log`, `pr-check.log`,
  `pr-repeated.log` ve `release.log`.
- `2120b6b` ve güncel StatusPanel, sentetik cihazlarla Türkçe ve İngilizce
  AppKit barındırıcıda çizildi. 16 görsel `panel-{before,after}-{tr,en}-{single,multi,disabled,offline}.png`.
  Örnekler `panel-before-tr-multi.png`, `panel-after-tr-multi.png` ve
  `panel-after-en-single.png`. Açma ve kilitleme arasında kalan yeni bir
  ölçüm, ölçüm bekleyen cihazdan ayırt ediliyor. Canlı menüye tıklanmadı.

### Kurulum ve geri dönüş

- Yerel `a0cbc14` ilk kez 17.25.31’de ekran zaten uykudayken açıldı.
  Önceki uyku bildirimi alınmadığı için bir `password_typed` oluştu ve
  iki saniye sonra `unlock_still_locked` kaydedildi. Oturum açılmadı.
  Bu kayıtlar tuşların nereye teslim edildiğini göstermez. `initial-launch.log`.
- Uyku sırasında Core Graphics bir çevrimiçi, sıfır etkin ekran bildirdi.
  `1a22abb` ile izleme öncesi etkin ekran sayısı okunuyor. Teslim sırasında
  da aynı veri denetleniyor. `b26b334` ile kilitli ekrana dönüşte süresi
  dolmuş konum için onaylı kayıtta yeni ölçüm hemen isteniyor. Yeni ölçüm
  gelene kadar konum açma yetkisi vermiyor.
- 17.28.03 ve 17.30.08’deki iki imzalı başlatmada da ekran kapalıyken
  `display_sleep_at_launch` kaydedildi. Son pakette 17.33.24’e kadar açma
  girişimi, tuş gönderimi veya ekran uyandırma görülmedi. Bluetooth açık
  ve 30. saniyede `lost` görüldü. Bu bulgu belirli bir cihazın nerede
  olduğunu veya gerçek coğrafi sınırın geçildiğini kanıtlamaz.
  `sleep-fix-launch.log` ve `launch.log`.
- `build/final-install/Build/Products/Release/BLEUnlock.app` iki mimariyi
  içeriyor. Önce Launcher, ardından ana paket mevcut Kaan ERGUN Developer ID
  ile hardened runtime ve `--timestamp=none` kullanılarak imzalandı.
  Önceki uygulama kimliği, designated requirement, yetkiler ve 1.12.2 (796)
  sürümü korundu. `codesign --verify --deep --strict` çıkış 0.
  Çalıştırılabilir dosya SHA-256
  `c66fc0e8e24b1a258ad0d54b2e484f540edd95616debe5970728045c49e8e1f4`.
- Geri açılıp doğrulanmış önceki paket, tercihler ve dosya özetleri
  `~/Library/Application Support/BLEUnlock/Backups/safety-20261213-172530/`
  içinde. Bu klasör çalışmanın başındaki `4c4f855` kurulumuna dönmek içindir.
  `safety-20261213-172802` ve `safety-20261213-173007` ara paketlerdir.
  Her değişimde aynı dizinde hazırlanan imzalı uygulama atomik olarak
  değiştirildi. Son kurulumda 36 dosya derlemeyle eşleşti. Tek süreç
  `/Applications/BLEUnlock.app` üzerinden başladı. PID 83637.
- İlk ve son kayıttaki 15 anahtardan yalnız `lastUpdateCheck` değişti.
  Kural ve bölge kayıtları bayt düzeyinde aynı. Eski bölge kaydında
  `keepDisplayAwake` alanı yok. Üretim kodu bu değeri kapalı olarak çözdü.
  İki cihaz genel eşikleri kullanıyor. `pmset -g custom` öncesi ve sonrası
  aynı. `sign.log`, `install.log`, `installed-signature.log`,
  `verification.log`, `power-before.txt`, `power-after.txt`.

### Üst proje

- #201 (`43cfd1c`) üzerine üç commit hazırlandı. Eski `contrib/safe-zone`
  dalına dokunulmadı. Yeni dal #201 ile aynı DeviceRuleStore kaynağını
  kullanıyor. Geçici tercihlerde özel eşikli iç içe kural ve bölge kaydı art
  arda düzenlenip açıldı. Eşikler ve yetkilendirme korundu.
- `git merge-tree` ile `ts1/master` (`2eeb35d`) birleştirme denemesi 0
  döndürdü. Sonuç ağacı katkı dalıyla aynı. Workflow değişikliği yok.
  Fork Actions kapalı. Metin taslağı `pr.md`.
- Proje tabanında 10.13 korunuyor. macOS 27 SDK’sının koşullu hedefi
  12.0. Komut satırından hedef zorlanmadan x86_64 ve arm64 Debug derlendi.
  Swift kaynaklarının 10.13 Intel hedefli tür denetimi de geçti.
  `pr-build.log`, `pr-typecheck.log`, `pr-standalone.log`, `pr-merge.log`.
  Eski macOS’ta çalıştırma, noter onayı veya yayımlama yapılmadı.

### Saha denemesi

1. Özel bir ortamda iki cihazı da uzaklaştır. Bölge içinde **Konumla kilidi
   aç** açık ve **Ekranı açık tut** kapalı kalsın. İki dakika giriş yapma.
   Ekranın kendiliğinden geri açılmadığını kontrol et. Ardından izleme
   dörtgenine dokun. Güncel konum doğrulanırsa bir açma denemesi beklenir.
2. Cihaz kuralını tek başına sınamak için konumla açmayı geçici olarak kapat.
   Saat VE telefon kuralında saat uzaktayken yalnız telefonla açılmamalı.
   Saati geri getirince iki cihaz da kendi eşiğini sağlıyorsa açılabilmeli.
   Denemeden sonra önceki kuralı ve konum tercihini geri getir.
3. İlk uygun yolculukta bölge dışına çıkıldığında konumun artık izin
   vermediğini ve Bluetooth kuralının tek başına uygulandığını kontrol et.
   Konum yenilemesi anlık değildir. Hızlı kullanıcı değişimi de fiziksel
   olarak sınanmadı. Aynı anda Touch ID veya Watch ile açma olursa sistem
   açılışın kaynağını kesin olarak ayırt etmiyor.
