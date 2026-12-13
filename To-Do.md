# BLEUnlock — Yapılanlar ve yapılacaklar

13 Aralık 2026 günü `32a4c0f` üzerinde doğrulandı. Tek güncel iş listesi bu dosyadır.
[Keşif planı](docs/PLAN.md) önerileri ve varsayımları içerir; kutucukları güncel durum
göstergesi değildir. Tarihli test ve cihaz kanıtları [dev-log](docs/dev-log.md) içindedir.

Durumlar: **Tamamlandı**, **Kısmen**, **Bekliyor** ve **Karar gerekli**. Sonraki
fazların ayrıntıları keşif önerileridir; uygulanmaları ve platform varsayımları ayrıca
değerlendirilecektir.

## Bu Mac'te kullanılan sürüm

13 Aralık 2026 günü `/Applications/BLEUnlock.app` yerinde güncellendi. Çalışan
**1.12.2 (796)** paketinin kodu `32a4c0f`, imzası Kaan ERGUN Developer ID
(`NG4TFJYB52`). Menü çubuğunda sol tık paneli, sağ tık klasik menüyü açar.
Sürüm numarası değişmedi. İmza, paket özeti ve geri dönüş bilgileri [dev-log](docs/dev-log.md)
içinde. Yerel `master` gönderilmedi.

## Tamamlanan ve kısmen tamamlanan işler

| Alan | Durum | Yapılan iş ve kanıt | Kalan |
|---|---|---|---|
| Proje zemini | Tamamlandı | Xcode uyumlu yerel derleme, fork bağlantıları ve yerel doğrulama komutu hazır. | Dağıtım kimliği ve sürüm süreci ayrı işlerdir. |
| Faz 1: test ve tanılama | Tamamlandı | Saf karar mantığı, yerel Swift testleri, yerelleştirme kontrolü ve gizli verileri dışlayan yapılandırılmış loglar eklendi. | Donanım ve GUI senaryoları headless gate kapsamında değil. |
| Faz 1: BLE ve uyandırma | Tamamlandı | Geçersiz RSSI reddi, okuma hatası sonrası polling, sınırlı uyandırma denemeleri ve iptal yolları düzeltildi. | Çok örnekli yakınlık onayı ve Bluetooth kurtarma Faz 4'te. |
| Faz 1: ayarlar ve güvenlik | Tamamlandı | RSSI girişi doğrulanıyor; parola blokları ve Return öncesi kilit yeniden kontrol ediliyor; gereksiz Fn olayı kaldırıldı. | Kilit kontrolü ile tuş teslimi arasındaki yarış hâlâ açık; Faz 2 gerekli. |
| Yerel kurulum ve geri dönüş | Tamamlandı | İmzalı evrensel uygulama kuruldu; önceki paket ve ayarlar yedeklendi, geçici geri yükleme ve imza doğrulandı. | Paket yerel; notarization veya yayımlanmış sürüm değil. |
| Son otomatik açma düzeltmesi | Tamamlandı | Eski imzaya bağlı macOS izin kaydı yenilendi. 19 Ekim'de üç otomatik açma ve iki tam kilitleme/uyandırma/açma çevrimi kaydedildi; kullanıcı çalıştığını doğruladı. | Farklı cihaz ve kilit ekranı durumları henüz kapsamlı test edilmedi. |
| Menü paneli | Tamamlandı | Cihaz ve sinyal durumu, kilit eşikleri, davranış ve ayarlar ayrıldı. Kayıtlı tercihler korundu. | Otomatik kilit ve açma çevrimi bu arayüz turunda denenmedi. |
| Menü için üst projeye katkı | Kısmen | [PR #199](https://github.com/ts1/BLEUnlock/pull/199) özgün `2eeb35d` tabanında yalnızca `8d551bf` değişikliğini içeriyor. | Birleştirme üst proje sahibinin kararını bekliyor. |
| RSSI ve izin düzeltmeleri | Kısmen | RSSI/polling ve izin istemi için yerel `contrib/rssi-wake-safety` dalı mevcut. | Eski `/private/tmp/BLEUnlock-upstream-pr` klasörü artık yok; worktree kaydı prunable. Dal korunuyor; çalışma kopyası yeniden oluşturulmalı, kapsam farkı ve test/review tamamlanmalı. Push ve PR henüz yapılmadı. |

## Kalan işler

| Öncelik | Alan | Durum | Yapılacak iş | Tamamlanma ölçütü / bağımlılık |
|---|---|---|---|---|
| Acil | Yaklaşınca uyanma / sistem uykusu | Karar gerekli | 29 Ekim olayında pilde otomatik sistem uykusu ve güç düğmesiyle uyanma ölçüldü; yakınlık ancak uyanış sonrası algılandı. Yakınlık beklerken otomatik sistem uykusunu önleme seçeneğinin pil davranışını kararlaştır. | Kullanıcının güç tüketimi tercihi; kontrollü kilit/ekran uykusu çevrimi. Uyku öncesi bağlantı kopmaları ayrı açık incelemedir; kalıcı düzeltme henüz uygulanmadı. |
| 1 | Faz 2: güvenli parola girişi | Karar gerekli | Tek aktif açma denemesi ve iptal; kilit/oturum/izin kapıları; Keychain ve modal davranışı; doğrulanmış açılış sonrası yan etkiler. | Kapsam ve parola belleği kararı onaylanır; gerçek kilit ekranında yarış, iptal ve başarısızlık senaryoları test edilir. Mevcut blok kontrolü yarışı tamamen kapatmaz. |
| 2 | Cihaz ve oturum doğrulaması | Bekliyor | Farklı mesafe, uyku/uyanma, ekran koruyucu, yeniden oturum açma ve login item senaryolarını doğrula. | Sonuçlar cihaz/sürüm ve geçme-kalma kanıtıyla kaydedilir. Mevcut üç açma tam test matrisi değildir. |
| 3 | Faz 3: kilit ve uyku | Bekliyor | Elle/haricen kilitleme davranışı, kilit doğrulama ve hata yolu, ekran kapatma ve kullanıcı oturumu geçişlerini değerlendir. | Faz onayı ve gerçek cihaz senaryoları; harici ekran varsa ayrıca test. |
| 4 | Faz 4: BLE güvenilirliği | Karar gerekli | Çok örnekli yakınlık onayı, sinyal kaybı ile uzaklaşmayı ayırma, Bluetooth durumları ve kopma sonrası kurtarmayı değerlendir. | Örnek eşiği ve pasif mod kararı; Bluetooth kapatma/açma ve uyku sonrası kontrollü cihaz testleri. |
| 5 | RSSI ve izin düzeltmeleri için PR | Bekliyor | Yerel katkı dalındaki iki düzeltmeyi güncel upstream'e karşı gözden geçir, uygun test ve PR açıklaması hazırla. | Fork Actions kapalı durumu ve hedef doğrulanır; kullanıcıdan işlem öncesi push onayı alınır, ardından PR açılır. PR henüz mevcut değil. |
| 6 | Faz 5: kullanılabilirlik | Bekliyor | Keşifte önerilen çeviri, cihaz listesi/isimleri ve duraklatma işlerini ihtiyaca göre seç. | Ayrı faz kapsamı onaylanır; üretici kaynakları ve görsel/yerelleştirme kontrolleri doğrulanır. |
| 7 | Faz 6: kimlik ve modernizasyon | Karar gerekli | Bundle kimliği ve desteklenen macOS sürümleri; login item, bildirim ve medya API'leri; güncelleme kontrolü. | Kimlik ve sürüm kararları; özellikle ilk `vX.Y.Z` etiketinden önce güncelleme kontrolünün `v` önekini desteklemesi. |
| 8 | Faz 7: dağıtım ve RC | Karar gerekli | Sürüm numarası, imzalama/notarization, paket, göç yönergeleri ve gerekirse Homebrew dağıtımını hazırla. | Dağıtım kararları ve imzalı/notarize paketin gerçek kurulum doğrulaması; yayınlama ve ilgili dış işlemler için açık onay. Yerel 1.12.2 (796) bir RC yayını değildir. |

## Menüden sonra önerilen işler

13 Aralık kararı yalnızca menü uygulamasını kapsıyor. [İki ayrı PR önerisi ve kabul senaryoları](docs/PLAN.md#menuden-sonra)
çalışma sırasını açıklar. Cihaz ve konum izlemesi için yeni bir davranış etkinleştirilmedi.

| İş | Durum | Gereken karar |
|---|---|---|
| Çoklu BLE cihazı ve iç içe VE/VEYA grupları | Karar gerekli | Eski tek cihaz tercihinin korunması ve birleşik yakınlık kuralı için sonraki aşama onayı. |
| Güvenli bölge | Bekliyor | Çoklu cihazdan sonra konum izni, yarıçap ve doğrulama koşullarıyla ayrı aşama onayı. |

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
| Android companion, Watch bilekte/açık algısı | Mevcut kapsamda desteklenmiyor; yeniden açılması ayrı karar ve doğrulama gerektirir. |

## Sonraki net adımlar

| Sıra | İş | Tahmini süre / yer | Gereken karar |
|---|---|---|---|
| 1 | Menü kurulumunda isteğe bağlı gerçek kilit ve dönüş çevrimi yap. | 3–5 dk / bu Mac ve kayıtlı cihaz | Çalışmanın kesilebileceği bir zaman seçilmesi gerekir. |
| 2 | Çoklu cihaz kurallarının kapsamını değerlendir. | 5–10 dk / sohbet ve yerel proje | Sonraki aşamayı başlatma kararı gerekir. |
| 3 | Güvenli bölge ve konum doğruluğu seçeneklerini değerlendir. | 5–10 dk / sohbet ve yerel proje | Bölge aşamasının onayı gerekir. |
