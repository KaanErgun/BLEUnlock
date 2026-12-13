# BLEUnlock — Yapılanlar ve yapılacaklar

Güncelleme: 29 Ekim 2026. Bu tablo tek güncel durum takibidir. Kurulu uygulamanın
ölçülen kodu `3b274a4`; aşağıdaki yerel çalışma ağacı incelemesi `620c419` üzerindedir.
[Keşif planı](docs/PLAN.md) önerileri ve varsayımları içerir; kutucukları güncel durum
göstergesi değildir. Tarihli test ve cihaz kanıtları [dev-log](docs/dev-log.md) içindedir.

Durumlar: **Tamamlandı**, **Kısmen**, **Bekliyor** ve **Karar gerekli**. Sonraki
fazların ayrıntıları keşif önerileridir; uygulanmaları ve platform varsayımları ayrıca
değerlendirilecektir.

## Bu Mac'te kullanılan sürüm

29 Ekim 2026'da çalışan paket `/Applications/BLEUnlock.app` olarak doğrulandı:
**kendi Faz 1 derlememiz, 1.12.2 (796)**, Kaan ERGUN Developer ID imzalı
(`NG4TFJYB52`). Kurulu paketin 28 dosyası yerel Release çıktısıyla SHA-256 düzeyinde
birebir eşleşiyor; imza doğrulaması geçti. `3b274a4` ile mevcut çalışma ağacı arasında
uygulama kaynak farkı yok. Sürüm numarası upstream ile aynı kaldığı için yalnız
numaraya bakarak ayırt edilemiyor; yeniden kurulum gerekmiyor.

Durum belgelerinin tek listeye geçişi 2026-12-13'te commit edildi.

## Tamamlanan ve kısmen tamamlanan işler

| Alan | Durum | Yapılan iş ve kanıt | Kalan |
|---|---|---|---|
| Proje zemini | Tamamlandı | Xcode uyumlu yerel derleme, fork bağlantıları ve yerel doğrulama komutu hazır. | Dağıtım kimliği ve sürüm süreci ayrı işlerdir. |
| Faz 1: test ve tanılama | Tamamlandı | Saf karar mantığı, yerel Swift testleri, yerelleştirme kontrolü ve gizli verileri dışlayan yapılandırılmış loglar eklendi. | Donanım ve GUI senaryoları headless gate kapsamında değil. |
| Faz 1: BLE ve uyandırma | Tamamlandı | Geçersiz RSSI reddi, okuma hatası sonrası polling, sınırlı uyandırma denemeleri ve iptal yolları düzeltildi. | Çok örnekli yakınlık onayı ve Bluetooth kurtarma Faz 4'te. |
| Faz 1: ayarlar ve güvenlik | Tamamlandı | RSSI girişi doğrulanıyor; parola blokları ve Return öncesi kilit yeniden kontrol ediliyor; gereksiz Fn olayı kaldırıldı. | Kilit kontrolü ile tuş teslimi arasındaki yarış hâlâ açık; Faz 2 gerekli. |
| Yerel kurulum ve geri dönüş | Tamamlandı | İmzalı evrensel uygulama kuruldu; önceki paket ve ayarlar yedeklendi, geçici geri yükleme ve imza doğrulandı. | Paket yerel; notarization veya yayımlanmış sürüm değil. |
| Son otomatik açma düzeltmesi | Tamamlandı | Eski imzaya bağlı macOS izin kaydı yenilendi. 19 Ekim'de üç otomatik açma ve iki tam kilitleme/uyandırma/açma çevrimi kaydedildi; kullanıcı çalıştığını doğruladı. | Farklı cihaz ve kilit ekranı durumları henüz kapsamlı test edilmedi. |
| Upstream katkısı | Kısmen | RSSI/polling ve izin istemi için yerel `contrib/rssi-wake-safety` dalı mevcut. | Eski `/private/tmp/BLEUnlock-upstream-pr` klasörü artık yok; worktree kaydı prunable. Dal korunuyor; çalışma kopyası yeniden oluşturulmalı, kapsam farkı ve test/review tamamlanmalı. Push ve PR henüz yapılmadı. |

## Kalan işler

| Öncelik | Alan | Durum | Yapılacak iş | Tamamlanma ölçütü / bağımlılık |
|---|---|---|---|---|
| Acil | Yaklaşınca uyanma / sistem uykusu | Karar gerekli | 29 Ekim olayında pilde otomatik sistem uykusu ve güç düğmesiyle uyanma ölçüldü; yakınlık ancak uyanış sonrası algılandı. Yakınlık beklerken otomatik sistem uykusunu önleme seçeneğinin pil davranışını kararlaştır. | Kullanıcının güç tüketimi tercihi; kontrollü kilit/ekran uykusu çevrimi. Uyku öncesi bağlantı kopmaları ayrı açık incelemedir; kalıcı düzeltme henüz uygulanmadı. |
| 1 | Faz 2: güvenli parola girişi | Karar gerekli | Tek aktif açma denemesi ve iptal; kilit/oturum/izin kapıları; Keychain ve modal davranışı; doğrulanmış açılış sonrası yan etkiler. | Kapsam ve parola belleği kararı onaylanır; gerçek kilit ekranında yarış, iptal ve başarısızlık senaryoları test edilir. Mevcut blok kontrolü yarışı tamamen kapatmaz. |
| 2 | Cihaz ve oturum doğrulaması | Bekliyor | Farklı mesafe, uyku/uyanma, ekran koruyucu, yeniden oturum açma ve login item senaryolarını doğrula; menüyü görsel kontrol et. | Sonuçlar cihaz/sürüm ve geçme-kalma kanıtıyla kaydedilir. Mevcut üç açma tam test matrisi değildir. |
| 3 | Faz 3: kilit ve uyku | Bekliyor | Elle/haricen kilitleme davranışı, kilit doğrulama ve hata yolu, ekran kapatma ve kullanıcı oturumu geçişlerini değerlendir. | Faz onayı ve gerçek cihaz senaryoları; harici ekran varsa ayrıca test. |
| 4 | Faz 4: BLE güvenilirliği | Karar gerekli | Çok örnekli yakınlık onayı, sinyal kaybı ile uzaklaşmayı ayırma, Bluetooth durumları ve kopma sonrası kurtarmayı değerlendir. | Örnek eşiği ve pasif mod kararı; Bluetooth kapatma/açma ve uyku sonrası kontrollü cihaz testleri. |
| 5 | Upstream PR | Bekliyor | Yerel katkı dalındaki iki düzeltmeyi güncel upstream'e karşı gözden geçir, uygun test ve PR açıklaması hazırla. | Fork Actions kapalı durumu ve hedef doğrulanır; kullanıcıdan işlem öncesi push onayı alınır, ardından PR açılır. PR henüz mevcut değil. |
| 6 | Faz 5: kullanılabilirlik | Bekliyor | Keşifte önerilen çeviri, cihaz listesi/isimleri ve duraklatma işlerini ihtiyaca göre seç. | Ayrı faz kapsamı onaylanır; üretici kaynakları ve görsel/yerelleştirme kontrolleri doğrulanır. |
| 7 | Faz 6: kimlik ve modernizasyon | Karar gerekli | Bundle kimliği ve desteklenen macOS sürümleri; login item, bildirim ve medya API'leri; güncelleme kontrolü. | Kimlik ve sürüm kararları; özellikle ilk `vX.Y.Z` etiketinden önce güncelleme kontrolünün `v` önekini desteklemesi. |
| 8 | Faz 7: dağıtım ve RC | Karar gerekli | Sürüm numarası, imzalama/notarization, paket, göç yönergeleri ve gerekirse Homebrew dağıtımını hazırla. | Dağıtım kararları ve imzalı/notarize paketin gerçek kurulum doğrulaması; yayınlama ve ilgili dış işlemler için açık onay. Yerel 1.12.2 (796) bir RC yayını değildir. |

## Kararlar

| Konu | Durum | Neye karar verilecek |
|---|---|---|
| Yeni faz kapsamı | Karar gerekli | Faz 2 ve sonraki fazların hangisi, hangi sırada uygulanacak? |
| Bundle kimliği ve imza | Karar gerekli | Gelecek dağıtım mevcut bundle ID ile mi, yeni kimlikle mi yapılacak; Debug imzası ne olacak? Yerel kurulum mevcut ID ve Developer ID ile çalışıyor. |
| macOS destek aralığı | Karar gerekli | Gelecek sürüm 12'de mi kalacak, 13 veya üstünü mü hedefleyecek? |
| Parolanın bellekte tutulması | Karar gerekli | Kilit ekranı sırasında Keychain etkileşimini önlemek için hangi yöntem seçilecek? |
| Yakınlık ve varsayılan mod | Karar gerekli | Çok örnekli açma eşiği, pasif/aktif mod ve yeni kurulumdaki varsayılan kilit açma davranışı. Mevcut kullanıcı tercihi korunur. |
| Dağıtım kanalı | Karar gerekli | Manuel paket, kişisel Homebrew tap veya başka onaylı yol; güncelleme ve medya davranışları. |
| Sürüm etiketi | Tamamlandı | Yerel gönderilecek sürümler için annotated `vX.Y.Z`; öncesinde güncelleme denetçisi uyumlu olmalı. |

## Bilinçli kapsam dışı

| İş | Neden |
|---|---|
| Hosted CI ve forge üzerinde otomasyon | Makinenin global çalışma kuralı yasaklıyor; doğrulama yerel gate ile yapılır. Upstream katkı dalındaki mevcut upstream CI dosyaları fork istisnası kapsamında korunur, fork Actions kapalı tutulur. |
| Ağ üzerinden kilit açma, parola istemlerine otomatik giriş | Parola yazma yüzeyini genişletir; keşifte güvenlik nedeniyle dışlandı. |
| Çoklu cihaz, Android companion, Watch bilekte/açık algısı | Mevcut kapsamda desteklenmiyor; yeniden açılması ayrı karar ve doğrulama gerektirir. |

## Sonraki net adımlar

| Sıra | İş | Tahmini süre / yer | Gereken karar |
|---|---|---|---|
| 1 | Faz 2 kapsamını ve parola belleği yaklaşımını değerlendir. | 10–20 dk / sohbet ve yerel repo | Yeni faz ve uygulanacak yaklaşım için onay. |
| 2 | Upstream katkı dalının çalışma kopyasını yeniden oluştur, PR için somut diff/test kanıtını hazırla. | 30–60 dk / yerel repo ve upstream karşılaştırması | Push öncesinde ayrıca açık onay. |
| 3 | Login item ve ek cihaz senaryolarını uygun zamanda doğrula. | 10–30 dk / bu Mac ve kayıtlı cihaz | Test sırasındaki fiziksel hareket veya oturum açma kullanıcıyı gerektirebilir. |
