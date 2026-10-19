# Durum

Ölçüm: 2026-10-19, kod commit'i `24ca799` (master), Xcode 27.1 / macOS 27.2.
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

## Açık doğrulama ve kararlar

- Faz 1'in gerçek cihaz kabul adımları çalıştırılmadı: BLE radyo/telefon yakınlaşması,
  ekran kapatma/uyandırma, loginwindow, TCC ve Keychain izinleri. Tam uygulama başlatılmadı,
  mevcut kurulumun ayarlarına/parolasına dokunulmadı. İmzalı test kurulumu kimliği
  belirlenip Faz 2 parola yolu düzeltildikten sonra canlı senaryolar birlikte doğrulanacak.
- Blok/Return öncesi kontrol, kontrol ile sistem geneli CGEvent teslimi arasındaki yarışı
  ortadan kaldırmaz. Tek uçuşta açma, Keychain/modal yolunun ayrılması, konsol/SecureInput
  kapıları ve macOS kilit ekranı davranışı Faz 2'de açık kalır.
- Faz 2 cihaz testleri öncesi bundle id (D1), minimum macOS (D2) ve Debug imza kimliği
  (D14) kararı gerekli. Parolanın bellekte tutulma yaklaşımı (D5) Faz 2 kapsam kararıdır.
  Kimlik/sertifika hakkında keşifteki iddialar karar sırasında yeniden doğrulanmalıdır.
- D13 çözüldü: global kural gereği annotated `vX.Y.Z`; güncelleme kontrolü sürüm
  yayımlanmadan önce bu prefiksi desteklemelidir.
- Faz 2–7 uygulanmadı. Commit'ler yereldir; push, kurulum, release, notarization ve
  remote değişikliği yapılmadı. İmza, bundle id ve deployment target değiştirilmedi.

## Sonraki net adım

1. Faz 2 kapsamı ve ilk olarak D1 bundle id kararını netleştir — yaklaşık 5–10 dakika,
   bu sohbet ve yerel repo. Öneri `com.kaanergun.BLEUnlock`; mevcut izin/ayar göçüyle
   birlikte değerlendirilir. Bu yeni faz, global kurala göre ayrıca onaylanır.
