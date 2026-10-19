# Geliştirme ölçüm günlüğü

Bu dosya tarihli kanıt arşividir; güncel durum yalnız `STATUS.md` içindedir.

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
