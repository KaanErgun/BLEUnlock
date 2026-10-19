# Durum

Ölçüm: 2026-10-19, kod commit'i `3b274a4` (master), Xcode 27.1 / macOS 27.2.
Bu dosya tek yaşayan durum belgesidir. Ayrıntılı ölçüm kanıtları: [dev-log](dev-log.md).
Keşif ve sonraki fazların önerileri: [PLAN](PLAN.md).

## Faz 1 — uygulama ve yerel doğrulama tamamlandı

- Davranışı koruyan saf mantık çıkarımı ve test altyapısı: `1159fe2`.
- Geçersiz/hatalı RSSI reddi, ilk okuma hatasında polling'in sürmesi ve model/üretici
  koşulu düzeltmesi: `cd1c871`.
- Sınırlı uyandırma tekrarları ve iptal yolları, RSSI diyalog doğrulaması, ayarlardan
  sonra cihaz izleme, yapılandırılmış tanılama ve parola blokları/Return öncesi kilit
  yeniden kontrolü: `24ca799`.
- Yerel gate ve önbellekten bağımsız unsigned derleme geçti. Gerçek yöntemleri kullanan
  headless testlerde platform yan etkileri taklit edilir; donanım başarısı iddia edilmez.
- Türkçe RSSI diyalogu sentetik ayarlarla önce/sonra çalıştırıldı; boş giriş artık mevcut
  ayarı korur. Görsel ve çıktı dosyaları dev-log'da kayıtlıdır.
- README güvenlik modeli ve tanılama bilgileri, proje kuralları ve keşif belgesindeki
  durum/tag/assertion çelişkileri düzeltildi.
- Kilit açma kapalıyken Erişilebilirlik istemi ve sentetik Fn olayları kaldırıldı;
  açıkken resmi event-post izin API'leri kullanılır (`3b274a4`).

## Yerel kurulum — otomatik kilitleme ve açma ayarları etkin

- Kullanıcı onayıyla Release uygulaması `/Applications/BLEUnlock.app` konumuna kuruldu.
  Intel ve Apple Silicon ikili dosyası, Kaan ERGUN Developer ID imzası ve hardened
  runtime doğrulandı. Bundle id `jp.sone.BLEUnlock` korundu; Team ID `NG4TFJYB52`.
- Bu bir yerel Faz 1 derlemesidir; pazarlama sürümü/build numarası hâlâ `1.12.2 (796)`.
  Kurulu kodu yukarıdaki commit ve dev-log'daki SHA-256 tanımlar. Release yayımlanmadı.
- İlk kurulumda `unlockRSSI=1`, `wakeWithoutUnlocking=true` seçildi; bu hem parola
  yazmayı hem yakınlıkla uyandırmayı kapattı. Kullanıcı yaklaşınca ekranın açılmadığını
  bildirdi ve eşiği menüden değiştirdiğini doğruladı. Ardından asıl otomatik açma
  işlevinin geri gelmesini istedi; `wakeWithoutUnlocking=false` yapılıp uygulama
  yeniden başlatıldı. 23:33:09 ölçümünde `unlockRSSI=-55`, `lockRSSI=-75`,
  `wakeOnProximity=true`: otomatik açma ayarlardan etkin. Cihaz seçimi ve açılış
  tercihi korundu. Parola araçlarla okunmadı, değiştirilmedi veya yedeğe alınmadı.
  Uygulamanın normal başlangıç Keychain akışı modal bekleme olmadan tamamlandı.
- Uygulama çalıştırıldı; Bluetooth açık durumu, kayıtlı cihazla bağlantı ve sinyal
  alınamadığında gerçek ekran kilitleme bildirimi gözlendi. Bu, tüm telefon mesafe
  senaryolarının kabul testi değildir.
- Önceki uygulama ve ayarlar özel kullanıcı dizininde yedeklendi. Hash doğrulaması
  ve geçici dizine uygulama geri yükleme kontrolü geçti; yollar/komutlar dev-log'da.
- Yaklaşma sorunu incelemesinde Bluetooth servisi yeniden başlamamıştı; canlı RSSI
  okumaları sürüyordu. Mevcut sinyal yeni eşiği karşılıyor; yeni ayarla tam
  uzaklaşma/yaklaşma çevrimi henüz gözlenmedi.
- Sistem Ayarları'nda BLEUnlock için kontrol izni açık görüldü. Yeniden başlatılan
  uygulama Bluetooth bağlantısını kurdu; başarılı parola gönderimi/kilit açma
  çevrimi henüz canlı kanıtla doğrulanmadı.

## Açık doğrulama ve kararlar

- Menü görsel doğrulaması bilgisayar aracı `timeoutReached` / `cgWindowNotFound`
  hataları nedeniyle tamamlanamadı. Tam uzaklaşma/yaklaşma matrisi, yeniden oturum
  açıldığında login item çalışması ve yeniden etkinleştirilmiş otomatik açmanın tam
  uzaklaşma/yaklaşma çevrimi doğrulanmadı. Sistem Ayarları izin satırı ayrıca görüldü.
- Blok/Return öncesi kontrol, kontrol ile sistem geneli CGEvent teslimi arasındaki yarışı
  ortadan kaldırmaz. Tek uçuşta açma, Keychain/modal yolunun ayrılması, konsol/SecureInput
  kapıları ve macOS kilit ekranı davranışı Faz 2'de açık kalır.
- Yerel kurulum için mevcut bundle id, minimum macOS 12.0 ve mevcut Developer ID
  kullanıldı. Gelecek dağıtımın kalıcı bundle id kararı (D1), destek matrisi (D2),
  Debug imzası (D14) ve parolanın bellekte tutulması (D5) Faz 2 kapsam kararlarıdır.
- D13 çözüldü: global kural gereği annotated `vX.Y.Z`; güncelleme kontrolü sürüm
  yayımlanmadan önce bu prefiksi desteklemelidir.
- Faz 2–7 uygulanmadı. Commit'ler yereldir; push, release, notarization ve remote
  değişikliği yapılmadı. Yerel paket upstream yerine kullanıcının sertifikasıyla imzalıdır.

## Sonraki net adım

1. Yeniden etkinleştirilen otomatik açmanın fiziksel uzaklaşma/yaklaşma çevrimini
   doğrula — yaklaşık 2–3 dakika, bu Mac ve kayıtlı cihaz; fiziksel hareket kullanıcıyı
   gerektirir, ek ayar kararı yoktur.
2. Faz 2 güvenli açma kapsamını kararlaştır — yaklaşık 5–10 dakika, bu sohbet ve
   yerel repo. Mevcut davranış geri getirildi; bu yeni faz ayrıca onaylanır.
