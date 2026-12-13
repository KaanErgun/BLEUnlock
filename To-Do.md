# BLEUnlock — Yapılanlar ve yapılacaklar

13 Aralık 2026 günü yerel `b26b334` kuruldu. Üst proje için `0521959` hazırlandı.
Tek güncel iş listesi bu dosyadır. [İnceleme planı](docs/PLAN.md#inceleme-20261213)
ve [son kurulumun kanıtları](docs/dev-log.md#hafta-sonu-20261213) ayrı tutulur.
[Keşif planı](docs/PLAN.md) önerileri ve varsayımları içerir; kutucukları güncel durum
göstergesi değildir. Tarihli test ve cihaz kanıtları [dev-log](docs/dev-log.md) içindedir.

Durumlar **Tamamlandı**, **Kısmen**, **Planlandı**, **Bekliyor** ve **Karar gerekli** olarak gösterilir. Sonraki
fazların ayrıntıları keşif önerileridir; uygulanmaları ve platform varsayımları ayrıca
değerlendirilecektir.

## Bu Mac'te kullanılan sürüm

13 Aralık 2026 günü `/Applications/BLEUnlock.app` yerinde güncellendi. Çalışan
**1.12.2 (796)** paketinin kodu `b26b334`, imzası Kaan ERGUN Developer ID
(`NG4TFJYB52`). Menü çubuğunda sol tık paneli, sağ tık klasik menüyü açar.
Durum sekmesindeki **Kuralı düzenle…** ile her cihazın **Kilitle** ve **Kilidi aç**
eşikleri ayrı ayarlanabilir. İki kayıtlı cihaz da genel eşikleri kullanıyor. Eski ayarlar korundu.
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
| Faz 1: ayarlar ve güvenlik | Tamamlandı | RSSI girişi doğrulanıyor; parola blokları ve Return öncesi kilit yeniden kontrol ediliyor; gereksiz Fn olayı kaldırıldı. | Kilit kontrolü ve tuş teslimi atomik olmadığından eşzamanlı açma riski sürüyor. |
| Yerel kurulum ve geri dönüş | Tamamlandı | İmzalı evrensel uygulama kuruldu; önceki paket ve ayarlar yedeklendi, geçici geri yükleme ve imza doğrulandı. | Paket yerel; notarization veya yayımlanmış sürüm değil. |
| Son otomatik açma düzeltmesi | Tamamlandı | Eski imzaya bağlı macOS izin kaydı yenilendi. 19 Ekim'de üç otomatik açma ve iki tam kilitleme/uyandırma/açma çevrimi kaydedildi; kullanıcı çalıştığını doğruladı. | Farklı cihaz ve kilit ekranı durumları henüz kapsamlı test edilmedi. |
| Menü paneli | Tamamlandı | Cihaz ve sinyal durumu, kilit eşikleri, davranış ve ayarlar ayrıldı. Kayıtlı tercihler korundu. | Otomatik kilit ve açma çevrimi bu arayüz turunda denenmedi. |
| Menü için üst projeye katkı | Kısmen | [PR #199](https://github.com/ts1/BLEUnlock/pull/199) özgün `2eeb35d` tabanında yalnızca `8d551bf` değişikliğini içeriyor. | Birleştirme üst proje sahibinin kararını bekliyor. |
| Çoklu cihaz | Kısmen | VE ve VEYA grupları iç içe kurulabiliyor. Her cihazın ölçümü ve süresi bağımsız. Tek cihaz, bozuk kayıt, iptal, eşik değişimi ve uyku yolları sınandı. | Eski sinyal artık yeni açma izni vermiyor. Fiziksel çevrim bekliyor. |
| Çoklu cihaz için üst projeye katkı | Kısmen | [PR #200](https://github.com/ts1/BLEUnlock/pull/200) menü PR’ı #199 üzerindeki [tek ek değişikliği](https://github.com/KaanErgun/BLEUnlock/commit/23cb9e2df0c8205a03703475395c0cd0750da1a3) içeriyor. | İki PR da üst projenin incelemesini bekliyor. |
| Cihaza özel eşikler | Tamamlandı | Her cihazın iki eşiği 1 dBm adımla değiştirilebilir. Özel değerler kaydedilene kadar genel değerler geçerli. Varsayılana dönüş cihaz bazında çalışıyor. | Fiziksel mesafeye göre ayar ve kilit çevrimi kullanıcıyla yapılacak. |
| Eşikler için üst projeye katkı | Kısmen | [PR #201](https://github.com/ts1/BLEUnlock/pull/201) #200 üzerine [tek ek değişiklik](https://github.com/KaanErgun/BLEUnlock/commit/43cfd1c26f57867e1ca1fa5d62ae3cc4acc85b99) getiriyor. | Üst proje incelemesi bekleniyor. Birleşik güvenli bölge dalı bu katkı üzerine kuruldu. |
| Güvenli bölge | Kısmen | Eksik konum yetkisi eklendi. Süresiz bekleme giderildi. Yeni bölgede konumla açma seçili gelir ve kayıtta onay ister. Ekranı açık tutma bağımsız ve varsayılan kapalı. Kayıtlı bölgede iki dakika sonra gerçek ekran uykusu doğrulandı. Konum yenilemesi ve Bluetooth ekran koruyucuyu kapatmaz. | Eski ve çelişkili konum ölçümleri reddediliyor. Cihazlar uzaktayken açma ve fiziksel sınır geçişi bekliyor. |
| Güvenli bölge için üst projeye katkı | Kısmen | `contrib/safe-zone-and-lock-safety` dalında #201 üzerine üç commit hazır. Son kod `0521959`. Kayıt uyumu ve iki mimari doğrulandı. | Gönderim için açık onay gerekiyor. Eski `contrib/safe-zone` dalı eşik kaybı riski nedeniyle kullanılmayacak. |
| RSSI ve izin düzeltmeleri | Kısmen | RSSI/polling ve izin istemi için yerel `contrib/rssi-wake-safety` dalı mevcut. | İlgili düzeltmeler birleşik katkı dalında sınandı. Eski dalın ayrıca gönderilmesi planlanmıyor. |

## Düzeltme sırası

[İnceleme planındaki](docs/PLAN.md#inceleme-20261213) sekiz iş tek katkı dalında toplandı.
GitHub’daki mevcut katkılar yukarıda # işaretiyle gösterilir.

| Plan | Yerelde uygulanan değişiklik | Durum ve kalan iş |
|---|---|---|
| 1–2 | Güncel Bluetooth ve konum kanıtını kilitleme gecikmesinden ayır. | Kısmen. Sentetik kontroller geçti. Cihazlar uzaktayken gerçek uyanış ve sınır geçişi bekliyor. |
| 3–4 | Kilit ve açma sonucunu doğrula. Anahtar Zinciri okumalarını arka plana taşı ve gecikmiş sonuçları iptal et. | Kısmen. Uyuyan ekranda başlatma doğrulandı. Gerçek oturum değişimi ve eşzamanlı açma gözlemi bekliyor. |
| 5 | #201 ile güvenli bölgeyi uyumlu hale getir. | Tamamlandı. Dalların birleştirme denemesi, ayarların korunması ve iki mimari kontrol edildi. |
| 6–8 | Cihaz seçicisi, SQLite sorguları, güncelleme sıklığı ve giriş öğesinin hata yolları. | Tamamlandı. Seçici sinyali, bellek içi sorgular, sahte HTTP yanıtları ve reddedilen giriş ayarı kontrol edildi. |

## Diğer fazlar ve saha işleri

| Öncelik | Alan | Durum | Yapılacak iş | Tamamlanma ölçütü / bağımlılık |
|---|---|---|---|---|
| Acil | Yaklaşınca uyanma / sistem uykusu | Karar gerekli | 29 Ekim olayında pilde otomatik sistem uykusu ve güç düğmesiyle uyanma ölçüldü; yakınlık ancak uyanış sonrası algılandı. Güvenli bölgedeki yeni seçenek dışında, yakınlık beklerken otomatik sistem uykusunu önleme seçeneğinin pil davranışını kararlaştır. | Kullanıcının güç tüketimi tercihi; kontrollü kilit/ekran uykusu çevrimi. Uyku öncesi bağlantı kopmaları ayrı açık incelemedir; kalıcı düzeltme henüz uygulanmadı. |
| 1 | Faz 2: güvenli parola girişi | Kısmen | Tek aktif açma denemesi ve iptal; kilit/oturum/izin kapıları; Keychain ve modal davranışı; doğrulanmış açılış sonrası yan etkiler. | Kalıcı önbellek kullanılmıyor. Gerçek kilit ekranında yarış, iptal ve başarısızlık senaryoları sınanacak. Mevcut blok kontrolü yarışı tamamen kapatmaz. |
| 2 | Cihaz ve oturum doğrulaması | Bekliyor | Farklı mesafe, uyku/uyanma, ekran koruyucu, yeniden oturum açma ve login item senaryolarını doğrula. | Sonuçlar cihaz/sürüm ve geçme-kalma kanıtıyla kaydedilir. Mevcut üç açma tam test matrisi değildir. |
| 3 | Faz 3: kilit ve uyku | Kısmen | Elle/haricen kilitleme davranışı, kilit doğrulama ve hata yolu, ekran kapatma ve kullanıcı oturumu geçişlerini değerlendir. | Başlangıçta uyuyan ekran doğrulandı. Harici ekran varsa ayrıca denenecek. |
| 4 | Faz 4: BLE güvenilirliği | Karar gerekli | Çok örnekli yakınlık onayı, sinyal kaybı ile uzaklaşmayı ayırma, Bluetooth durumları ve kopma sonrası kurtarmayı değerlendir. | Örnek eşiği ve pasif mod kararı; Bluetooth kapatma/açma ve uyku sonrası kontrollü cihaz testleri. |
| 5 | RSSI ve izin düzeltmeleri için PR | Bekliyor | Yeni birleşik dalda geçersiz RSSI reddi ve izni tuş göndermeden isteme var. | Aynı değişiklikleri ikinci bir PR ile göndermeden önce üst projenin incelemesi beklenir. |
| 6 | Faz 5: kullanılabilirlik | Bekliyor | Keşifte önerilen çeviri, cihaz listesi/isimleri ve duraklatma işlerini ihtiyaca göre seç. | Ayrı faz kapsamı onaylanır; üretici kaynakları ve görsel/yerelleştirme kontrolleri doğrulanır. |
| 7 | Faz 6: kimlik ve modernizasyon | Karar gerekli | Bundle kimliği ve desteklenen macOS sürümleri; login item, bildirim ve medya API'leri; güncelleme kontrolü. | Kimlik ve sürüm kararı bekliyor. Güncelleme kontrolü artık `v` önekini destekliyor. |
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
| İnceleme kapsamı | Tamamlandı | Sekiz düzeltme grubu tek son katkı dalında hazırlandı. |
| VEYA kuralında belirsizlik | Tamamlandı | Önceki tam eşleşme geçersiz olduktan sonra arada kalan cihazlar sinyal zaman aşımını yenileyemez. İlk ölçümü bekleyen kurallar ve kesintisiz yakınlık ayrı değerlendirilir. |
| Bundle kimliği ve imza | Karar gerekli | Gelecek dağıtım mevcut bundle ID ile mi, yeni kimlikle mi yapılacak; Debug imzası ne olacak? Yerel kurulum mevcut ID ve Developer ID ile çalışıyor. |
| macOS destek aralığı | Karar gerekli | Gelecek sürüm 12'de mi kalacak, 13 veya üstünü mü hedefleyecek? |
| Parolanın bellekte tutulması | Tamamlandı | Her denemede arka planda, etkileşimsiz Anahtar Zinciri okuması yapılır. Kalıcı parola önbelleği yok. |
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
| 1 | [Uyanış ve yakınlık denemesi](docs/dev-log.md#hafta-sonu-20261213) | 5–10 dk, bu Mac ve kayıtlı cihazlar | Oturumun kilitlenebileceği özel bir zaman. |
| 2 | Sınır geçişinde Bluetooth kuralına dönüş | 3–5 dk, ilk uygun çıkışta | Güvenli konumdan çıkılacak zaman. |
| 3 | Yalnızca birleşik katkı dalını gönder ve PR aç. | 2–3 dk, GitHub | Gönderimden hemen önce açık onay. Yerel uygulama bundan bağımsız çalışıyor. |
