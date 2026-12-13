# BLEUnlock — Yapılanlar ve yapılacaklar

13 Aralık 2026 günü `5bb71dd` üzerinde incelendi. Kurulu kod `4c4f855`.
Tek güncel iş listesi bu dosyadır. [Düzeltme sırası](docs/PLAN.md#inceleme-20261213)
ve [inceleme kanıtları](docs/dev-log.md#inceleme-20261213) hazır. Henüz düzeltme uygulanmadı.
[Keşif planı](docs/PLAN.md) önerileri ve varsayımları içerir; kutucukları güncel durum
göstergesi değildir. Tarihli test ve cihaz kanıtları [dev-log](docs/dev-log.md) içindedir.

Durumlar **Tamamlandı**, **Kısmen**, **Planlandı**, **Bekliyor** ve **Karar gerekli** olarak gösterilir. Sonraki
fazların ayrıntıları keşif önerileridir; uygulanmaları ve platform varsayımları ayrıca
değerlendirilecektir.

## Bu Mac'te kullanılan sürüm

13 Aralık 2026 günü `/Applications/BLEUnlock.app` yerinde güncellendi. Çalışan
**1.12.2 (796)** paketinin kodu `4c4f855`, imzası Kaan ERGUN Developer ID
(`NG4TFJYB52`). Menü çubuğunda sol tık paneli, sağ tık klasik menüyü açar.
Durum sekmesindeki **Kuralı düzenle…** ile her cihazın **Kilitle** ve **Kilidi aç**
eşikleri ayrı ayarlanabilir. İki kayıtlı cihazın da eski ayarları korundu.
**Durum → Güvenli bölge** ekranında izin ve merkez kaydı çalışıyor.
Kayıtlı bölge içindeyken BLEUnlock’un uzaklaşmaya bağlı otomatik kilidi duraklıyor.
Bu Mac’te **Konumla kilidi aç** etkin, **Ekranı açık tut** kapalı.
Doğrulanmış güvenli bölgede BLEUnlock, iki dakika işlem yapılmadığında ekranı
uyutmayı ister. Ekranı açık tutan başka bir uygulama varsa bekler. Bölge
dışında macOS’un süreleri geçerlidir. Ekran koruyucu çalışırken veya ekran
uyurken uygulama kullanıcının geri dönmesini bekler. Ekran açıkken en fazla 10 saniyelik
doğrulanmış konumla, Bluetooth cihazına gerek kalmadan elle kilitlemeden
sonra bile otomatik açma denenir.
Bu sırada Mac’in yanındaki başka biri oturuma erişebilir. Sürüm numarası değişmedi. İmza, paket özeti ve geri dönüş bilgileri [dev-log](docs/dev-log.md)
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
| Çoklu cihaz | Kısmen | VE ve VEYA grupları iç içe kurulabiliyor. Her cihazın ölçümü ve süresi bağımsız. Tek cihaz, bozuk kayıt, iptal, eşik değişimi ve uyku yolları sınandı. | Gecikme sırasında eski sinyalle açma riski PR 1 kapsamında. Fiziksel çevrim bekliyor. |
| Çoklu cihaz için üst projeye katkı | Kısmen | [PR #200](https://github.com/ts1/BLEUnlock/pull/200) menü PR’ı #199 üzerindeki [tek ek değişikliği](https://github.com/KaanErgun/BLEUnlock/commit/23cb9e2df0c8205a03703475395c0cd0750da1a3) içeriyor. | İki PR da üst projenin incelemesini bekliyor. |
| Cihaza özel eşikler | Tamamlandı | Her cihazın iki eşiği 1 dBm adımla değiştirilebilir. Özel değerler kaydedilene kadar genel değerler geçerli. Varsayılana dönüş cihaz bazında çalışıyor. | Fiziksel mesafeye göre ayar ve kilit çevrimi kullanıcıyla yapılacak. |
| Eşikler için üst projeye katkı | Kısmen | [PR #201](https://github.com/ts1/BLEUnlock/pull/201) #200 üzerine [tek ek değişiklik](https://github.com/KaanErgun/BLEUnlock/commit/43cfd1c26f57867e1ca1fa5d62ae3cc4acc85b99) getiriyor. | Üst proje incelemesi bekleniyor. Güvenli bölge ayrı dalda. |
| Güvenli bölge | Kısmen | Eksik konum yetkisi eklendi. Süresiz bekleme giderildi. Yeni bölgede konumla açma seçili gelir ve kayıtta onay ister. Ekranı açık tutma bağımsız ve varsayılan kapalı. Kayıtlı bölgede iki dakika sonra gerçek ekran uykusu doğrulandı. Konum yenilemesi ve Bluetooth ekran koruyucuyu kapatmaz. | Eski ölçümün yeniden kabulü PR 2 kapsamında. Cihazlar uzaktayken açma ve fiziksel sınır geçişi bekliyor. |
| Güvenli bölge için üst projeye katkı | Kısmen | `contrib/safe-zone` dalında #200 üzerine `3d0f458`, `c49870a`, `be750d4`, `14c8537`, `7e9956f` ve `f98d85a` eklendi. | Önce #201 ile kayıt uyumunu ve Xcode hedefini doğrula. Gönderim için ayrıca onay gerekli. |
| RSSI ve izin düzeltmeleri | Kısmen | RSSI/polling ve izin istemi için yerel `contrib/rssi-wake-safety` dalı mevcut. | Eski `/private/tmp/BLEUnlock-upstream-pr` klasörü artık yok; worktree kaydı prunable. Dal korunuyor; çalışma kopyası yeniden oluşturulmalı, kapsam farkı ve test/review tamamlanmalı. Push ve PR henüz yapılmadı. |

## Düzeltme sırası

Aşağıdaki PR numaraları [yerel planın](docs/PLAN.md#inceleme-20261213) sırasıdır.
GitHub’daki mevcut katkılar yukarıda # işaretiyle gösterilir.

| Öncelik | İş | Durum ve karar |
|---|---|---|
| 1 | PR 1 ve 2 · Kopan cihazı veya hata öncesi konumu yeni açma izni sayma. | Planlandı. Belirsiz VEYA dalı için üst süre kararı gerekiyor. |
| 2 | PR 3 ve 4 · Kilit ve açma sonucunu doğrula. Aynı kilitte yinelenen girişleri ve Anahtar Zinciri hatalarını ele al. | Planlandı. Kalıcı parola önbelleği eklemeden ilerlenmesi öneriliyor. |
| Gönderimden önce | PR 5 · Eşikler ve bölgeyi birlikte doğrula. | Bekliyor. Kural yeniden kaydında özel eşik kaybı ve dal çakışmaları giderilmeli. |
| 3 | PR 6–8 · Seçici, kaynak kullanımı, güncelleme ve giriş öğesi. | Planlandı. Düzeltmeler aynı kapsamda ayrı ayrı sınanabilir. |

## Diğer fazlar ve saha işleri

| Öncelik | Alan | Durum | Yapılacak iş | Tamamlanma ölçütü / bağımlılık |
|---|---|---|---|---|
| Acil | Yaklaşınca uyanma / sistem uykusu | Karar gerekli | 29 Ekim olayında pilde otomatik sistem uykusu ve güç düğmesiyle uyanma ölçüldü; yakınlık ancak uyanış sonrası algılandı. Güvenli bölgedeki yeni seçenek dışında, yakınlık beklerken otomatik sistem uykusunu önleme seçeneğinin pil davranışını kararlaştır. | Kullanıcının güç tüketimi tercihi; kontrollü kilit/ekran uykusu çevrimi. Uyku öncesi bağlantı kopmaları ayrı açık incelemedir; kalıcı düzeltme henüz uygulanmadı. |
| 1 | Faz 2: güvenli parola girişi | Karar gerekli | Tek aktif açma denemesi ve iptal; kilit/oturum/izin kapıları; Keychain ve modal davranışı; doğrulanmış açılış sonrası yan etkiler. | Kapsam ve parola belleği kararı onaylanır; gerçek kilit ekranında yarış, iptal ve başarısızlık senaryoları test edilir. Mevcut blok kontrolü yarışı tamamen kapatmaz. |
| 2 | Cihaz ve oturum doğrulaması | Bekliyor | Farklı mesafe, uyku/uyanma, ekran koruyucu, yeniden oturum açma ve login item senaryolarını doğrula. | Sonuçlar cihaz/sürüm ve geçme-kalma kanıtıyla kaydedilir. Mevcut üç açma tam test matrisi değildir. |
| 3 | Faz 3: kilit ve uyku | Bekliyor | Elle/haricen kilitleme davranışı, kilit doğrulama ve hata yolu, ekran kapatma ve kullanıcı oturumu geçişlerini değerlendir. | Faz onayı ve gerçek cihaz senaryoları; harici ekran varsa ayrıca test. |
| 4 | Faz 4: BLE güvenilirliği | Karar gerekli | Çok örnekli yakınlık onayı, sinyal kaybı ile uzaklaşmayı ayırma, Bluetooth durumları ve kopma sonrası kurtarmayı değerlendir. | Örnek eşiği ve pasif mod kararı; Bluetooth kapatma/açma ve uyku sonrası kontrollü cihaz testleri. |
| 5 | RSSI ve izin düzeltmeleri için PR | Bekliyor | Yerel katkı dalındaki iki düzeltmeyi güncel upstream'e karşı gözden geçir, uygun test ve PR açıklaması hazırla. | Fork Actions kapalı durumu ve hedef doğrulanır; kullanıcıdan işlem öncesi push onayı alınır, ardından PR açılır. PR henüz mevcut değil. |
| 6 | Faz 5: kullanılabilirlik | Bekliyor | Keşifte önerilen çeviri, cihaz listesi/isimleri ve duraklatma işlerini ihtiyaca göre seç. | Ayrı faz kapsamı onaylanır; üretici kaynakları ve görsel/yerelleştirme kontrolleri doğrulanır. |
| 7 | Faz 6: kimlik ve modernizasyon | Karar gerekli | Bundle kimliği ve desteklenen macOS sürümleri; login item, bildirim ve medya API'leri; güncelleme kontrolü. | Kimlik ve sürüm kararları; özellikle ilk `vX.Y.Z` etiketinden önce güncelleme kontrolünün `v` önekini desteklemesi. |
| 8 | Faz 7: dağıtım ve RC | Karar gerekli | Sürüm numarası, imzalama/notarization, paket, göç yönergeleri ve gerekirse Homebrew dağıtımını hazırla. | Dağıtım kararları ve imzalı/notarize paketin gerçek kurulum doğrulaması; yayınlama ve ilgili dış işlemler için açık onay. Yerel 1.12.2 (796) bir RC yayını değildir. |

## Menüden sonraki işler

[Uygulama planı ve kabul senaryoları](docs/PLAN.md#menuden-sonra) ilk keşiften sonra
alınan kararları açıklar. 13 Aralık’ta menünün ardından çoklu cihaz, güvenli bölge ve cihaz başına eşikler ele alındı.

| İş | Durum | Gereken karar |
|---|---|---|
| Gerçek cihazlarla yakınlık denemesi | Bekliyor | Kendi cihazlarını seç ve oturumun kilitlenebileceği bir zamanı belirle. [Uygulama adımları](docs/dev-log.md#gercek-cihaz-denemesi) |
| Gerçek konumla deneme | Kısmen | Bölge kaydedildi ve içeride olduğu doğrulandı. Uyanış sonrası açılma bildirimleri görüldü. Konumun tek başına yeterli olduğu senaryo ve sınır geçişi sınanacak. [Gerçek konum testi](docs/dev-log.md#konumla-acma-denemesi) |
| Cihaz başına sinyal ayarı | Bekliyor | Her cihaz için istenen kilitleme ve açma mesafesini belirle. [Ölçüm ve deneme](docs/dev-log.md#esik-denemesi) |

## Kararlar

| Konu | Durum | Neye karar verilecek |
|---|---|---|
| Yeni faz kapsamı | Karar gerekli | Önce güncel Bluetooth ve konum kanıtı, sonra doğrulanmış sonuç akışı için planlanan PR 1–4 kapsamı onaylanacak mı? |
| VEYA kuralında belirsizlik | Karar gerekli | Son geçerli yakınlık kaybolduktan sonra kalan cihaz iki eşik arasında kalıyorsa mevcut sinyal zaman aşımı sonunda kilitlemeyi öneriyorum. İlk kurulum ayrı tutulacak. |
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

| Sıra | İş | Tahmini süre ve yer | Gereken karar |
|---|---|---|---|
| 1 | İlk düzeltme grubunu ve belirsiz VEYA sonucunun süresini kararlaştır. | 5 dk, [plan](docs/PLAN.md#inceleme-20261213) | PR 1–4 kapsamı ve son geçerli yakınlıktan sonra uygulanacak süre. |
| 2 | İnceleme örneklerini kalıcı testlere dönüştür. PR 1 ve 2’yi doğrula. | 1,5–3 gün, yerel çalışma dalları | İlk karar kapsamında ek tercih gerekmiyor. |
| 3 | Doğrulanmış kilit/açma olayları ve Anahtar Zinciri değişikliklerini sına. | 1,5–3 gün, yerel çalışma dalları | Gerçek oturum testleri için uygun zamanı seç. |
| 4 | Eşik ve konum kayıt uyumunu, iki mimariyi ve saha senaryolarını doğrula. | 0,5–1 gün, katkı dalı ve Mac | Hedef sürüm, saha zamanı ve gönderimden önce açık onay. |
