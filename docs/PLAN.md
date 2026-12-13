# BLEUnlock Fork — Geliştirme Planı

Önce [13 Aralık incelemesi ve önerilen düzeltme sırasını](#inceleme-20261213)
oku. Uygulama öncesindeki kapsam kararları [To-Do.md](../To-Do.md) içindedir.

Ölçüm: 2026-10-19, yerel commit aed8e21, upstream 2eeb35d (1.12.2), Xcode 27.1 / macOS 27.2.
Belge türü: keşif yol haritası. Güncel ilerleme ve kararlar yalnızca `To-Do.md` içindedir;
aşağıdaki kutucuklar keşif anındaki önerileri gösterir. Tarihli komut/çıktı kanıtları
`docs/dev-log.md` içinde tutulur. Platform iddialarının doğrulama turu keşifte tamamlanmadı;
"ölçüldü" ifadeleri devralınan keşif notlarıdır, bu çalışma tarafından bağımsız doğrulanmış
sonuç sayılmaz. Uygulamada kod, SDK ve güncel test kanıtı esas alınır.

<a id="menuden-sonra"></a>
## Menüden sonraki PR’lar için plan

13 Aralık 2026’da çoklu cihaz talebiyle #11 ve #123 için önceki erteleme kararı kaldırıldı.
Güvenli bölgede konumla kilit açma ve ekranı açık tutma birbirinden bağımsızdır.
Uygulama sırası ve kapsam kararları [To-Do.md](../To-Do.md) içinde izlenir.
Her PR, güncel üst proje tabanına uygulanabilir bir değişiklik olarak hazırlanır.
Bir önceki PR henüz birleşmediyse ilgili değişiklikler ayrı dalda tutulur ve bağımlılık açıklanır.
Yerel imzalı kurulumda mevcut güvenlik düzeltmeleri korunur.

### Birinci PR — Birden çok cihazla yakınlık kuralı

1. **Düzenleme.** Durum sekmesinden erişilen kural düzenleyicisinde cihaz veya grup eklenir.
   Her grupta “Tümü (VE)” ya da “En az biri (VEYA)” seçilir. Özet, örneğin
   “Saat VE (Telefon VEYA Kulaklık)” gösterir. Boş grup ve yinelenen cihaz kaydedilemez.
   İptal, çalışan kuralı değiştirmez. Kaydedilmiş bir kural yoksa mevcut cihaz tek başına kullanılır.
   Geçersiz kayıtlar kullanıcıya bildirilir ve otomatik açmaya izin verilmez.
2. **İzleme.** Tek Bluetooth yöneticisi kullanılır. Bağlantı, son geçerli ölçüm, ortalama,
   uzaklaşma gecikmesi ve sinyal kaybı her cihaz için ayrı tutulur. Bir bağlantı kurulunca
   hâlâ aranan cihazlara ait tarama devam eder. Kuraldan çıkarılmış bir cihazın gecikmiş
   yanıtı kararı değiştiremez. Uyku sonrası yeni ölçüm olmadan eski yakınlık kabul edilmez.
3. **Karar.** VE için bir uzak cihaz grubu uzak yapar, tümü yakınsa grup yakındır.
   VEYA için bir yakın cihaz yeterlidir, grubun uzak olması için tümünün uzak olması gerekir.
   Kalan sonuçlar belirsizdir. Belirsizlik açma yetkisi vermez. Sinyal zaman aşımı her
   cihazı bağımsız olarak uzak duruma geçirir. İlk ölçüm iki eşik arasındaysa karar bekler.
   Eşik değişirse yalnız etkilenen cihazların, ortak süre değişirse tüm cihazların
   eski ölçümleri temizlenir ve yeni sinyal beklenir.
   Yalnız birleşik durumun değişimi işlem başlatır.
   Gecikmeli açma uygulanmadan hemen önce güncel kural ve elle kilitleme durumu yeniden denetlenir.
4. **Kabul.** İki cihazın dört olasılığı ile iç içe üç cihazın sekiz olasılığı otomatik sınanır.
   Ayrıca eksik ölçüm, zaman aşımı, kuralın iptali, cihaz değişimi ve uyku test edilir.
   Fiziksel denemede saati yakın tutup telefonu uzaklaştırın. Kulaklık hâlâ yakındaysa
   örnek kural sağlanmalı. Kulaklığı da uzaklaştırınca gecikmeden sonra bir kez kilitlenmeli.
   Yalnız kulaklığı geri getirmek kuralı sağlamalı. Saati uzaklaştırınca diğer ikisi
   yakında kalsa bile kural bozulmalı. Açılma yalnız kullanıcının mevcut ayarları elverirse beklenir.

### İkinci PR — Güvenli bölgede kilitleme ve isteğe bağlı kilit açma

1. **Kurulum.** İlk kurulumda bölge bulunmaz. Kullanıcı “Bu konumu kullan” dediğinde
   konum izni istenir. İmzalı uygulamada konum yetkisi bulunmalıdır. Yanıt gelmezse
   istek 30 saniyede sonlandırılır ve yeniden deneme olanağı sağlanır.
   Merkez, ölçüm doğruluğu ve yarıçap gösterilir. Bölge düzenlenebilir
   ve silinebilir. Tek bölge için yarıçap 50–2.000 m aralığında, ilk değer 200 m seçildi.
   Yarıçap, merkezin ölçülen yatay hatasından küçük olamaz.
   Yeni bölgede “Bölgede otomatik kilitle” kapalı başlar. Kullanıcı açabilir.
   Konum bilgisi yalnız yerelde tutulur ve tanılama kayıtlarına eklenmez.
2. **Ölçüm.** Bölge içinde otomatik kilitleme duraklatılıyorsa macOS Core Location ile
   dakikada bir tek ölçüm istenir. Sınır geçişi bir sonraki ölçümde anlaşılabilir.
   Merkezden uzaklık yerelde hesaplanır. Mesafe ile yatay hata toplamı yarıçapı aşmamalıdır.
   120 saniyelik, geleceğe ait, eski sıradaki, eksik veya belirsiz bir ölçüm ya da
   izin kaybı normal kilit kuralına döndürür. Uyanışta yeni ölçüm beklenir.
   Bölgeyi silmek veya bölge içinde kilitlemeyi açmak dönemsel ölçümleri durdurur.
   Gerçek pil tüketimi ve konum doğruluğu saha denemesi gerektirir.
3. **Varsayılan davranış.** Doğrulanmış bölge otomatik kilitlemeyi ve ona bağlı bildirim,
   medya ve betik işlemlerini erteler. Konumla açma kapalıysa kilidi açmak için cihaz kuralı geçerlidir.
   Bölge terk edilirse, istisna kapatılırsa veya konum eskirse ertelenmiş uzaklaşma
   hâlâ geçerliyse tek kez işlenir. Cihaz geri gelmişse bekleyen işlem iptal edilir.
4. **Ekranı açık tut.** Varsayılan kapalıdır. Bölge doğrulandığında ve bölge
   içi kilitleme kapalıyken iki dakikalık sayaç başlar. Son kullanıcı girdisi
   üzerinden iki dakika geçince yalnız ekranın uykusu istenir. Konum
   yenilemeleri sayacı sıfırlamaz. Başka bir uygulama
   ekranı açık tutuyorsa 15 saniye sonra yeniden kontrol edilir. Kilit
   bildirimi, Bluetooth veya konum güncellemesi ekran koruyucuyu kapatmaz.
   Ekran uyandığında sayaç yeniden başlar. Kullanıcı ekranı açık tutmayı
   seçerse bu sayaç durur ve macOS’tan boşta ekran uykusunun önlenmesi istenir.
   İstek ölçümün kalan geçerliliğiyle sınırlıdır. Bölge belirsizleşirse, izin
   kaybolursa, oturum değişirse veya Mac uyursa zamanlayıcı ve güç isteği
   bırakılır. Genel güç ayarları değişmez. Ekran tercihi kilit açma izni vermez.
5. **Konumla kilidi aç.** Yeni bölge taslağında seçilidir. İlk kayıtta, sonradan
   açıldığında ve merkez veya yarıçap değiştiğinde risk uyarısının onayı gerekir.
   Eski kayıtlardaki izin korunur. Önceden izin verilmediyse kapalı kalır.
   Açıkken, elle kilitleme dahil, güncel oturumun kilitli olduğu doğrulanırsa
   Bluetooth kuralından bağımsız açma denenir. Ekranı açık tutma kapalıysa uyuyan
   ekranın uyanması beklenir. En fazla 10 saniyelik içeride ölçümü gerekir.
   Daha eski ölçümde kilit veya uyanış bildirimi sessiz bir konum yenilemesi başlatır.
   Genel açma kapalıysa veya yalnız uyandırma açıksa parola gönderilmez. Bir kilit için
   konuma dayalı parola denemesi tekrarlanmaz. Kayıtlı cihaza ait kurala dönüldüğünde
   daha önce uzaklaşmış bir cihazın kilitleme kararı kaybolmamalıdır.
6. **Kabul.** Sahte konumlarla merkez, sınır, dışarı, izin reddi, bayat ölçüm ve uyanış sınanır.
   Fiziksel denemede Mac bölgedeyken cihazı uzaklaştırın. Otomatik kilit olmamalı.
   Cihazı geri getirip bölge içi kilitlemeyi açın ve tekrar uzaklaşın. Normal gecikmede
   kilit beklenir. Otomatik kilitlemeyi kapatıp konumla açmayı onaylayın. Ekranı
   açık tutma kapalıyken ekranın iki dakika boşta kalınca kapanması, uyandırıldığında ve bölge
   doğrulandığında kilidin açılması beklenir. Dışarıda konumla açma beklenmez.

### Üçüncü PR — Cihaza özel sinyal eşikleri

1. **Ayar.** Kural düzenleyicisinde her cihazın güncel sinyali, kilitleme ve açma
   eşikleri birlikte gösterilir. −95 ile −30 dBm arasında 1 dBm adımlarla ayar yapılır.
   Kilitleme değeri açma değerini aşamaz. Yalnız uyandırma seçiliyse ikinci değer
   uyandırma eşiğidir. Genel olarak kapalı işlemler kapalı kalır.
2. **Kayıt.** Eski kurallar genel ayarları izler. Bir eşiği değiştirip kaydetmek iki
   değeri birlikte cihaz kimliğine bağlar. Ad değişikliği özel değerleri korur.
   Varsayılana dönüş ve cihazın kuraldan çıkarılması kayıtta özel değerleri siler.
   İptal değişiklikleri atar. Geçersiz kayıtla otomatik açmaya izin verilmez.
3. **Karar.** İki işlem de açıkken açma eşiğine ulaşan sinyal cihazı yakın yapar.
   Ortalama kilit eşiğinin altında gecikme boyunca kalırsa cihaz uzak sayılır.
   Tek işlem açıksa yakınlık için o işlemin eşiği kullanılır. Eşik değişikliğinde
   diğer cihazların ölçümleri, bağlantıları ve süreleri korunur. VE ve VEYA grupları
   cihazların ayrı ayrı hesaplanan durumlarını kullanır.
4. **Kabul.** Aynı sinyali alan cihazlarla farklı yakınlık sonuçları, eşitlik sınırları,
   eski kayıtlar, zaman aşımı, iptal, varsayılana dönüş ve uyku sonrası yeni ölçüm sınanır.
   Fiziksel denemede iki cihazı ayrı ayrı uzaklaştırıp kuralı ve kilit çevrimini gözlemle.
   Üst proje katkısı çoklu cihaz dalından ayrılır. Konum işlevine bağımlılığı yoktur.

<a id="inceleme-20261213"></a>
## 13 Aralık 2026 incelemesi ve düzeltme sırası

İnceleme tabanı `5bb71dd`, kurulu uygulama kodu `4c4f855`. [Ölçümler ve deneyler](dev-log.md#inceleme-20261213)
ile [güncel iş listesi](../To-Do.md) ayrı tutulur. Aşağıdakiler öneridir.
Bu plan, ekim ayındaki keşif notlarının aynı konulardaki önceliklerini günceller.

**Önce açma kararını düzeltmek gerekiyor.** Bir cihaz için kilitlemeyi ertelemek,
o cihazın hâlâ kilit açmaya uygun olduğu anlamına gelmemeli. Aynı ayrım konum
ölçümünde ve macOS’un kilit değişikliğini doğrulamasında da korunmalı.
İlk dört PR’ı birlikte doğrulamadan yeni sürümü günlük kullanıma almamayı öneriyorum.

Korunacak davranışlar

- İç içe VE ve VEYA, cihaz başına dBm eşikleri ve her cihazın bağımsız kayıp süresi.
- Onay verilmiş güvenli bölgede Bluetooth olmadan da kilit açma. Elle kilitlemenin
  ardından yeniden açılabilmesi kullanıcının seçtiği davranıştır. Bu izin
  verilmemiş kayıtlara otomatik eklenmez.
- Ekranı açık tutma kapalıyken yalnız doğrulanmış bölgede iki dakikalık ekran
  uykusu. Sunum ve video için ekranı açık tutma istekleri, ekran koruyucu ve genel
  macOS süreleri korunur. Genel otomatik açma yasağı ve yalnız uyandırma modu
  tüm kaynaklardan parola girişini engeller.

### PR 1 · Çoklu cihazda güncel açma kararı · yüksek · 1–2 gün

**Kaynaklar** — `BLE.swift:124–160,320–421,592–611`, `DeviceRulePolicy.swift:41–59`,
`AppDelegate.swift:488–507,551–568,624–635`.

1. Her cihazın son geçerli ölçüm zamanını ve açma koşulunu ayrı izle. Bağlantı
   koptuğunda, ölçüm eskidiğinde veya sinyal kilit eşiğinin altına düştüğünde
   eski yakınlık yeni açma yetkisi vermesin. Kilitleme gecikmesini ve sinyal
   kaybı sürelerini ayrı işlet. Pasif taramada yeni bir ölçümle tekrar doğrulama
   mümkün kalsın.
2. Aynı kural ağacını açma ve ayrılma için ayrı değerlendir. Açmada VE için tüm
   gerekli dallar, VEYA için en az bir tam dal geçerli olsun. Kuyruğa alma ve
   gönderim öncesinde aynı koşulu tekrar değerlendir. Geçerli güncel ölçüm
   geri geldiğinde daha önceki `near` kaydı yeni kararı engellemesin.
3. **Karar gerekiyor.** Sürekli iki eşik arasında kalan VEYA dalı, son yetkili
   cihaz uzaklaşınca kilidi süresiz erteleyebiliyor. Önerim, daha önce sağlanmış
   kural son geçerli yakınlığını kaybettiğinde mevcut sinyal zaman aşımını üst
   sınır almak. Belirsiz ölçümler bu süreyi yenilemesin. İlk açılıştaki belirsizlik
   ve geçerli başka bir VEYA dalı ayrı sınanmalı. Yeni süre veya ek örnek sayısı
   saha ölçümü olmadan sabitlenmesin.

**Kabul** — Saatin bağlantısı kesildikten 55 saniye sonra telefon yakına
geldiğinde `saat VE telefon` açma üretmemeli. Aynı durumda `saat VEYA telefon`
telefonla çalışmalı. Zayıf saat sinyali 300 saniyelik kilit gecikmesi boyunca
açma izni vermemeli. İç içe kural, eşiğin tam sınırı, yeniden bağlantı ve
ölçüm sırasında eşik düzenleme için sahte saatle test yazılmalı.

### PR 2 · Konumun güncelliği ve izin geçişleri · yüksek · 0,5–1 gün

**Kaynaklar** — `SafeZoneMonitor.swift:126–150,178–200,243–281`,
`SafeZoneEditor.swift:99–116`, `AppDelegate.swift:422–443,491–494,593–609`.

- Her başarısız konum isteğinden sonra, hata öncesi örnek yeni izin vermesin.
  Aynı zaman damgasında çelişen iki sonuç gelirse yeni ve tutarlı ölçüm bekle.
  Tekrarlanan aynı ölçüm geçerlilik süresini uzatmasın. Belirsizlikte normal
  kilitleme kuralları hemen uygulanabilsin.
- “Bu konumu kullan” için güncel ölçüm iste. Önerilen yaş sınırı 10 saniye.
  Eski merkezi sessizce kaydetme. Ölçüm alınmasını mevcut bölgenin içinde olma
  sonucundan ayır. Konum geçmişi veya koordinat günlüğü ekleme.
- Açma için 10 saniyelik sınır, yarım saniyelik bekleme sırasında aşılacaksa
  en fazla bir sessiz yenileme yap. Gönderim başlamadan sona eren konum
  denemesinde araya giren BLE gelişini güncel kuralla yeniden değerlendir.
  Devam eden bir parola girişinin yetki kaynağını değiştirme.

**Kabul** — Hata öncesi konumun geri gelmesi, eş zamanlı çelişki, izin iptali
ve 119,9 saniyelik merkez adayı erişim vermemeli. 9,8 saniye yaşındaki ölçümle
başlayan denemede taze veri olmadan gönderim olmamalı. Yeni ve geçerli veri
geldiğinde en fazla bir giriş yapılmalı. 30 saniyelik konum zaman aşımı korunmalı.

### PR 3 · Kilit ve açma sonucunu doğrulama · yüksek · 1–2 gün

**Kaynaklar** — `AppDelegate.swift:283–351,512–623,691–731,971–978,1086–1091`,
`UnlockPolicy.swift`, `Tests/AppRuntime`.

- Kilit isteği, kilidin doğrulanması ve başarısızlığı ayrı ele al. Kilitleme
  çağrısının ve ekran koruyucunun başlatılmasının sonucunu denetle. Geçerli
  oturumun kilidi doğrulandığında başarı bildirimi ve ilgili betik (`away`
  veya `lost`) bir kez çalışsın. README’deki olay adlarını ve betik
  argümanlarını koru. Başarısızlık veya zaman aşımında açık hata göster.
- Açma sırasında bir kilit çevrimine tek işlem bağla. Bekleyen işlemi iptal
  etmek ile kimlik bilgisinin gönderilmiş olması ayrı değerlendirilsin. Aynı
  BLE yakınlığında tekrar uyanış ikinci parola göndermesin. Gerçek uzaklaşma
  ve yeniden geliş için mevcut ayrı deneme hakkını test et.
- `unlocked` betiğini ve oynatmayı doğrulanmış açma sonrasına taşı. Parola
  gönderilmesi başarı sayılmasın. Kullanıcı kendi açmışsa yalnız geçen süreye
  bakarak sonucu uygulamaya mal etme. Eski bir bildirimi yeni kilide bağlama.
- Kilit, uyandırma, Esc ve tuş gönderimi öncesinde etkin oturumu denetle.
  Gönderim iznini ilk olaydan önce yeniden kontrol et. Eksik izin, değişen
  kullanıcı, uyku veya başka bir yöntemle açılma halinde bekleyen işi iptal et.
  CGEvent kontrolü ve teslimi atomik olmadığı için kalıntı riski açıkça belirt.

**Kabul** — Kilit oluşmadığında başarı bildirimi ve başarı betiği sıfır,
kilit açılmadığında `unlocked` ve medya devamı sıfır, doğrulanmış tek açılışta
ikisi en fazla bir kez. İkinci uyanışta, geç gelen oturum bildiriminde ve
erişim izni kaybında fazladan tuş veya parola okuması olmamalı.
Gerçek uygulama testinden önce mevcut testlerde doğrudan başarı bekleyen
senaryoları istek ve doğrulama olarak ayır.

### PR 4 · Anahtar Zinciri ve hata yolları · yüksek · 0,5–1 gün

**Kaynaklar** — `AppDelegate.swift:792–868,1140–1144`. Yeni üretim bağımlılığı
ve kalıcı parola önbelleği gerekmiyor.

- [Apple’ın Anahtar Zinciri güncelleme akışını](https://developer.apple.com/documentation/security/updating-and-deleting-keychain-items)
  izle. Mevcut öğeyi dar bir sorguyla güncelle. Yalnız bulunamadığında ekle.
  Yazma hatasında önceki kayıt korunmalı. Boş veri ve bozuk UTF-8 kontrollü
  biçimde reddedilmeli. Kullanıcıya gösterilen hata metinleri sekiz dilde olmalı.
- [Apple’ın okuma yönergesine](https://developer.apple.com/documentation/security/secitemcopymatching(_:_:))
  uygun olarak engelleyici okumayı ana iş parçacığından çıkar. Kilit ekranında
  uygulama içi modal açma. Sonuç döndüğünde PR 3’teki aynı işlem, oturum ve
  yetki hâlâ geçerliyse devam et. Gerçek parola test girdisi veya günlük olmasın.

**Kabul** — Sahte depoda bulunamadı, erişim reddi, güncelleme hatası, bozuk/boş
veri ve gecikmiş yanıt için çökme, yanlış başarı, gereksiz Return veya eski
kaydın kaybı olmamalı.

### PR 5 · Üst projeye katkıyı birleştirmeye hazırlama · gönderim öncesi · 0,5–1 gün

1. #199 ve #200 ortak taban. #201 ile `contrib/safe-zone` birbirine paralel.
   Önerim güvenli bölge katkısını cihaz eşiklerini içeren yeni bir yerel
   bütünleştirme dalında hazırlamak. Mevcut dalların geçmişini koru. Önce
   birleşen PR’a göre son tabanı seç ve birleşik farkı ayrıca incele.
2. `deviceRule.v1` için #201 → bölge düzenleme → cihaz kuralını kaydetme → yeniden
   açma sınamasında adlar, kural ve özel eşikler birebir kalmalı. Kısmi eski veri
   göçü ve bilerek varsayılana dönüş ayrıca sınanmalı.
3. Katkı dalında yerel sürümün sınırlı uyandırma denemelerini, ilgili güvenlik
   düzeltmelerini ve çalışma zamanı testlerini koru. Sekiz çeviri tablosunu ve
   iki README’yi birlikte doğrula. Katkı testleri yerel `master` dosyalarına
   bağımlı kalmasın.
4. Üst projenin 10.13 hedefini değiştirmeden önce destek kararı al. Xcode 27’de
   macOS 12 doğrulamasını açıkça belgele. Normal derlemenin izlenen Info.plist’i
   değiştirmesini önle. Gönderim için ayrıca onay alınır.

**Kabul** — Çakışmasız deneme birleştirmesi, ayar turunda sıfır veri kaybı,
belgelenen hedeflerde derleme ve dalın tek başına çalıştırılabilir testleri.
Denemeyi yalıtılmış tercihlerle yap.

### PR 6–8 · Kaynak kullanımı ve bakım

| Sıra ve tahmin | Gerekçe ve yapılacak iş | Kabul ölçütü |
|---|---|---|
| 6 · BLE seçici ve kalibrasyon · 0,5–1 gün | `BLE.swift:246–253,446–467,546–580`, `RuleEditor.swift:267`, `StatusPanel.swift:175,338`. Pasif moda geçerken seçicinin açtığı bağlantıları da kapat. Liste filtresi, izleme ve kalibrasyonun veri kaynaklarını ayır. Kayıtlı genel eşik ve sürelerin türünü, sınırını ve sırasını başlangıçta doğrula. | Pasif geçişte sahipsiz bağlantı kalmaz. Süresi geçmiş dBm güncel gibi gösterilmez. Eşik altı satır listeden çıkar. Kapalı, arada ve ölçüm bekleyen durumlar ayırt edilir. Bozuk bir açma ayarı geçerli kilitlemeyi sessizce bozmaz. |
| 7 · SQLite kaynakları · 2–4 saat | `LEDeviceInfo.swift:13–29,44–89`. Yalnız okuma açılışı, başarısız bağlantının kapatılması, bağlı sorgu parametreleri ve her dönüş yolunda [sqlite3_finalize](https://www.sqlite.org/c3ref/finalize.html) kullan. | Bellek içi SQLite testinde bulunan ve bulunamayan kayıtlar sonrası açık sorgu sayısı başlangıca döner. Veritabanına erişilemediğinde cihaz seçimi çalışır. |
| 8 · Güncelleme ve giriş ayarları · 0,5–1 gün | `checkUpdate.swift:11–49` ve `AppDelegate.swift:931–936`. Yayın yokken 404 yanıtını ve ağ hatalarını süreli olarak hatırla. Eşzamanlı istekleri birleştir. Sürüm bileşenlerini sayısal karşılaştır ve isteğe bağlı `v` önekini tanı. Otomatik başlatma anahtarını yalnız sistem işlemi başarılıysa kaydet. | 404 sonrası her açılışta yeni istek yok. Aynı/eski sürüm bildirim üretmez. Daha yeni sürüm tek bildirim üretir. Sistem kaydı reddederse iki menü ve kayıtlı tercih eski durumunu korur. |

### Saha doğrulaması ve kapsam

Her değişiklikte önce gözlemi yeniden üreten bir test ekle, ardından
`./scripts/check.sh` çalıştır. Arayüz değişikliklerinde Türkçe ve İngilizce
öncesi/sonrası görüntülerini kaydet. Birleşik sürümde önce sahte giriş ve
saatle test et. İmzalı fiziksel denemeleri özel bir ortamda yap.

| Deneme | Süre ve yer | Beklenen gözlem |
|---|---|---|
| Saat VE telefon, ardından saat VE (telefon VEYA kulaklık) | 5–10 dk, Mac ve cihazlar | Deneme için konumla açmayı kapat. Saatin bağlantısı kesilmişken diğer cihazın gelişi tek başına açmaz. Geçerli alternatif dal ve saat birlikte açabilir. Deney sonunda önceki ayarı geri yükle. |
| Güvenli bölge ve ekran | 3–5 dk, kayıtlı konum | Cihazlar uzaktayken iki dakika giriş yapma. Ekran kapalı kalır. Dokunarak uyandırınca bölge doğrulanırsa tek açma beklenir. Ayar kapalıyken konum açma yetkisi vermez. |
| Sınır ve oturum değişimi | İlk uygun çıkışta 3–5 dk, Mac | Dışarıda normal cihaz kuralı geri gelir. Başka oturuma geçişte önceki oturum tuş, kilit veya uyandırma olayı üretmez. |

Dağıtım kimliği, notarization ve yayın betiği ayrı bir karar gerektiriyor.
`release` ve Xcode projesindeki eski ekip kimliği değiştirilmeden mevcut
yerel imzalı kurulumun yeniden üretilebildiği varsayılmamalı. Otomatik yayın,
kalıcı güç profili değişikliği ve parola önbelleği bu düzeltme grubuna dahil değil.

---

## 1. Özet · 19 Ekim 2026 tarihli ilk keşif

Buradan sonraki bölümler ilk keşif sırasındaki kodu ve o günkü önerileri
anlatır. Eski satır numaraları, hata listesi, süreler ve kısıtlar tarihsel
bağlam içindir. Yeni değişiklikleri yukarıdaki incelemeye göre değerlendir.

**Durum.** Upstream (ts1/BLEUnlock) son push 2024-07-12; 77 açık issue, 20 açık PR, maintainer "aktif geliştirme yok" diyor (#159). Proje Xcode 27 ile derlenmiyordu (deployment target 10.13; 27.0 SDK'nın alt sınırı 12.0), hosted CI içeriyordu, release betiği ve team kimliği ts1'e bağlı. Faz 0: derleme, CI silme ve bağlantılar kapatıldı (yerel ağaç derleniyor: `scripts/check.sh` exit 0, ~12 s; CI silindi; AboutBox/checkUpdate bağlantıları fork'a çevrildi). Release betiği (`release:10-11`, takeshi.sone@gmail.com / 42LGPQYC7M) ve pbxproj team kimliği hâlâ ts1'e ait (Z22) → F6/F7.

**Neden fork.** Ürünün çekirdek yolu üç ciddi hatayı taşıyor ve kimse düzeltmiyor: (1) parola, tek bir bayat kilit yoklamasından sonra sistem geneline tuş olayı olarak yazılıyor ve yarış durumunda ön plandaki uygulamaya düşüyor (#182, kritik); (2) macOS 26/27 kilit ekranı ilk tuş olayını alanı açmak için yutuyor, 20 karakterlik ilk olay kayboluyor, Mac açılmıyor (#193, #160, #174); (3) CoreBluetooth'un "RSSI yok" değeri 127, 0 dBm'e (en yakın) kelepçelenip anında açma tetikliyor (ölçüldü: callback'lerin %5–9'u, iki ölçüm; cihaz bazında %0–17). Bunların dışında uyandırma timer'ı sızıyor (uykuyu engelliyor, #149), MediaRemote 15.4'ten beri ölü (#151), Launcher/bildirim API'leri deprecated.

**Hedef.** Kaan'ın günlük kullandığı Mac'te (macOS 27) güvenli ve güvenilir çalışan, kendi imza kimliğiyle notarize edilmiş, yerel gate ile doğrulanan bir fork; sonra topluluk katkılarını adil biçimde alan küçük bir bakım hattı.

**Öncelik sırası (en fazla 5).**
1. Parola yazma yolunu fail-closed yap ve macOS 26/27'de açmayı geri getir (#182, #193) — Faz 1–2.
2. Kilit/uyku/uyandırma durum makinesini açık hale getir: dış kilitler otomatik açılmaz, uyandırma döngüsü sınırlı, kilit doğrulanır (#137, #149, #169) — Faz 3.
3. BLE yanlış pozitiflerini ve kurtarmayı çöz (127 reddi Faz 1'de; zaman sınırlı onay, boşluk≠uzaklık, tüm CBManagerState) — Faz 4.
4. Topluluk katkılarını hunk bazında al; tek "pause" mekanizması ile 10+ talebi kapat — Faz 5.
5. Kimlik (team, bundle id, target 13), deprecated API temizliği, release betiği, tap, ilk sürüm — Faz 6–7.

**Toplam takvim.** F1 3–4 g + F2 1.5–2 h + F3 1 h + F4 1 h + F5 1 h + F6 1 h + 2 g + F7 3–5 g ≈ **7–8 hafta seri**. F4 yalnızca F1'e bağlıdır; F2/F3 ile paralel yürütülebilir (o zaman ≈ 6–7 hafta).

## 2. İlkeler ve kısıtlar

- **Güvenlik önce.** Parola yazma yolu fail-closed: kilit durumu bilinmiyorsa (CGSessionCopyCurrentDictionary nil, SecureInputPID bilinmiyor) YAZMA. Kilitleme yolu fail-open: şüphe varsa kilitle (kilitlemek güvenli eylemdir). Hiçbir durumda "bilinmeyen koşul = kilitlemeyi atla" (PR #184'ün hatası).
- **En küçük değişiklik (YAGNI).** Saf mantık AppDelegate/BLE'den yalnızca test edilecek kadar çıkarılır; scheduler/protokol katmanı, DI çerçevesi, XCTest host target yok. Saf tipler yalnızca test edilecek karar noktaları için: `UnlockCoordinator`/`KeystrokePlan` (F2), `LockState` (F3), `ProximityEngine`/`CentralStatePolicy` (F4), `isNewer` (F6); başka soyutlama eklenmez.
- **Önce birebir taşı, sonra değiştir.** Değişecek her saf fonksiyon önce davranışı aynı kalarak çıkarılır ve eşdeğerlik testi yazılır; davranış değişikliği ayrı commit (bisect edilebilirlik).
- **Hosted CI yok.** Doğrulama `scripts/check.sh` (build + swiftc testleri + l10n parite + grep guard'lar) ve bu belgedeki cihaz test adımları. `brew tap-new`'un ürettiği workflow'lar dahil hiçbir `.github/workflows` dosyası içeri girmez.
- **Dil.** Kod, tanımlayıcı, commit İngilizce (Conventional Commits, `type(scope): summary`); plan, dev-log, kullanıcıya dönük göç notu Türkçe. README İngilizce.
- **UI dizeleri `.strings`'te.** Her yeni anahtar tüm lproj'lara (bugün 8, Faz 5 sonrası 12) birden girer; eksik anahtar ham anahtar olarak görünür (ölçüldü). Base=İngilizce mimarisi korunur (7 çeviri ona bağlı); tr her anahtarla birlikte yazılır.
- **Her fazın ölçülebilir doğrulaması.** "Derleniyor" kanıt değildir: test sayısı, exit kodu, `log show` satır sayısı, `pmset -g assertions` çıktısı, ekran görüntüsü dosya adı; tarih + commit ile dev-log'a.
- **Onay kapıları.** `git push`, remote ekleme/değiştirme, `git init` (tap), notarytool gönderimi, GitHub Release, tracked dosya silme (Launcher/, FUNDING.yml, entitlement), bundle id / deployment target değişikliği: Kaan'ın açık onayı olmadan yapılmaz.
- **Özel API'ler zarifçe bozulur.** SACLockScreenImmediate, MediaRemote, IODisplayWrangler, CGSSessionScreenIsLocked: çağrı başarısızsa özellik kapanır ve loglanır; uygulama çökmez, sessizce yanlış davranmaz.
- **Upstream'e geri katkı politikası.** Upstream terk edilmiş; fork bağımsız yaşar. PR/fork kodu fikir ve veri kaynağıdır, merge kaynağı değil: hunk'lar elle alınır, commit gövdesinde `Based on upstream PR #N by <user>` ile anılır; CLAUDE.md, Co-Authored-By, workflow dosyaları asla alınmaz. Reddedilen PR'ların gerekçesi bölüm 6'da durur ki katkı sahiplerine cevap verilebilsin. Upstream canlanırsa küçük, bağımsız düzeltmeler (127 reddi, wakeTimer, #97) upstream'e PR olarak sunulabilir; kimlik/dağıtım işleri sunulmaz.
- **"Ölçüldü" etiketi** yalnızca bu makinede veya keşifte gerçekten ölçülen şeyler için kullanılır; emin olunmayan platform davranışı "doğrulanacak" etiketiyle bölüm 10'a bağlanır.

## 3. Mevcut mimari

### 3.1 Dosya → sorumluluk

| Dosya | Satır | Sorumluluk |
|---|---|---|
| `BLEUnlock/AppDelegate.swift` | 736 | Tek "God object": NSStatusItem menüsü, 14 UserDefaults anahtarı, BLEDelegate, uyku/uyanma/kilit gözlemcileri, Keychain, CGEvent parola yazımı, event script, MediaRemote, NSUserNotification, Launch at Login |
| `BLEUnlock/BLE.swift` | 460 | CBCentralManager (main queue), sürekli allowDuplicates tarama, cihaz listesi + GATT Device Information, tek cihaz izleme (pasif/aktif), presence durum makinesi (close/away/lost), 5 örnek ortalama |
| `BLEUnlock/LEDeviceInfo.swift` | 90 | `/Library/Bluetooth/*.db` SQLite okuma (ad/MAC) — FDA olmayan süreçte EPERM, ölü (ölçüldü 27.2; başlangıç sürümü bilinmiyor) |
| `BLEUnlock/appleDeviceNames.swift` | 165 | Model kodu → pazarlama adı tablosu; iPhone 13 / Watch 7'de bitiyor; `apple-device-names` üretici betiğinin çıktısı |
| `BLEUnlock/checkUpdate.swift` | 48 | 24 saatlik GitHub releases/latest sorgusu; `!=` string karşılaştırması; lastUpdateCheck yalnızca başarıda yazılıyor |
| `BLEUnlock/lowlevel.c` / `.h` | 18 | `wakeDisplay()` (IOPMAssertionDeclareUserActivity), `sleepDisplay()` (IODisplayWrangler IORequestIdle), `SACLockScreenImmediate` bildirimi (private login.framework) |
| `BLEUnlock/MediaRemote.h` | 10 | Private MediaRemote prototipleri (IsPlaying sorgusu 15.4+'ta ölü, SendCommand çalışıyor) |
| `BLEUnlock/AboutBox.swift` + xib | 42 | About penceresi; linkler fork'a çevrilmiş (db434d1) |
| `BLEUnlock/*.lproj/Localizable.strings` | 38 anahtar × 8 | Base, da, de, ja, nb, sv, tr, zh-Hans; parite tam (ölçüldü) |
| `Launcher/` | — | LSBackgroundOnly login-item helper (SMLoginItemSetEnabled, deprecated 13.0) |
| `BLEUnlock.xcodeproj/project.pbxproj` | — | İki target; DEVELOPMENT_TEAM 42LGPQYC7M ×4 (389, 413, 556, 587); PRODUCT_BUNDLE_IDENTIFIER jp.sone.* ×4 (397, 421, 565, 596); MACOSX_DEPLOYMENT_TARGET 12.0 (481, 538); archive-only CFBundleVersion bump fazı (310) |
| `release` | 76 | ts1'in Apple ID/team'i hard-coded (10-11), `--password` komut satırında (33), Launcher ayrı notarize (67) |
| `scripts/check.sh` | 8 | Tek gate: unsigned Debug build (CODE_SIGNING_ALLOWED=NO); test yok |
| `README.md` / `README.ja.md` | 232 / 252 | Upstream ile birebir aynı; CI rozeti (5), "macOS 10.13" (27), `brew install bleunlock` (35), ts1 Releases (40), LINE Notify örneği (155-172) |

### 3.2 Kritik akışlar

**BLE proximity → kilit/açma.** `BLE.updateMonitoredPeripheral` (BLE.swift:235-264): HAM tek örnek `>= unlockRSSI` → `presence = true` → `updatePresence(true,"close")` (:237-241; pencere :241'de temizlenir). 5 örnek ortalama `< lockRSSI` ise `proximityTimer` (varsayılan 5 s) → "away"; `signalTimeout` (60 s) boyunca örnek yoksa "lost" (:187-200). `AppDelegate.updatePresence` (AppDelegate.swift:219-245): presence=true → bildirim kaldır, displaySleep ise `wakeDisplay()` + 1 s tekrarlayan `wakeTimer` (:226-233), `tryUnlockScreen()` (:234); presence=false → `!isScreenLocked() && lockRSSI != LOCK_DISABLED` ise pause/lock/notify/script (:237-242), ardından koşulsuz `manualLock = false` (:243).

**Şifre yazma.** `tryUnlockScreen` (AppDelegate.swift:280-307): 5 guard (:281-285), screensaver'da Esc (:287-293), `wakeWithoutUnlocking` guard (:295), 0.5 s default-mode Timer (:297) → TEK `isScreenLocked()` yoklaması (:298) → senkron `fetchPassword(warn: true)` (:299; Keychain prompt kilit altında görünmez) → `fakeKeyStrokes` (:247-269): 20 UTF-16 birimlik chunk'lar virtualKey 49 ile `.cghidEventTap`'e (:262-263), Return olarak virtualKey 52 (:267-268; kVK_Return 0x24 değil), buffer deallocate edilmez (:256). Üç bağımsız tetik: :234, :315 (onDisplayWake), :329 (onSystemWake). `isScreenLocked()` (:271-278) anahtarı `as? Int` okur, yoksa false.

**Uyandırma.** `wakeTimer` yalnızca `onDisplayWake` (:313) iptal ediyor; yeni presence her seferinde eskisini invalidate etmeden üzerine yazıyor (:229). `onSystemSleep` activation policy'yi `.regular` yapıyor (:339), `onSystemWake` 1 s sonra `.accessory` (:327).

**Event script.** `runScript` (:167-178): `~/Library/Application Scripts/jp.sone.BLEUnlock/event` `[reason, lastRSSI]`; hatalar `try?` ile yutulur; yalnızca away/lost (:241), unlocked (:305), intruded (:347) olayları; Lock RSSI = Disable iken away/lost hiç çalışmaz.

**Launcher/login item.** `toggleLaunchAtLogin` (:517-522) `SMLoginItemSetEnabled("...Launcher")`; menü işareti prefs'ten, gerçek kayıttan değil; helper `Launcher/AppDelegate.m:22` deprecated `launchApplication:` ile ana uygulamayı açar.

**Bildirim.** NSUserNotification (deprecated 11.0): kilit bildirimi (:140-152), güncelleme bildirimi (checkUpdate.swift:44-47); tıklama kilit bildirimi dışındaki her bildirimde releases sayfasını açar (:159-165).

**MediaRemote.** `pauseNowPlaying` (:180-192) IsPlaying callback'i true dönerse Pause gönderir; callback 15.4+'ta daima false (ölçüldü 27.2) → özellik sessizce ölü. `MRMediaRemoteSendCommand` çalışıyor (ölçüldü).

**Güncelleme.** `checkUpdate()` launch'ta (:726) ve her açılmadan 2 s sonra (:353-355); fork'ta release yok → HTTP 404 → `lastUpdateCheck` yazılmaz → her launch ve her açılmada istek (ölçüldü).

### 3.3 Bilinen zayıflıklar

| # | Konum | Sorun | Önem | İlgili |
|---|---|---|---|---|
| Z1 | AppDelegate.swift:297-306 | Tek kilit yoklaması, senkron Keychain, sonra sistem geneli asenkron CGEvent; chunk/Return öncesi yeniden doğrulama yok | kritik | #182, #91 |
| Z2 | AppDelegate.swift:234, :315, :329 | Üç tetik, üç bağımsız timer; in-flight guard yok; `unlockedAt` yazmadan önce okunmuyor | yüksek | #182 |
| Z3 | AppDelegate.swift:247-269 | 20 karakter tek olayda; loginwindow ilk olayı alanı açmak için yutuyor (macOS 26/27'de ölçüldü, loginwindow binary dizesi; 14/15 V1 ile doğrulanacak); Return 0x34 (legacy) | yüksek | #193, #160, #174 |
| Z4 | BLE.swift:307, :374 | RSSI 127 / pozitif → 0 dBm kelepçesi (en güçlü sinyal); %5–9 callback (iki ölçüm), cihaz bazında %0–17; 127 sentinel'i yalnızca didDiscover (:307) için belgeli, :374 için varsayım ama `>= 0` filtresi ikisini de kapsar | yüksek | #148, #52, #90 |
| Z5 | BLE.swift:237-241 | Açma tek ham örnekle; açılınca pencere temizleniyor → bir sonraki kilit kararı tek örnek | yüksek | #148, #41, #137 |
| Z6 | AppDelegate.swift:243, :309-316 | Dış kilitler (Ctrl-Cmd-Q, hot corner) `manualLock` yapmıyor; manualLock ilk presence kaybında siliniyor | yüksek | #137, #52, #125 |
| Z7 | AppDelegate.swift:226-233 | `wakeTimer` invalidate edilmeden üzerine yazılıyor; tek UserIsActive assertion'ı sürekli yenilenir → ekran uykusu süresiz ertelenir; N sızan timer = N Hz çağrı; onDisplayWake yalnızca sonuncuyu iptal eder | yüksek | #149, #104, #147, #169, #121 |
| Z8 | AppDelegate.swift:664-674 | Erişilebilirlik yalnızca launch'ta; Fn (vk 63) hack'i; açma öncesi preflight yok | yüksek | #193, #140, #106, #177 |
| Z9 | BLE.swift:202-222 | `.unauthorized/.resetting/.unsupported/.unknown` → `default: break`; .poweredOn'da yalnızca activeModeTimer nil ise rescan | yüksek | #76, #38, #165, #180 |
| Z10 | BLE.swift:280-298, :385-390 | didDisconnect/didFailToConnect yok; disconnected peripheral'da readRSSI hack'i (:283-285); 10 s kör pencere | orta | #85, #145, #38 |
| Z11 | BLE.swift:253-262 | proximityTimer örnek gelmese de "away" ilan ediyor (boşluk = uzaklık sanılıyor) | orta | #145, #85, #41 |
| Z12 | AppDelegate.swift:180-203 | MediaRemote IsPlaying 15.4+'ta ölü; özellik sessizce çalışmıyor | orta | #151, #168, #174 |
| Z13 | AppDelegate.swift:711-720 | `com.apple.screenIsLocked` gözlenmiyor; session resign/active gözlenmiyor (FUS) | orta | #180, #137 |
| Z14 | lowlevel.c:11-18, AppDelegate.swift:212-214 | IORequestIdle kilitten hemen sonra; harici ekran uyanmıyor; 26/27'de Apple'ın kendi pmset'i SkyLight kullanıyor | orta | #169, #147, #84 |
| Z15 | AppDelegate.swift:474, :481 | Minimum RSSI diyaloğu boş OK → 0 → liste boş | orta | #97, #76 |
| Z16 | AppDelegate.swift:684 vs :687-707 | `monitorDevice()` prefs uygulanmadan önce; ilk signalTimer varsayılan 60 s | düşük | — |
| Z17 | checkUpdate.swift:22-25, :36 | lastCheck yalnızca başarıda; `!=` karşılaştırma; completion URLSession kuyruğunda | orta | — |
| Z18 | AppDelegate.swift:521, :141, :207 | SMLoginItemSetEnabled (dep. 13.0), NSUserNotification (dep. 11.0), launchApplication (dep. 11.0) | orta | #156 |
| Z19 | LEDeviceInfo.swift:12,18,43,67 | /Library/Bluetooth TCC korumalı (ölçüldü); sqlite3_finalize yok; SQL interpolasyonu | düşük | #150, #161, #173 |
| Z20 | BLE.swift:441 | `device.model != nil && device.model != nil` (manufacture olmalı) | düşük | #150 |
| Z21 | AppDelegate.swift:442, :406-407 | `String(data:)!` force unwrap; SecItemDelete+Add (ACL "Always Allow" kararı her değişimde kaybolur) | düşük | — |
| Z22 | project.pbxproj:389,413,556,587; release:10-11 | ts1'in team/Apple ID'si; Release archive üretilemiyor | kritik (dağıtım) | — |

## 4. Platform gerçekleri

| İddia | Güven | Kaynak | Plana etkisi |
|---|---|---|---|
| macOS 14+ kilit ekranı parola alanını gizli tutar ve İLK tuş olayını alanı açmak için yutar; 20 karakterlik ilk olay kaybolur, Return boş alana gider (27.2 loginwindow logu: "Password view hidden and ! ignore when hidden") | yüksek | https://github.com/shui462115/BLEUnlock/commit/5219ca4eccdd4280118c5ac86c112c29e6ab0636 ; yerel `log show` (process loginwindow) | F2: karakter üretmeyen reveal tuşu → 0.8 s → yaz → doğrula → ≤1 retry |
| `CGSessionCopyCurrentDictionary()` kilitliyken `CGSSessionScreenIsLocked` = CFBoolean true, açıkken anahtar YOK (27.2 ölçüldü); kod `as? Int` okuyor | yüksek | https://developer.apple.com/documentation/coregraphics/cgsessioncopycurrentdictionary() ; yerel probe | F2: `as? Bool`; dict nil = "bilinmiyor" = yazma |
| `com.apple.screenIsLocked` / `screenIsUnlocked` distributed bildirimleri 27.2'de hâlâ atılıyor; Chromium/Electron aynı adlara dayanıyor | yüksek | https://raw.githubusercontent.com/chromium/chromium/main/ui/base/idle/idle_mac.mm ; yerel log 18:12:22 | F2: screenIsLocked gözlemi; bekleyen timer iptali |
| CGEvent.post için gereken TCC ayrıcalığı PostEvent'tir ve Erişilebilirlik paneline maplenir; doğru API `CGPreflightPostEventAccess()` / `CGRequestPostEventAccess()` (10.15+); 26/27 release notlarında event posting/Accessibility değişikliği yok | yüksek | https://developer.apple.com/forums/thread/820594 ; https://developer.apple.com/documentation/coregraphics/cgrequestposteventaccess() | F2: Fn hack'i kalkar; her denemede preflight |
| Kilitliyken `kCGSSessionSecureInputPID` = loginwindow (pid 615, 27.2); Secure Input yazmayı engellemez, yalnızca gözlemeyi | orta (12–15'te doğrulanmadı) | yerel ioreg/probe; https://www.hammerspoon.org/docs/hs.eventtap | F2: üçlü kapının 3. koşulu; nil → yazma |
| TCC grant'leri ve Keychain ACL kod imzasına (Team ID + id) bağlı; aynı id + yeni team = Accessibility "açık görünür, çalışmaz"; DTS önerisi yeni bundle id | yüksek | https://developer.apple.com/documentation/technotes/tn3127-inside-code-signing-requirements ; https://developer.apple.com/forums/thread/785384 | D1 (bundle id), D14 (Debug imza); F6 |
| Bu Mac'teki "Apple Development" sertifikası D3Z2N967NB ekibine ait; NG4TFJYB52 için yalnızca Developer ID Application var (bugün ölçüldü) | yüksek | `security find-identity -v -p codesigning` | D14: Debug imza kararı |
| CoreBluetooth RSSI 127 = "mevcut değil" sentinel'i; 27.2'de callback'lerin %9,4'ü 127 (tümü RxPrimaryPHY=1) | yüksek | MacOSX27.0.sdk CBCentralManager.h:300-301; yerel 63 s pasif tarama | F1: `>= 0` örnekler atılır |
| Apple cihazları pasif taramada ~1.5–3.6 s'de bir burst halinde geliyor; at-rest RSSI sd 2.4–6.8 dB | yüksek | yerel tarama (46 peripheral, 972 callback) | F4: pencere zaman tabanlı; varsayılan lockDelay 5 s yalnızca 1–2 örnek |
| MediaRemote now-playing sorguları 15.4'ten beri com.apple.* dışı istemcilere kapalı (27.2'de IsPlaying=false ölçüldü); SendCommand çalışıyor; `/usr/bin/osascript -l JavaScript` ile `MRNowPlayingRequest.localIsPlaying` 40 ms'de doğru sonuç (ölçüldü) | yüksek | https://github.com/ungive/mediaremote-adapter ; https://gist.github.com/SKaplanOfficial/f9f5bdd6455436203d0d318c078358de ; yerel probe | F6: IsPlaying → JXA sorgusu; başarısızsa pause-only |
| `pmset displaysleepnow` 26/27'de SkyLight `SLSDisplayManagerRequestDisplaysIdle` kullanıyor (ölçüldü: otool/nm); IORequestIdle yolu IOGraphics kaynağında x86_64-only; root gerekmez | yüksek / orta (AS semantiği) | https://github.com/apple-oss-distributions/PowerManagement (pmset.m:982-1005); https://github.com/apple-oss-distributions/IOGraphics | F3: `pmset displaysleepnow`, kilit doğrulandıktan 1.5–2 s sonra |
| `IOPMAssertionDeclareUserActivity` belgelenmiş tek uyandırma API'si; her saniye tekrar + harici ekran = assertion fırtınası | yüksek | IOPMLib.h:540-575 | F1: wakeTimer invalidate + sınırlı retry |
| `login.framework` 27.2'de hâlâ `_SACLockScreenImmediate` export ediyor; `CGSession -suspend` yok | yüksek | `xcrun dyld_info -exports` (yerel) | F3: dlsym + 2 s doğrulama + yedek |
| SMAppService 13.0+; `mainApp` "Open at Login" listesine, helper "Allow in the Background"a düşer; eski helper satırı kozmetik kalabilir (yalnızca `sfltool resetbtm`) | yüksek | SMAppService.h; https://mjtsai.com/blog/2022/10/27/venturas-open-at-login-vs-allow-in-the-background/ | D2, F6 |
| `UNUserNotificationCenter.current()` yalnızca imzalı .app bundle'ından çalışır; çıplak executable terminalden çalıştırılınca `bundleProxyForCurrentProcess is nil` ile çöker | yüksek | https://github.com/bitcoin-core/gui/issues/112 ; https://developer.apple.com/forums/thread/724249 | F6: geliştirme akışı `open build/.../BLEUnlock.app`; check.sh build-only kalır |
| macOS 26+ "Allow in the Menu Bar" allowlist'i; durum app'in kendi defaults'unda `NSStatusItem VisibleCC Item-0` (ölçüldü); #164'ün kök nedeni | yüksek | https://support.apple.com/guide/mac-help/change-menu-bar-settings-mchlad96d366/mac ; https://github.com/p0deje/Maccy/issues/1224 | F5: tek seferlik uyarı; autosaveName değiştirilmez |
| Xcode 27 min deployment 12.0; Swift 6 flip: nonisolated varsayılanla 11 hata, MainActor varsayılanla 3–5 hata; Swift 5 + MainActor + complete = 0 hata / 64 uyarı (ölçüldü) | yüksek | SDKSettings.json; yerel derlemeler | D8: Swift 6 şimdi değil; F6 uyarı kıskacı |
| Homebrew: fork mevcut cask'i devralamaz (notability + "fork cannot replace"); kişisel tap + vendor-prefix token | yüksek | https://docs.brew.sh/Package-Acceptance-Policy ; https://docs.brew.sh/Acceptable-Casks | D9, F7 |
| `/Library/Bluetooth` TCC korumalı, `com.apple.Bluetooth.plist`'te CoreBluetoothCache yok (27.2 ölçüldü); CoreBluetooth reklam adresi/IRK vermez; DTS: identifier "truly fixed" değil | yüksek | yerel ls/sqlite3/plutil; https://developer.apple.com/forums/thread/851067 | #95/#161 kapsam dışı; F5 localName önceliği |
| Apple Watch Nearby Info bayrakları (0x98 açık / 0x18 kilitli) topluluk belgesi; yerel ölçüm yalnızca type 0x10 varlığı ve action nibble 0x00/0x09 | düşük | https://github.com/ts1/BLEUnlock/issues/113 ; https://github.com/furiousMAC/continuity | Kapsam dışı; prototip ölçümü ayrı karar |
| Android/Wear OS RPA ~15 dk rotasyon; stok Android lock'ta reklamı kesiyor (Nearby Share) | yüksek | https://petsymposium.org/popets/2019/popets-2019-0057.pdf ; https://support.google.com/pixelphone/answer/2781895 | README "sınırlar"; #77/#49/#88/#112 |

## 5. Fazlar

### Faz 0 — Fork zemini (tamamlandı, 4 commit)

- 1c89f8d `chore(ci): remove hosted CI workflow` — `.github/workflows` silindi (FUNDING.yml kaldı).
- 4898edb `build(xcode): build with Xcode 27` — MACOSX_DEPLOYMENT_TARGET 10.13 → 12.0, kIOMainPortDefault, archive-only bump.
- db434d1 `chore(fork): point release links and update check to KaanErgun/BLEUnlock`.
- aed8e21 `chore(gate): add scripts/check.sh unsigned build gate` — ölçüldü: exit 0, 12 s, arm64.

Push edilmedi (D11). Tekrar planlanmaz.

### Faz 1 — Görünürlük, test iskeleti ve ucuz güvenlik düzeltmeleri

**Amaç.** Kilit/açma yolundaki her kararı loglanabilir, değişecek saf mantığı test edilebilir kılmak; 3–10 satırlık ölçülmüş düzeltmeleri ilk haftada almak; F2 cihaz testleri için kimlik kararlarını kapatmak. Davranış değişikliği yalnızca açıkça işaretli maddelerde.

**İşler.**
- [ ] **os.Logger ile tanılama** — ne: `import os`, dosya başına `Logger(subsystem: Bundle.main.bundleIdentifier ?? "jp.sone.BLEUnlock", category: "ble"|"lock"|"unlock"|"update")`; 37 `print(` çağrısı (BLE 17, AppDelegate 16, LEDeviceInfo 4) info/error'a; eklenen olaylar: `unlock_skipped reason=` (her guard), `unlock_attempt`, `password_typed`, `unlock_ok|unlock_still_locked`, `lock_requested|lock_verified`, `display_sleep|wake`, `system_sleep|wake`, `bluetooth_state`, `presence(reason,rssi)`, `wake_request`. Parola, cihaz adı, MAC, UUID loglanmaz (AGENTS.md §8). README "Tanılama": `log show --predicate 'subsystem == "jp.sone.BLEUnlock"' --last 1h --info`. / neden: #193/#160/#140 sınıfı raporlar veri taşımıyor; 26/27 kök nedeni yalnızca logla bulundu. / #36 #38 #193 #106 / S / düşük (review'da interpolasyon listesi kontrol edilir).
- [ ] **swiftc test koşucusu** — ne: `Tests/run.sh` her `Tests/<Ad>/main.swift`'i ilgili saf kaynaklarla `swiftc -o build/check/<Ad>` derleyip çalıştırır; `scripts/check.sh`'a build'den sonra tek satır; test dosyası bulunamazsa exit 1 (hollow-gate koruması). XCTest target yok (yeni target = onay; unsigned host sorunu). / neden: proje testsiz; F2–F4 regresyon ağı. / PR #186/#192/#183 deseni / S / düşük.
- [ ] **l10n parite gate** — ne: check.sh'a shell döngüsü: her `*.lproj/Localizable.strings` ve `AboutBox.strings` için `plutil -lint`; anahtar kümesi (`grep -o '^"[^"]*"' | sort`) == Base; Swift'teki `t("...")` literal kümesi == Base. Negatif test bir kez ölçülür. / neden: PR #178/#128/#181/#184 Base'e anahtar ekleyip 5–7 lproj'u unuttu; F5'te 12 lproj olacak. / #135 / S / yok.
- [ ] **Saf mantık çıkarımı (yalnızca değişecek fonksiyonlar)** — ne: `shouldAttemptUnlock(...) -> UnlockSkipReason?` (AppDelegate.swift:281-295 guard'ları), `chunksUTF16(_:per:20)` (:250-260), `isForeignUnlock(now:unlockedAt:window:10)` (:345), `acceptedRSSI(raw:error:) -> Int?` (BLE.swift:307/:374 — bu fazda yalnızca birebir kelepçe davranışı), `parseThreshold(_:) -> Int?` (:481). Kural: önce birebir taşı + eşdeğerlik testi, davranış değişikliği ayrı commit. Daha fazlası çıkarılmaz. / neden: F2/F4 bu kodu değiştirecek. / #182 hazırlık / S / düşük.
- [ ] **RSSI 127 / pozitif / hatalı okuma reddi** (davranış değişikliği) — ne: `acceptedRSSI` >= 0 ve `error != nil` örnekleri nil döner; BLE.swift:307, :374 ve tarama eşiği :336 bu filtreden geçer. 3 satır. / neden: ölçüldü %9,4; 0 dBm = anlık açma + 5 örnek ortalamayı 12–16 dB yukarı çeker. / #148 #52 #90 / S / yok.
- [ ] **Minimum RSSI diyaloğu** (davranış) — ne: `txt.stringValue = String(ble.thresholdRSSI)` (:474), OK'ta `parseThreshold` -100...-1 dışı reddedilir, eski değer korunur (:481-483). / #97 #76 #38 / S / yok.
- [ ] **wakeTimer sızıntısı** (davranış) — ne: :229'dan önce `wakeTimer?.invalidate()`; 1 s tekrar yerine 5 s aralık, en fazla 3 deneme; `onSystemSleep`, `lockNow`, `onUnlock`, `updatePresence(false)` ve wakeOnProximity kapatılınca iptal; `wakeDisplay()` IOReturn loglanır. / neden: Z7; harici ekranda sonsuz UserIsActive. / #149 #104 #147 #169 #121 / S / düşük.
- [ ] **Başlangıç sırası + typo** (davranış, küçük) — ne: `monitorDevice()` çağrısı (:684) prefs bloğundan (:687-707) sonraya; BLE.swift:441 `model && model` → `manufacture && model`. / #76 (kısmen), #150 / S / yok. Fikir: PR #186 (Eggwardhan) / shui462115 065a625.
- [ ] **README "Security model" ve "Diagnostics" bölümleri** — ne: yakınlık = adres sahipliği (spoof edilebilir, #90); açma = tuş vuruşu enjeksiyonu (#182 düzeltilene kadar bilinen yarış); şarjdaki Watch açar (#125); önerilen güvenli kurulum: Unlock RSSI = Disable veya "Wake without Unlocking" + Touch ID/Watch. ts1'in #90/#125'te iki kez söz verip yazmadığı bölüm. / #90 #125 #113 #182 / S / yok.
- [ ] **Belgeler** — ne: `To-Do.md` (tek yaşayan durum belgesi), `docs/dev-log.md` (Türkçe, kronolojik ölçüm günlüğü), proje `AGENTS.md`'ye kalıcı tuzaklar (activation policy hack'i, Keychain ACL–imza bağı, tag paritesi, appleDeviceNames üretilmiş dosya, UN için `open` ile başlatma). / S / yok.
- [ ] **Karar kapısı (kod yok)** — D1 bundle id, D2 target 13, D13 tag biçimi, D14 Debug imza kimliği F2 cihaz testlerinden ÖNCE karara bağlanır (uygulama F6). Gerekçe: TCC/Keychain grant'leri imzaya bağlı; aksi halde her cihaz testi iki kez yapılır. D14 için ara çözüm: ad-hoc Debug'da her build'de Accessibility yeniden verilir (bilinen maliyet, dev-log'a yazılır).

**Kabul kriterleri.** check.sh: build + ≥12 assert'li test koşusu + l10n parite, exit 0, < 60 s. `grep -c 'print(' BLEUnlock/*.swift` == 0. Parola/MAC/UUID loglanmıyor (grep kanıtı). Davranış değişikliği olan maddeler ayrı commit ve dev-log'da "önce/sonra" ölçümü ile.

**Doğrulama.**
- `./scripts/check.sh` → `tests: N passed`, `l10n: 8 locales, 38 keys`, `check: OK`, exit 0; bir assert ve bir .strings anahtarı kasten bozulunca exit ≠ 0 (bir kez ölçülüp dev-log'a).
- Cihaz (macOS 27.2): Device menüsü aç → `log show --predicate 'subsystem == "jp.sone.BLEUnlock"' --last 5m --info | grep -c -E 'bluetooth_state|presence'` ≥ 2; `... | grep -ci 'password='` == 0.
- Cihaz: Wake on Proximity açık ve ekran kapalıyken bir yakınlaşma için en fazla üç `wake_request` (ilk çağrı + 5 s + 5 s); yeni yakınlaşma yoksa üçüncü çağrıdan sonra yeni istek yok. `pmset -g assertions` ayrıca kaydedilir; assertion ömrünü macOS ekran uyku ayarı belirlediğinden sabit 60 s sonra sıfır olacağı varsayılmaz (yerel IOPMLib.h açıklaması).
- Cihaz: 60 s pasif tarama logunda `rssi>=0` örnek sayısı 0; Minimum RSSI diyaloğu boş OK → `defaults read jp.sone.BLEUnlock thresholdRSSI` değişmedi, liste dolu.

**Riskler ve geri alma.** Her madde ayrı commit, `git revert` ile geri alınır. Logger'da yanlışlıkla hassas veri: `%{private}` ve review.
**Bağımlılıklar.** Yok. **Tahmini süre.** 3–4 gün.

### Faz 2 — Parola yazma yolunu güvenli hale getirme

**Amaç.** #182 (sızıntı) ve macOS 26/27'de açmama (#193, #160, #140, #174) aynı fonksiyonda çözülür: `tryUnlockScreen`/`fakeKeyStrokes` tek in-flight deneme, her tuş olayından önce doğrulama, sınırlı retry yapan bir durum makinesine dönüşür. Açma yolunda engelleyici hiçbir şey kalmaz.

**İşler.**
- [ ] **Tek in-flight deneme + generation counter + cooldown** — ne: `unlockAttempt: (generation: Int, timer: Timer)?`; `updatePresence(:234)`, `onDisplayWake(:315)`, `onSystemWake(:329)` → `scheduleUnlockAttempt()`; bekleyen varsa yenisi açılmaz; `unlockedAt + 10 s` içinde ikinci yazma yok; `onUnlock` ve yeni `onLock` bekleyen timer'ı iptal eder (generation artar). Tüm AppDelegate Timer'ları `RunLoop.main` `.common` moduna (BLE.swift:198/260 ile tutarlı; menü açıkken/modal'da açlık). / neden: Z2; kapak açılışında üç timer ~1 s içinde iki kez yazıyor (hipotez, #182 ile tutarlı). / #182 #193 #174 / S / orta (kapı sırası yanlışsa hiç açmaz; F1 logları `unlock_skipped reason=` ile anında görünür).
- [ ] **Her chunk ve Return öncesi üçlü kapı** — ne: `fakeKeyStrokes` → `typePassword(_:) -> Bool`: her 20 birimlik chunk'tan ve Return'den hemen önce (a) `isScreenLocked()` (`as? Bool`; dict nil = bilinmiyor = YAZMA), (b) `kCGSSessionOnConsoleKey == 1`, (c) `kCGSSessionSecureInputPID` == loginwindow pid (veya `frontmostApplication` com.apple.loginwindow); üçü AND; herhangi biri düşerse kalan chunk'lar ve Return gönderilmez, `unlock_aborted reason=` loglanır. UniChar buffer `defer { deallocate() }` + sıfırlama (:256). (c) 12–15'te doğrulanmadı: anahtar yoksa yazma (fail-closed; bölüm 10). Referans: savemosca e2c5bc8, ittmchien 474015e. / #182 #141 #177 / S / düşük-orta.
- [ ] **Keychain ve modal'ları açma yolundan çıkarma** — ne: `fetchPassword(warn:true)` (:299) timer'dan çıkar; D5 (öneri b): parola `com.apple.screenIsLocked` anında (kullanıcı hâlâ oturumda) okunup bellekte tutulur, açılınca sıfırlanır; kilit bildirimi kaçtıysa fallback launch'ta okunan kopya. Açma yolunda `errorModal`/NSAlert asla çağrılmaz. `errSecInteractionNotAllowed`/`AuthFailed` launch'ta yakalanır → menüde "Parola yeniden girilmeli". Launch'taki varlık kontrolü `hasPassword()` (kSecReturnData'sız) ile (:722). / neden: senkron securityd IPC + görünmez prompt = sessiz ölüm; yeni imza ekibi ACL prompt'u (F6) bunu tetikler. / #193 #140 #106 #182 / S / orta (bellekte parola; D5).
- [ ] **macOS 14+ kilit ekranı dizisi** — ne: (1) kapılar + `CGPreflightPostEventAccess()`; (2) `isScreenLocked()` ise karakter üretmeyen reveal tuşu (sol/yukarı ok 0x7B/0x7E; Esc yalnızca `inScreensaver && locked`) → 0.8 s; (3) kapılar yeniden, yaz; (4) 2.5 s sonra hâlâ kilitliyse `Cmd+A, Delete`, tam 1 kez daha, sonra `unlock_failed attempts=2` + menüde uyarı. Return `kVK_Return 0x24` vs mevcut 0x34 A/B cihaz testi (bölüm 10). mohuwamg'ın alanı temizlemeden 7 kez retype döngüsü REDDEDİLDİ. / neden: Z3 (ölçülmüş kök neden). / #193 #160 #140 #174 #106 / M / orta (reveal tuşu sürüm farkı; retry 1 ile sınırlı → hesap kilitleme politikası riski düşük).
- [ ] **CGPreflightPostEventAccess + Fn hack'inin kaldırılması** — ne: `checkAccessibility` (:664-674) → preflight; false ise `CGRequestPostEventAccess()` + menüde kalıcı "Erişilebilirlik izni yok — Ayarları aç" (x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility); her açma denemesinden önce preflight (`unlock_skipped reason=noPostEventAccess`). Sahte Fn (vk 63) kalkar. / neden: Z8; launch'ta tek kontrol, login-item ile başlayan örnek asla yeniden sormaz; Fn kullanıcının fn eylemini tetikleyebilir. / #193 #140 #177 / S / düşük.
- [ ] **com.apple.screenIsLocked gözlemi** — ne: DistributedNotificationCenter'a `.deliverImmediately` ile ekle; `onLock`: bekleyen açma timer'ı iptal, `lockedAt` kaydet, `inScreensaver` güvenli reset. / #182 #137 / S / düşük.
- [ ] **D10 deneyi: `CGEvent.postToPid(loginwindow)`** — ne: cihaz testi; kabul ediyorsa `.cghidEventTap` yerine (sızıntı yapısal olarak imkânsız); etmiyorsa iptal, global tap'e "fallback" DEĞİL. / S / yok (deney).

**Kabul kriterleri.** #182 reprosu 10/10 sızıntısız; 27.2'de BLE açma 10 denemede ≥ 9 (ekran koruyucu kilidi dahil); açma yolunda senkron Keychain ve NSAlert yok (grep); tek in-flight (`password_typed` == 1 / döngü); yeni dizeler tüm lproj'larda.

**Doğrulama.**
- Test: `UnlockCoordinator` saf tip ≥ 6 assert (ikinci schedule no-op, unlock iptal eder, cooldown); `KeystrokePlan`: abort sonrası chunk yok, Return en son.
- Cihaz #182 reprosu (27.2): TextEdit boş belge önde, "Lock Screen Now", telefonla yaklaş ve 0.5 s içinde Touch ID ile aç; 10 tekrar → TextEdit'e karakter 0 (ekran görüntüsü dev-log'a); logda `unlock_aborted` ≥ 1.
- Cihaz açma (27.2): "Lock Screen Now" → telefonla yaklaş ×10 → ≥ 9 açılış ≤ 5 s; `log show --predicate 'process == "loginwindow"' --last 10m | grep -c 'Screen unlock succeeded using password'`; aynı test ekran koruyucu kilidiyle 5/5 (#160); `sysadminctl -screenLock status` = immediate doğrulanır.
- Cihaz kapak testi: kapağı kapat, telefonu uzaklaştır, telefonla dön, kapağı aç → `password_typed` == 1 (önce "before" ölçülür).
- Cihaz izin: `tccutil reset Accessibility jp.sone.BLEUnlock` → launch'ta sistem prompt'u; reddet → menüde uyarı, `unlock_skipped reason=noPostEventAccess`; ver → `unlock_attempt`.
- `grep -n 'fetchPassword\|errorModal' BLEUnlock/AppDelegate.swift` açma timer'ı içinde 0.

**Riskler ve geri alma.** Çekirdek yol; her madde ayrı commit; eski yol tek revert ile döner. Mümkünse bir macOS 14/15 makinede 5/5 regresyon; yoksa dev-log'a "14/15'te doğrulanmadı".
**Bağımlılıklar.** F1 (log + test koşucusu + saf çıkarım), D14 (Debug imza; ad-hoc ise her build'de Accessibility yeniden).
**Tahmini süre.** 1.5–2 hafta (cihaz matrisi dahil).

### Faz 3 — Kilit/uyku/uyandırma durum makinesi

**Amaç.** Manuel ve sistem kilitlerinin istenmeden açılmaması (#137/#52), kilidin doğrulanması, ekran kapatmanın harici ekranı öldürmemesi (#169/#147), konsol dışı oturumun asla yazmaması (#180); tek açık durum modeli {displayAsleep, screensaverRunning, locked, manualLock, onConsole}.

**İşler.**
- [ ] **Yapışkan manualLock** — ne: `onLock` sırasında BLEUnlock kilitlemediyse (`lockRequestAt` son 3 s içinde değil) `manualLock = true`; yalnızca gerçek açılışta (`onUnlock`) veya cihaz ≥ max(10 s, signalTimeout/2) uzak kaldıktan sonra temizlenir; :243'teki koşulsuz reset kalkar. HID sezgisi (ittmchien) yerine `lockRequestAt` kuralı (daha basit, daha güvenli). README semantiği yazılır. / #137 #52 #125 / S / orta ("BLE ile açmıyor" algısı; log reason=manualLock).
- [ ] **Kilit doğrulama + dlsym + yedek yol** — ne: `lockOrSaveScreen`: `SACLockScreenImmediate` `dlopen/dlsym` ile çözülür (sembol kaybolursa launch'ta ölmez); çağrıdan 2 s sonra `isScreenLocked()` doğrulaması; başarısızsa Ctrl-Cmd-Q CGEvent (PostEvent izni varsa), o da olmazsa ScreenSaverEngine (`openApplication(at:configuration:)`; :207 deprecated); `lock_result status=` loglanır; bildirim ve event script kilit DOĞRULANDIKTAN sonra (JahanHe 9d15ce0 fikri). / #160 #140 / S / düşük-orta. `otool -L` çıktısında login.framework strong link kalmaz.
- [ ] **Ekran kapatma yolu** — ne: "Turn Off Screen on Lock" yalnızca kilit doğrulandıktan 1.5–2 s sonra; mekanizma `Process("/usr/bin/pmset", ["displaysleepnow"])` (root gerekmez; 26/27'de SkyLight yolu); IOKit kodu pmset yoksa yedek; seçenek varsayılan kapalı, menüde harici ekran uyarısı; `sysadminctl -screenLock status` "immediate" değilse menüde uyarı (ekran kapatmak kilitlemez). / #169 #147 #121 #104 #84 / S / orta (harici DP ekran bu makinede yok → D12; yoksa "deneysel" etiketi).
- [ ] **Fast user switching** — ne: `NSWorkspace.sessionDidResignActive` → tarama dur, bağlantı iptal, CBCentralManager bırak, tüm kilit/açma askıda; `sessionDidBecomeActive` → manager yeniden, izlemeye dön. `kCGSSessionOnConsoleKey` zaten F2 kapısında. Radyonun diğer oturuma bırakılıp bırakılmadığı doğrulanacak (çelişen raporlar); FUS "düzeltmesi" iddia edilmez, yalnızca güvenlik. / #180 / S / düşük.
- [ ] **Küçük doğruluk düzeltmeleri (her biri ayrı commit)** — `inScreensaver` onUnlock'ta sıfırlanır; `String(data:)!` (:442) → optional; `storePassword` SecItemUpdate-önce-Add (:406-407; ACL kararı korunur); boş parola reddi; `runScript(reason)` LOCK_DISABLED kapısının dışına (:237-242; unlock-only kullanıcılar away/lost alır, #107) + kilitliyken away/lost script'i lock başına bir kez (PR #171 fikri, debounce yalnızca locked dalında); `updatePresence(presence:reason:rssi:)` ile karar anındaki ham RSSI script argümanı olur (#39). / #107 #39 #38 PR #171 / S / düşük (davranış: Lock RSSI = Disable iken script çalışır → README + changelog).

**Kabul kriterleri.** Ctrl-Cmd-Q sonrası telefon masadayken 30 s otomatik açılma yok (10/10); kilit her zaman doğrulanıyor (`lock_verified`); dlsym kaybında uygulama ayakta (yanlış sembol adı simülasyonu, status=fallback); konsol dışı oturumdan CGEvent yok; `nm -u`/`otool -L` çıktısında login.framework yok.

**Doğrulama.**
- Test: `LockState` geçiş tablosu ≥ 8 assert; `scriptArguments(reason:rssi:)`.
- Cihaz: Ctrl-Cmd-Q, telefon masada, fareyi oynat → 30 s kilitli (log `unlock_skipped reason=manualLock`); telefonu 3 dk uzaklaştır, getir → açılır.
- Cihaz: menüden kilitle → `lock_requested` → `lock_verified` ≤ 2 s; dahili ekran: kilit + ekran kapat → `pmset -g log | grep 'Display is turned' | tail -2` off→on sırası; telefon gelince açılıyor (10/10). Harici DP ekranlı Mac bulunursa #169 senaryosu 5/5 (D12).
- Cihaz FUS: ikinci yerel hesaba geç → A logunda `session_resigned` + `bluetooth_state=released`; B'de A'nın telefonu `unlock_attempt` üretmez; B'nin Device listesi doluyor mu (evet/hayır dev-log'a).
- Event script fixture: `event` → `echo "$(date +%T) $1 $2" >> /tmp/ble-events.log`; Lock RSSI Disable + uzaklaş → `away` satırı; kilitliyken opsiyon açık → tek `away`; pasif modda unlock → RSSI ≥ Unlock RSSI.

**Riskler ve geri alma.** manualLock fazla yapışkansa README + log açıklar; Ctrl-Cmd-Q yedeği kullanıcı kısayoluna bağlı (yalnızca yedek). Her madde revert edilebilir.
**Bağımlılıklar.** F2 (`onLock`, `scheduleUnlockAttempt`). **Tahmini süre.** 1 hafta.

### Faz 4 — BLE yanlış pozitifleri ve kurtarma

**Amaç.** Tek bir gürültülü örneğin parola yazdırmasını imkânsız kılmak; sinyal boşluğu ile uzaklaşmayı ayırmak; Bluetooth güç/reset ve bağlantı kopmalarından otomatik toparlanmak.

**İşler.**
- [ ] **Zaman sınırlı çok-örnekli açma onayı (ProximityEngine)** — ne: ~20 satırlık saf `struct ProximityEngine` (enjekte edilen `now`): "close" için son 3 s içinde ≥ 2 ardışık ham örnek ≥ unlockRSSI (aktif modda onay sırasında 0.4 s burst `readRSSI`; pasif modda pencere 10 s); `latestRSSIs` lost/poweredOff/startMonitor/systemSleep'te temizlenir, unlock'ta ARTIK temizlenmez (:241). PR #183/#186'nın hiç temizlenmeyen ortalama penceresi (uyku sonrası bayat güçlü örneklerle yanlış açma) ve #189'un 890 satırlık scheduler'ı alınmaz. D4: ek gecikme (~0.5–3 s) kabul mü. / #148 #41 #52 #137 #90 / M / orta (pasif modda reklam aralığı > pencere ise gecikme; log `presence(reason,samples)`).
- [ ] **Boşluk ≠ uzaklık** — ne: proximityTimer tetiklenirken `now - lastSampleAt > proximityTimeout*0.8` ise "away" demez, timer'ı yeniden kurar; sessizlik yalnızca signalTimeout ile "lost". / neden: Z11; telefon aramada/cepte reklam seyrekleşiyor (#145). / #145 #85 #41 #148 #108 / S / düşük (away en kötü signalTimeout kadar gecikir).
- [ ] **CBManagerState tamamı + kopma kurtarma + watchdog** — ne: `.resetting/.poweredOff` → monitoredPeripheral=nil, tüm timer'lar iptal, presence=false (delegate'e bildir); `.unauthorized/.unsupported` → menüde yerelleştirilmiş uyarı + Bluetooth gizlilik paneli linki (`CBManager.authorization` launch'ta da okunur); `.poweredOn` → her zaman stopScan+scan + `retrievePeripherals(withIdentifiers:)` + connect; `didDisconnectPeripheral`/`didFailToConnect` eklenir → aktif mod temizlenir, hemen rescan; :283-285 hack'i `state == .connected` guard'ı alır; 30 s scan watchdog: `isScanning` true ama 60 s didDiscover yoksa stop+rescan (wuzhibin93 edfdd97); macOS 14+'ta `CBConnectPeripheralOptionEnableAutoReconnect` (`#available`). `kCBAdvData*` string anahtarlar (:324, :339) → `CBAdvertisementData*` sabitleri. / #76 #38 #165 #163 #193 #88 / M / orta (poweredOn'da koşulsuz rescan aktif modla çakışabilir; log `bluetooth_state`).
- [ ] **Activation policy hack'i A/B** — ne: `.regular/.accessory` geçişi (:327, :339) yerine izleme boyunca `ProcessInfo.processInfo.beginActivity(options: .userInitiatedAllowingIdleSystemSleep, reason:)`; 5 uyku/uyanma döngüsünde tarama sürüyorsa hack silinir, sürmüyorsa kalır ve dev-log'a neden yazılır. / #99 #144 / S / orta (yanlış kaldırılırsa uyanma sonrası tarama ölür → A/B şart).
- [ ] **Pasif mod varsayılanı (D6)** — ne: yeni kurulumda `passiveMode = true`; aktif mod opsiyonel; mevcut kullanıcı ayarına dokunulmaz; README. / #108 #145 #96 / S / düşük.

**Kabul kriterleri.** ProximityEngine ≥ 10 senaryo assert'i; telefon 5 m'de 1 saat: 0 yanlış açma; 10 dk AirPods araması: 0 kilit; Bluetooth kapat/aç ve `sudo pkill bluetoothd` sonrası toparlanma ≤ 30 s; tüm CBManagerState değerleri loglanıyor, .unauthorized kullanıcıya görünüyor.

**Doğrulama.**
- Test: enjekte saatle 10 senaryo (izole spike açmaz, 2 ardışık açar, uyku sonrası bayat pencere açmaz, boşluk resetler, 127 atılır); `CentralStatePolicy.reaction(to:activeMode:)` tablosu.
- Cihaz: telefon 5 m'de 1 saat → `password_typed` == 0; yaklaşınca açma gecikmesi medyan ≤ 3 s (log zaman damgası farkı); telefon masada 10 dk AirPods ile arama → kilit 0 (#145 reprosu önce ölçülür).
- Cihaz: Bluetooth kapat/aç → `bluetooth_state=poweredOff` → `poweredOn(rescan)` → presence true ≤ 10 s; `sudo pkill bluetoothd` sonrası 30 s içinde presence geri; `tccutil reset Bluetooth jp.sone.BLEUnlock` + reddet → menüde uyarı.
- Cihaz A/B: `pmset sleepnow`, 60 s sonra uyandır ×5 → her birinde 30 s içinde didDiscover logu; Dock'ta ikon görünmüyor (ekran görüntüsü).

**Riskler ve geri alma.** Açma gecikmesi algısı (D4, README'de "upstream 1.8.1'in hızlı açma kararı bilinçli olarak değişti"); her madde revert edilebilir.
**Bağımlılıklar.** F1 (acceptedRSSI, test koşucusu). **Tahmini süre.** 1 hafta.

### Faz 5 — Topluluk hızlı kazanımları

**Amaç.** Hazır çevirileri, cihaz listesi bulunabilirliğini ve "X koşulunda kilitleme" ailesini düşük riskle değere çevirmek; hiçbir madde F2–F4 kapı mantığına yeni yol eklemez (yalnızca mevcut guard'lara tek bayrak).

**İşler.**
- [ ] **Çeviri toplu alımı** — ne: fr (PR #172, `run_event_script_while_locked` hayalet anahtarı silinerek), he+ro (PR #146, 88130f2 cherry-pick), nb (PR #170 + 5 kalan nb düzeltmesi), zh-Hans (PR #143; `分钟` korunur, `钥匙串访问`→`钥匙串`), sk (#135 eki; AboutBox İngilizce fallback); pbxproj knownRegions + iki variant group tek seferde; tr düzeltmeleri (sleep_display "Kilitlenince ekranı kapat", wake_on_proximity "Yaklaşınca uyandır", "Pasif Mod", "Devre dışı", "Tamam"); README Credits. Sonuç: 12 lproj. / PR #172 #146 #170 #143, #135 / S / düşük (ana dil onayı yok; README'de belirtilir).
- [ ] **Çoğul ve dize hijyeni** — ne: `"2 " + t("seconds")` (AppDelegate.swift:603-618) → `DateComponentsFormatter` (seconds/minute/minutes anahtarları silinir → 35 anahtar); `InfoPlist.strings` ile `NSBluetoothAlwaysUsageDescription` tüm lproj'larda; hardcoded İngilizce kalkar: `" (Active)"` (:122), 3 Keychain modal'ı (:410, :435, :439); check.sh'a grep guard. / #135 #81 ("Wake/Unlock RSSI" etiketi 12 lproj) / S / düşük.
- [ ] **apple-device-names üretici** — ne: PR #185 (`f`→`filename`) + eksik `UTTypeDescription` guard'ı (bugün KeyError ile duruyor, ölçüldü) + sıralı çıktı; `python3 -I ./apple-device-names` ile `appleDeviceNames.swift` yeniden üretilir (bugün 163 giriş; guard sonrası ~250+ beklenir, kesin sayı üretimde ölçülür). Elle düzenleme yok. / PR #185 #173 #150 / S / yok.
- [ ] **Cihaz listesi** — ne: `newDevice` RSSI sıralı insert, yalnızca `menuWillOpen`'da yeniden sıralama (açık menüde satır zıplamasın); `CBAdvertisementDataLocalNameKey` saklanır ve modelden önce gösterilir ("Ad (Model)"); ölü plist/SQLite okuyucuları nil-toleranslı best-effort (read-only open, bound parameter, finalize); MAC gösterimi README'den "özellik" olarak çıkar. / #173 #150 #82 #161 #163 #109 / S-M / düşük.
- [ ] **Rename Device (PR #181 hunk'ı)** — ne: `git apply --exclude=CLAUDE.md`; UUID anahtarlı `customDeviceNames`, `updateMonitorMenuTitle()`; 3 anahtar 12 lproj'a; Co-Authored-By trailer'ı alınmaz, commit gövdesinde `Based on upstream PR #181 by ATLMCW`. / #173 / S / düşük.
- [ ] **Simge gizleme + Tahoe teşhisi** — ne: `statusItem.behavior = .removalAllowed`; "Hide Menu Bar Icon" menü öğesi (NSAlert: "göstermek için BLEUnlock'u yeniden açın") → `isVisible = false`; `applicationShouldHandleReopen` → `isVisible = true; return false`; özel pref yok, `applicationDidBecomeActive` hook'u yok (PR #178'in hatası). #164: launch'ta `NSStatusItem VisibleCC Item-0 == false` ise tek seferlik uyarı + Sistem Ayarları > Menü Çubuğu (URL doğrulanacak). / #144 #164 #163 PR #178 / S / düşük.
- [ ] **pauseReasons + Pause Locking + URL şeması** — ne: `var pauseReasons: Set<String>` (persist edilmez; fail-safe); lock dalı (:237) ve `scheduleUnlockAttempt` guard'ı tek yerden bakar; menü "Pause Locking" (15 dk / 1 sa / devam edene kadar) + durum satırı + soluk ikon; `lockNow` her zaman çalışır; `CFBundleURLTypes` `bleunlock://lock|pause?minutes=N|resume` (kAEGetURL; asla unlock). README "Automation": Shortcuts ile saat/Wi-Fi/şarj tarifleri, launchd örneği. / #100 #55 #130 #129 #157 #139 #142 #155 #86 #191 / S / düşük ("bilinmeyen durum = duraklat" asla).

**Kabul kriterleri.** check.sh: `l10n: 12 locales, 35 keys each` + hardcoded grep 0; `open bleunlock://lock` kilitler, `open bleunlock://unlock` → `url_ignored`; cihaz listesi önce/sonra ekran görüntüleri dev-log'da; `grep -c 'pauseReasons' BLEUnlock/AppDelegate.swift` 2 karar noktasında.

**Doğrulama.**
- `plutil -lint BLEUnlock/*.lproj/*.strings` hepsi OK; dil sk iken "Delay to Lock" alt menüsü "2 sekundy / 5 sekúnd" (ekran görüntüsü adı dev-log'a); Türkçe sistemde Bluetooth izin diyaloğu Türkçe.
- `python3 -I ./apple-device-names > /tmp/x.swift && diff` commit'tekiyle aynı; `grep -c '"iPhone17' BLEUnlock/appleDeviceNames.swift` > 0.
- Cihaz: Device menüsü en güçlü sinyal en üstte; yeniden adlandır → relaunch sonrası `defaults read jp.sone.BLEUnlock customDeviceNames` kalıcı.
- Cihaz: gizle → `open -a BLEUnlock` → simge geri; Menü Çubuğu ayarında kapat → relaunch'ta uyarı.
- Cihaz: `open 'bleunlock://pause?minutes=1'` → menü "Paused (1 min)"; telefonu uzaklaştır → kilit yok (`lock_skipped reason=paused`); 60 s sonra `pause_expired`; "Lock Screen Now" pause sırasında kilitler.

**Riskler ve geri alma.** Her öğe ayrı commit; PR hunk'ları yeniden yazıldığı için upstream'den bağımsız revert.
**Bağımlılıklar.** F1 (l10n gate), F2 (`scheduleUnlockAttempt` guard noktası). **Tahmini süre.** 1 hafta.

### Faz 6 — Kimlik ve modernizasyon

**Amaç.** Kaan'ın ekibiyle imzalanabilir proje, kararlaştırılmış bundle id, deployment target 13 ile Launcher'ın silinmesi, deprecated/özel API bağımlılıklarının ilk sürüm için şipşak hale gelmesi. Kullanıcı bir kez göç eder.

**İşler.**
- [ ] **DEVELOPMENT_TEAM → NG4TFJYB52** — ne: 4 kopya (389, 413, 556, 587) silinir, proje seviyesinde tek ayar; CODE_SIGN_STYLE Manual, Release "Developer ID Application", hardened runtime kalır; check.sh grep guard: pbxproj/release içinde `42LGPQYC7M|takeshi.sone` → kırmızı. / Z22 / S / düşük.
- [ ] **Bundle id (D1) + tek seferlik göç** — ne: PRODUCT_BUNDLE_IDENTIFIER (565, 596; Launcher'ınkiler silinir) → yeni id; `applicationDidFinishLaunching`'e ~8 satır: `prefsMigrated` yoksa `UserDefaults(suiteName: "jp.sone.BLEUnlock")`'tan 14 anahtar kopyalanır; `runScript` eski `~/Library/Application Scripts/jp.sone.BLEUnlock/event` yolunu fallback okur (2 satır); Keychain için kod yok (yeni service → mevcut askPassword akışı); Logger subsystem yeni id. / #182 (Keychain prompt penceresi) #156 / M / orta (tüm izinler yeniden; README göç notu).
- [ ] **Deployment target 13.0 (D2) + SMAppService.mainApp + Launcher silme** — ne: pbxproj 481/538 → 13.0; `toggleLaunchAtLogin` → `try SMAppService.mainApp.register()/unregister()`, hata `(error as NSError).code` kSMError sabitleriyle (SMAppServiceErrorDomain yalnızca 15+); menü işareti `status`'tan (`.enabled || .requiresApproval`), `.requiresApproval` → `openSystemSettingsLoginItems()`; tek seferlik göç: `launchAtLogin` true ise `SMLoginItemSetEnabled("jp.sone.BLEUnlock.Launcher", false)` + `try? SMAppService.loginItem(identifier:).unregister()` sonra `mainApp.register()`; SM çağrıları ana thread dışında; kayıt yalnızca menü tıklamasında. Launcher/ dizini, Launcher target'ı, CopyFiles fazı (pbxproj:30-39), Launcher.entitlements, release:67 silinir (tracked silme → onay). check.sh'a README minimum macOS == MACOSX_DEPLOYMENT_TARGET grep'i. / #156 / M / orta (ad-hoc'ta mainApp davranışı doğrulanacak; eski "Allow in the Background" satırı kozmetik kalabilir → README `sfltool resetbtm`).
- [ ] **NSUserNotification → UNUserNotificationCenter** — ne: iki üretici (lock :140-152, update checkUpdate.swift:43-48) sabit identifier'larla; lock 1 s `UNTimeIntervalNotificationTrigger`; :222-224 → `removeDeliveredNotifications(withIdentifiers:)`; delegate didFinishLaunching'de; `willPresent` → `[.banner, .list]`; `didReceive` yalnızca "update" için releases URL; yetki ilk cihaz seçiminde, `authorizationStatus == .authorized` ile kapılı; Info.plist `NSUserNotificationAlertStyle` silinir. Tuzak: imzasız binary terminalden → çöker; geliştirme `open` ile; check.sh build-only kalır. / Z18 #164 / M / orta (prompt'un .accessory app'te görünürlüğü doğrulanacak).
- [ ] **checkUpdate düzeltmeleri** — ne: `lastUpdateCheck` her tamamlanan istekte (404 dahil); `tag.compare(version, options: .numeric) == .orderedDescending` + opsiyonel "v" soyma; completion main queue'ya; onUnlock'taki 2 s tetik (:353-355) kaldırılır (açılma zamanını üçüncü tarafa sızdırıyor); `checkForUpdates` defaults ile kapatılabilir; `isNewer` saf fonksiyon + test. AGENTS.md parite kuralı (D13). / Z17 / S / yok.
- [ ] **MediaRemote (D7)** — ne: IsPlaying gate'i (:182-188) → `/usr/bin/osascript -l JavaScript` ile gömülü 15 satır JXA (`MRNowPlayingRequest.localIsPlaying`; Process kalıbı :170-177; 2 s timeout, async); true → Pause + wasPlaying; false → hiçbir şey; sorgu başarısız → yalnızca Pause, asla kör Play; `MediaRemote.h`'tan IsPlaying bildirimi kalkar; SendCommand kalır. Per-app AppleScript, media-key toggle, perl adapter alınmaz. / #151 #168 #174 / S-M / orta (Apple osascript yolunu da kapatabilir → pause-only; gerçek oynatıcılarda doğrulanacak).
- [ ] **Küçük modernizasyon** — ne: `@NSApplicationMain` → `@main`; `com.apple.security.automation.apple-events` entitlement'ı kaldırılır (AppleScript 2020'de silinmiş; kilit/screensaver/pause cihaz testi sonrası); deprecated uyarı sayısı check.sh çıktısında ölçülür, hedef 0. / S / düşük.
- [ ] **Swift eşzamanlılık kıskacı** — ne: SWIFT_VERSION 5.0 kalır; BLEUnlock target'ına `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, `SWIFT_APPROACHABLE_CONCURRENCY = YES`, `SWIFT_STRICT_CONCURRENCY = complete` (ölçüldü: 0 hata / 64 uyarı); uyarı sayısı dev-log'a, her fazda artmamalı. Swift 6 geçişi yapılmaz (D8). / S / yok.

**Kabul kriterleri.** `xcodebuild -showBuildSettings -target BLEUnlock -configuration Release | grep -E 'DEVELOPMENT_TEAM|CODE_SIGN_IDENTITY'` → NG4TFJYB52 / Developer ID Application; `grep -c 42LGPQYC7M BLEUnlock.xcodeproj/project.pbxproj release` → 0; `ls Launcher` → yok; deprecated uyarı 0; upstream 1.12.2 kurulu hesapta göç: `defaults read <yeni id> device` dolu, parola yeniden soruluyor, Erişilebilirlik temiz prompt.

**Doğrulama.**
- Cihaz: "Launch at Login" aç → `sudo sfltool dumpbtm | grep -A8 BLEUnlock` mainApp kaydı; oturumu kapat/aç → `pgrep -c BLEUnlock` == 1; eski `launchctl print gui/$UID/jp.sone.BLEUnlock.Launcher` → bulunamıyor (doğrulanacak).
- Cihaz: kilit bildirimi kilit ekranında banner (Show previews: Always, ekran görüntüsü); update bildirimine tıkla → releases; kilit bildirimine tıkla → hiçbir şey.
- Cihaz: Music çalarken kilitle → durur; aç → devam (`pause_query_result=true`, `pause_sent`, `play_sent`); hiçbir şey çalmazken kilitle → `play_sent` yok; Spotify/Safari tablosu dev-log'a.
- `log stream --predicate 'process == "BLEUnlock"'` ile 3 açma döngüsünde api.github.com isteği 0; test: `isNewer("1.13.0","1.12.2")`, `("v1.13.0","1.13.0")==false`, `("1.12.2","1.13.0")==false`.
- `codesign -d --entitlements - build/.../BLEUnlock.app | grep -c apple-events` → 0; Lock Screen Now, screensaver kilidi, pause çalışıyor.

**Riskler ve geri alma.** Kamuya açık kimlik değişikliği; göç kodu hatası ayarları sıfırlar (unit test ile korunur); ilk notarization ekip anlaşmaları (bölüm 10). Launcher silme tek onay paketi (D15).
**Bağımlılıklar.** D1, D2, D7, D13 kararları; F2 (Keychain yolu). **Tahmini süre.** 1 hafta + 2 cihaz test günü.

### Faz 7 — Dağıtım, güvenlik duruşu ve ilk sürüm

**Amaç.** Notarize edilmiş 1.13.0, kişisel Homebrew tap, güvenlik modelini dürüstçe anlatan ve fork'u işaret eden README; tüm push/notarize/release adımları onaylı.

**İşler.**
- [ ] **Sürüm tek kaynak** — ne: `MARKETING_VERSION = 1.13.0` ve `CURRENT_PROJECT_VERSION` proje seviyesinde; Info.plist `$(MARKETING_VERSION)/$(CURRENT_PROJECT_VERSION)`; PlistBuddy bump fazı (pbxproj:310) silinir. Kural: sürüm bump ayrı commit; tag == CFBundleShortVersionString (D13). / S / yok.
- [ ] **Lock-only modu + yazılı açma uyarısı (D3)** — ne: Unlock RSSI = Disable + "Wake without Unlocking" "Lock only" olarak paketlenir: parola Keychain'den silinir, Erişilebilirlik gerekmez, Watch/Touch ID açar; yazılı açmayı ilk etkinleştirirken NSAlert ("Parola tuş olayı olarak yazılır; BLE adresi klonlanabilir; kaybolan Watch açar"); D3: yeni kurulumda varsayılan lock-only mu. / #90 #125 #113 #182 / S / düşük.
- [ ] **release betiği** — ne: USERNAME/TEAM/$PASSWORD yok; bir kez `xcrun notarytool store-credentials bleunlock-notary` (Kaan); archive → export (ExportOptions teamID) → `ditto -c -k --keepParent` → `notarytool submit --keychain-profile bleunlock-notary --wait` (tek dış gönderim) → `stapler staple` → gate: `codesign --verify --deep --strict`, `spctl -a -vv -t exec` "source=Notarized Developer ID", `stapler validate` → `build/Release/BLEUnlock-<ver>.zip`; `--no-publish` bayrağı; `gh release create` yalnızca onayla; cask sha256/version'ı günceller. / Z22 / M / düşük (ilk notarization sözleşme/sertifika hataları beklenir).
- [ ] **README yeniden yazımı** — ne: kurulum (`brew install --cask kaanergun/tap/kaanergun-bleunlock` + zip + Gatekeeper), gereksinim 13.0, System Settings yolları (13+), "Security model" (F1'den genişletilir), "Diagnostics", "Uninstall" (prefs plist, Keychain öğesi, Application Scripts, login item, TCC), "Where is the UI" + menü ekran görüntüsü, Tahoe "Allow in the Menu Bar", RSSI semantiği + varsayılanlar (-60/-80/5 s/60 s/-70; menü = ortalama, liste = ham), Passive Mode önerisi (AirPods), Android/RPA sınırı, tek konsol oturumu, event script sözleşmesi (2. argüman, chmod +x, Lock Screen Now olay üretmez) + ntfy.sh örneği (LINE Notify 2025-03-31'de kapandı), "Automation" (URL şeması/Shortcuts), göç notu (yeni id: parola/izinler yeniden); ts1 rozet/funding kaldırılır (`.github/FUNDING.yml` silme → onay), Credits + MIT telif kalır + fork satırı (Info.plist, AboutBox). README.ja.md: D15. / 29 belge-issue'su (bölüm 6) / M / yok.
- [ ] **Homebrew tap (D9)** — ne: `github.com/KaanErgun/homebrew-tap` (git init/remote/push onay); `Casks/kaanergun-bleunlock.rb`: url releases/download/#{version}/BLEUnlock-#{version}.zip, `depends_on macos: ">= :ventura"`, `app "BLEUnlock.app"`, `conflicts_with cask: "bleunlock"`, `uninstall quit: "<yeni id>"`, zap yeni id yolları; `brew tap-new`'un workflow'ları silinir. / #27 / S / düşük.
- [ ] **1.13.0** — ne: version bump commit; `git tag -a v1.13.0` (D13); `./release --no-publish`; Kaan onayıyla push (4 Faz 0 commit'i + F1–F7) ve `gh release create`; fork'ta Issues açılması (D11). / S / düşük.

**Kabul kriterleri.** `spctl -a -vv` "Notarized Developer ID" + `stapler validate` çıktısı dev-log'da; `brew audit --cask --online --strict kaanergun/tap/kaanergun-bleunlock` exit 0; `brew install` → /Applications/BLEUnlock.app, TeamIdentifier NG4TFJYB52; temiz hesapta ilk çalıştırma izin akışı ekran görüntüleri; `grep -c 'github.com/ts1' README.md` yalnızca Credits/License satırları; `git status` archive sonrası temiz; uygulama kendi sürümünde "update available" demiyor.

**Doğrulama.** `curl -s https://api.github.com/repos/KaanErgun/BLEUnlock/releases/latest | jq -r .tag_name` → 1.13.0; `brew livecheck --debug kaanergun/tap/kaanergun-bleunlock` → 1.13.0; upstream `bleunlock` kuruluyken conflicts mesajı; Lock only seçilince `security find-generic-password -s <id> -a $USER` exit 44.

**Riskler ve geri alma.** Dış görünür adımlar (push, notarize, release, tap) geri alınamaz → her biri ayrı onay. Yanlış tag biçimi sonsuz "update available" üretir → F6 numeric compare ön koşul.
**Bağımlılıklar.** F6 tamam; D3, D9, D11, D13, D15. **Tahmini süre.** 3–5 gün + onay bekleme.

## 6. Upstream issue ve PR eşlemesi

### 6a. Açık issue'lar (77)

| # | Kısa başlık | Tür | Karar | Faz | Gerekçe |
|---|---|---|---|---|---|
| 193 | macOS 27.0'da açmıyor | compat | düzelt | F2 | RSSI iyi, ilk tuş olayı yutuluyor; reveal + preflight + ≤1 retry |
| 191 | Yalnızca pilde otomatik kilit | feature | değerlendir | F5 | pauseReasons'a "battery" sebebi; PR #192 hunk'ı talep oluşursa; 0 reaksiyon |
| 182 | Parola ön plandaki uygulamaya yazılıyor | security | düzelt | F2 | tek in-flight + her chunk/Return öncesi üçlü kapı + Keychain açma yolundan çıkar |
| 180 | FUS'ta ikinci kullanıcı taramıyor | bug | düzelt (kısmi) | F3 | konsol dışı oturum askıya alınır; radyo serbest kalır mı doğrulanacak; README sınırı |
| 177 | Excel klavye girişi bozuluyor | bug | bilgi gerekli | — | tek rapor, log yok; F2 (Fn hack, Esc disiplini) olası tetikleri kaldırır |
| 174 | Tahoe: pause çalışmıyor + açma başarısız | compat | düzelt | F6 / F2 | pause = duplicate→#151; açma = #193 sınıfı |
| 173 | Ofiste cihazımı bulamıyorum | feature | düzelt | F5 | RSSI sıralama + localName + rename + güncel model tablosu |
| 169 | Ekran bir daha uyanmıyor (mini + DP) | bug | düzelt | F1 + F3 | wakeTimer sızıntısı; kilit doğrulandıktan sonra pmset displaysleepnow; donanım D12 |
| 168 | Medya durmuyor | bug | duplicate→#151 | F6 | aynı kök neden |
| 166 | Teşekkür (ntfy kullanımı) | noise | kapat | F7 | README'ye ntfy örneği; bundle id göçünde script yolu fallback |
| 165 | Cihaz eklenemiyor | bug | bilgi gerekli | F4 | .unauthorized görünür olur, threshold ipucu; menü çubuğu için #164 |
| 164 | Tahoe'da ikon yok | compat | düzelt (teşhis) | F5 | kök neden OS "Allow in the Menu Bar"; VisibleCC uyarısı + README |
| 163 | Device seçeneği görünmüyor | compat | duplicate→#164 | F5 | aynı semptom |
| 162 | "Lock phone" | noise | kapat | — | boş issue |
| 161 | MAC adresi göster | feature | yapılmayacak | — | CoreBluetooth adres vermez, /Library/Bluetooth TCC; localName F5; README |
| 160 | Sequoia: ekran koruyucu kilidi açılmıyor | bug | düzelt | F2 | reveal + doğrula + retry; screensaver aşamasında Esc; cihaz testi 5/5 |
| 157 | Zaman aralığına göre aç/kapat | feature | duplicate→#129 | F5 | pause + URL şeması + Shortcuts |
| 156 | Yeniden başlatınca açılmıyor | bug | düzelt | F6 | SMAppService.mainApp, checkmark status'tan |
| 155 | Wi-Fi'ye göre farklı eşik | feature | yapılmayacak | — | SSID Location izni ister; pause/URL + Shortcuts; 2.4 GHz notu README |
| 153 | Sleep RSSI | feature | yapılmayacak | — | PR #154 kilidi atlıyor; 0 reaksiyon |
| 152 | Intel Sequoia'da hemen kapanıyor | bug | bilgi gerekli | — | kanıt yok; Dock→accessory + overflow hipotezi; README sorun giderme |
| 151 | Müzik kontrolü çalışmıyor (15.4) | compat | düzelt | F6 | JXA sorgu + SendCommand (D7) |
| 150 | Adlar bir süre sonra kayboluyor | bug | düzelt | F5 | displayName önceliği + localName |
| 149 | Uykuyu engelliyor | bug | düzelt | F1 | wakeTimer invalidate + sınırlı retry |
| 148 | Sık kilitle/aç | bug | düzelt | F1 + F4 | 127 reddi + zaman sınırlı onay + boşluk≠uzaklık |
| 147 | M4 mini ekran yanıp sönüyor | bug | düzelt (muhtemel) | F1 + F3 | wakeTimer + gecikmeli displaysleepnow; D12 |
| 145 | Aramada bağlantı kopuyor | bug | düzelt | F4 | boşluk≠uzaklık; pasif varsayılan (D6) |
| 144 | İkonu gizle | feature | düzelt | F5 | .removalAllowed + reopen; 26+ OS ayarı README |
| 142 | SSID'ye göre aç/kapat | feature | duplicate→#86 | F5 | pause/URL; PR #184 sonra |
| 141 | Site-specific browser'lar kapanıyor | bug | bilgi gerekli | — | log yok; F2 sızıntı düzeltmesi tek etkileşim yolunu kapatır |
| 140 | Sequoia uyumluluk (şemsiye) | compat | kapat (→#193/#160/#169) | F2 | alt maddeler ayrı issue'larda |
| 139 | Çalışma saatleri | feature | duplicate→#129 | F5 | pause |
| 137 | Manuel kilit kendiliğinden açılıyor | security | düzelt | F3 | yapışkan manualLock |
| 136 | "K" | noise | kapat | — | boş |
| 135 | Slovakça çeviri | translation | düzelt | F5 | sk.lproj + DateComponentsFormatter (çoğullar) |
| 131 | HelloGitHub rozeti | noise | kapat | — | pazarlama |
| 130 | Lock Screen Now kısayolu | feature | düzelt | F5 | bleunlock://lock + Shortcuts |
| 129 | Zamana göre aç/kapat | feature | değerlendir | F5 | pause mekanizması + Shortcuts; yerleşik takvim UI yok |
| 125 | Watch ile güvenlik açığı mı? | security | düzelt (belge + varsayılan) | F1 + F7 | güvenlik modeli; lock-only (D3); Watch bilek bayrağı yeni karar |
| 123 | Çoklu cihaz AND | feature | [Yeni kapsam](#menuden-sonra) | — | Grup üyelerinin tümü yakın olmalı |
| 121 | Ekran uyanmıyor | bug | düzelt | F1 + F3 | wakeTimer; README Wake on Proximity şartı |
| 117 | Audio loop | bug | kapat | — | tek rapor, kanıt yok; pasif mod önerisi |
| 113 | Watch bilekte/açıkken aç | feature | değerlendir (sonra) | — | format ölçülmedi (yerel 0x00/0x09); prototip ayrı karar; lock-only ara çözüm |
| 112 | Galaxy Watch listede yok | compat | yapılmayacak | F7 | Wear OS RPA; README |
| 110 | MAC güncelleme sorunu (Watch kaybı) | bug | değerlendir (belge) | F5 / F7 | aynı Apple ID / eşleştirme README; "kimlik kaybı" menü ipucu |
| 109 | Sonoma'da çalışmıyor (ad/MAC) | compat | düzelt | F5 | ad öncelik hatası düzeltilir; MAC yapılmayacak |
| 108 | AirPods arama sesi yok | bug | kapat | F7 | pasif modla çözülmüş (80 arama); README |
| 107 | Unlock-only + script | feature | düzelt | F3 | runScript LOCK_DISABLED kapısının dışına |
| 106 | M1 Air açmıyor | bug | kapat (stale) | F2 | tanılama + preflight ile sınıf kapanır; reporter gitti |
| 104 | Ekran kapanmıyor / uyumuyor | bug | düzelt | F1 | wakeTimer sızıntısı |
| 102 | Sabit cihaz seçimi (zh) | question | duplicate→#95 | F7 | README (zh-Hant sonra) |
| 100 | Pause düğmesi | feature | düzelt | F5 | Pause Locking (4 reaksiyon) |
| 99 | Dock ikonu her kilitte | bug | değerlendir | F4 | activation policy A/B |
| 97 | Minimum RSSI 0'a dönüyor | bug | düzelt | F1 | prefill + validate |
| 95 | IRK desteği | feature | yapılmayacak | — | CoreBluetooth adres/IRK vermez (ölçüldü); README |
| 91 | Admin parola prompt'larını doldur | feature | yapılmayacak | F7 | tehdit modeli regresyonu; Watch app-unlock/pam_tid README |
| 90 | MAC spoofing ile açma | security | düzelt (belge + varsayılan) | F1 + F7 | README güvenlik modeli; lock-only; companion app kapsam dışı |
| 88 | Kilit ekranında tarama yok (Android) | compat | kapat (duplicate→#85) | F7 | Android lock'ta reklamı kesiyor; README |
| 86 | Ev/ofis tanıma | feature | değerlendir | F5 | pause + URL; gateway-MAC (PR #184) talep olursa |
| 85 | iPhone kilitlenince kopuyor | compat | değerlendir | F4 + F7 | boşluk≠uzaklık + timeout seçenekleri + README |
| 84 | LG monitör uyumuyor | bug | bilgi gerekli | F3 | boş body; D12 donanım |
| 82 | RSSI'ye göre sırala | feature | düzelt | F5 | sıralı insert + menuWillOpen re-sort |
| 81 | "Wake/Unlock RSSI" etiketi | docs | düzelt | F5 | 12 lproj + README |
| 80 | Yalnız harici ekranda screensaver | feature | yapılmayacak | — | per-display API yok; ts1 de reddetti |
| 77 | Android companion app | feature | yapılmayacak | F7 | eşleştirme notu README; XL ayrı ürün |
| 76 | Scanning... forever | bug | düzelt | F1 + F4 | threshold (#97) + state + watchdog + tanı |
| 68 | Yanlış cihaz seçtim | question | kapat | F7 | README; F5 liste iyileştirmesi |
| 57 | Enerji tasarrufu (ekranı kapat) | feature | kapat | — | zaten var ("Turn Off Screen on Lock") |
| 55 | Script ile Lock Now | feature | düzelt | F5 | URL şeması |
| 52 | Etkileşimden sonra aç | bug | düzelt | F1 + F3 + F4 | 127 + yapışkan manualLock + onay |
| 49 | MAC rastgele değişiyor | bug | duplicate→#77 | — | RPA |
| 41 | Rastgele kilitleniyor | bug | değerlendir | F4 | boşluk≠uzaklık ile kapanır; stale |
| 39 | Script RSSI argümanı yanlış | bug | düzelt | F3 | karar anı RSSI |
| 38 | Cihaz görmüyor | bug | düzelt | F4 | state/recovery/watchdog |
| 37 | Menü RSSI belgesi | docs | düzelt | F7 | README Options satırı |
| 36 | Log oluştur | feature | düzelt | F1 | os.Logger + `log show` tarifi |
| 11 | Çoklu cihaz OR | feature | [Yeni kapsam](#menuden-sonra) | — | Grupta en az bir yakın üye yeterli |

### 6b. Açık PR'lar (20)

| # | Başlık | Yazar | Karar | Faz | Gerekçe |
|---|---|---|---|---|---|
| 192 | Battery-only automatic locking | XiaoSong1223 | sonra (cherry-pick, CI hunk hariç) | F5 | pauseReasons'a "battery" sebebi olarak; talep 0; 13/13 test Xcode 27.1'de doğrulanmamış |
| 189 | Proximity detection stability | fred-lede | yeniden yaz | F4 | 127 reddi + 2/3 onay fikri alınır; scheduler iskeleti, hosted XCTest, resetSignalTimer poweredOn gate regresyonu alınmaz |
| 188 | Traditional Chinese README | fred-lede | sonra | F7 sonrası | README yeniden yazıldıktan sonra README.zh-Hant.md olarak senkronize |
| 187 | Telegram + kamera + konum | fred-lede | reddet | — | ağ/kamera/konum yüzeyi, hardened runtime'da kamera entitlement'ı eksik; event script yeterli |
| 186 | BLE recovery + RSSI stability | Eggwardhan | cherry-pick (parça) | F1 / F4 | monitorDevice sırası, didDisconnect/didFailToConnect; ortalama kapısı (bayat pencere) ve dosya logger alınmaz |
| 185 | parse_info variable fix | LetMeFly666 | cherry-pick | F5 | + UTTypeDescription guard + sıralı çıktı |
| 184 | Wi-Fi auto-pause (gateway MAC) | 7onnie | sonra (yeniden yaz) | — | "bilinmeyen ağ = pause" fail-closed hatası; pause/Shortcuts yeterli; talep olursa pauseReasons sebebi |
| 183 | Smoothed unlock gate | 7onnie | yeniden yaz | F4 | hiç temizlenmeyen pencere → uyku sonrası yanlış açma; #186 ile aynı hunk |
| 181 | Rename Device | ATLMCW | cherry-pick | F5 | CLAUDE.md hariç, Co-Authored-By yok, 12 lproj |
| 179 | macOS 26 + multi-device (Skyearn) | Skyearn | reddet (fikir kaynağı) | — | rebrand, team/bundle id, CI, 4617 satır, iBeacon prefix hatası; hunk'lar F2–F6'da yeniden |
| 178 | Hide menu bar icon | EEEEdward-0 | yeniden yaz | F5 | yerel AppKit ~15 satır; didBecomeActive hook'u ölü/zararlı; 5 lproj eksik; Info.plist bump |
| 172 | French localization | fortinmike | merge | F5 | hayalet anahtar silinerek |
| 171 | Run event script while locked | fortinmike | cherry-pick (düzeltilmiş) | F3 | debounce yalnızca locked dalında; LOCK_DISABLED dışına (#107) |
| 170 | Norwegian fixes | fuzzy76 | merge | F5 | + "Søker…" büyük harf, 5 ek nb düzeltmesi |
| 167 | Duplicate device names | shencangsheng | reddet | — | ad bazlı dedupe farklı cihazları birleştirir; MAC dalı TCC'de ölü; TTL + sıralama F5 |
| 154 | Sleep RSSI | Xicrosoft | reddet | — | kilidi atlayıp ekranı kapatır, varsayılan açık; displaySleep elle set |
| 146 | Hebrew + Romanian | danysz | cherry-pick 88130f2 | F5 | pbxproj çakışması #172 ile tek seferde |
| 143 | zh-Hans proofreading | Eroyi | cherry-pick (2 düzeltme) | F5 | 分钟 korunur, 钥匙串访问→钥匙串 |
| 132 | devcontainer.json | TheHolyMecca | reddet | — | bozuk JSON, Linux/Go; gerisi upstream geçmişi |
| 128 | Unlock only with external display | rakalex | yeniden yaz (sonra) | — | pref typo, locale'e bağlı "Built-in", allSatisfy, 6 lproj eksik; pauseReasons "display" sebebi olarak |

## 7. Fork'lardan alınabilecekler

| Fork | Commit | Ne | Faz | Dikkat |
|---|---|---|---|---|
| shui462115/BLEUnlock | 5219ca4 | macOS 26/27 reveal → yaz → doğrula → Cmd+A/Delete → 1 retry; loginwindow log kanıtı | F2 | Yeniden yazılır (MIT); #182 penceresini kapatmaz, F2 kapıları eklenir |
| shui462115/BLEUnlock | bf919ba | Gate-by-gate tanılama olay listesi | F1 | Dosya logger değil, os.Logger ile |
| shui462115 / PR #186 | 065a625, 9e0871f | monitorDevice prefs sonrası; didDisconnect/didFailToConnect | F1 / F4 | Aynı SHA'lar PR #186'da; atıf "PR #186 by Eggwardhan" |
| shui462115/BLEUnlock | 8598a56 | Numeric version compare + `checkForUpdates` opt-out | F6 | — |
| shui462115/BLEUnlock | fd1b547 | Ad-hoc imzanın TCC/Keychain grant'ini düşürdüğü notu | D14 | Self-signed sertifika yaklaşımı; bizde D14 kararı |
| savemosca/BLEUnlock | e2c5bc8 | Her chunk/Return öncesi lock re-check; script dosyası sahiplik kontrolü; `String(data:)` optional | F2 / F3 | Commit mesajları AI trailer'lı → kendi mesajımızla |
| savemosca/BLEUnlock | 2f388cf | UN notifications, SMAppService.mainApp + migrasyon, openApplication, @main | F6 | Target 13 gerektirir (D2) |
| savemosca/BLEUnlock | 6950d07 | UnlockCoordinator (generation counter, 10 s dedupe, "unlocked" yalnızca gerçek açılışta) | F2 | Daha küçük versiyonu yazılır, DI yok |
| savemosca/BLEUnlock | 9a2521f | Return 0x34 → kVK_Return 0x24 | F2 | A/B cihaz testi; ölçülmüş gerekçe yok |
| savemosca/BLEUnlock | c933650 | release betiği env/keychain-profile; BLE.swift:441 typo | F7 / F1 | — |
| savemosca/BLEUnlock | 9e86b21 | Lock Only modu (parola Keychain'den silinir) | F7 | D3 |
| coconut9826/BLEUnlock | ef6a623 | 127 reddi, 3 örnek onay, 10 s boşluk, swiftc test harness deseni | F1 / F4 | CI/DMG/versiyon hunk'ları alınmaz; test scriptini çalıştırma, deseni al |
| wuzhibin93/BLEUnlock | edfdd97 | 15 s scan watchdog (`checkScanHealth`), suspend/resume uyku etrafında | F4 | Commit başlığı yanıltıcı ("Çince README") |
| ittmchien/BLEUnlock | 474015e | #97 validate, #182 chunk abort, wakeTimer invalidate, localName + GAP name, appleDeviceNames +95 | F1 / F2 / F5 | Multi-device kısmı alınmaz; tablo üreticiyle yeniden üretilir, kopyalanmaz |
| JahanHe/AutoLock | 9d15ce0 | Kilit doğrulandıktan sonra yan etkiler; kilit başına tek parola denemesi | F3 / F2 | DisplayServices dimming (b0c346c) alınmaz (yeni private framework) |
| JahanHe/AutoLock | 927f86a | `rearmAfterUnlock`, ayrı wakeRSSI + histerezis, `lastSampleAt` tazeliği | F4 | Fikir; SwiftUI/zh-only kod alınmaz |
| 7onnie/BLEUnlock | 1bdb14b, db94328 | wakeDisplay 15 s rate-limit; uyku etrafında BLE suspend/resume | F1 / F4 | Updater/sertifika trust/CI alınmaz |
| 7onnie/BLEUnlock | 8561377 | Yabancı cihazlara GATT connect yalnızca picker açıkken + skip list | F5 | Pairing popup şikâyetleri için |
| 7onnie/BLEUnlock | da23a2f, 82536bb | Parametreli sqlite + finalize; SM çağrıları serial queue | F5 / F6 | — |
| kirbyzhu/BLEUnlock | 3b8b906 | buffer deallocate, sqlite bind/finalize, checkUpdate main-thread hop | F2 / F5 / F6 | Status-item click rewiring alınmaz |
| fortinmike/BLEUnlock | 98ba69e, 63ea393 | "Disable for Duration" + IOPMCopyAssertionsStatus ile sunum/çağrıda duraklat | F5 | pauseReasons sebepleri olarak; UI minimal |
| fred-lede/BLEUnlock | 47c1d2d, e701cba | 127/error reddi + non-poweredOn teardown; menü açılınca stopScan+scan | F1 / F4 | f07b6b7 (unlockedAt reset) ALINMAZ |
| Heart5399/BLEUnlock | 3740b45 | com.apple.screenIsLocked fallback flag; retry loop deseni | F2 | `.cgSessionEventTap` doğrulanmamış; GATT connect kaldırma picker adlarını bozar |
| zizhen01/BLEUnlock | ad25db1, 7853345 | Yazılı açma uyarı diyaloğu; SECURITY.md; release validation bloğu | F7 | kSecAttrAccessControl macOS'ta muhtemelen no-op; "v1.14" iddiası yanlış |
| Skyearn/BLEUnlock | ede550c, 2291d10, c42c7c6, 30afc50 | İzin kurtarma (CBCentralManager yeniden yaratma), uyku sınırı, GATT throttle, sqlite hijyeni | F4 / F5 | Bundle id/team/CI/MAC-correlation (~1000 satır) alınmaz |
| BenArvin/BLEUnlock | be86a14 | `stopMonitor()` temiz teardown; cihaz seçilmemişken tarama yok | F4 | Sol-tık toggle alınmaz |
| ShawnRn/BLELock | 2b2fcca, 72d0b3b | beginActivity + 30 s watchdog + Apple cihazlara connect etmeme; SMAppService.mainApp status sync | F4 / F6 | LSUIElement=true iddiası doğrulanacak (bölüm 10) |
| MDMMagic/BLEUnlock | 3e37fa9 | Koşulsuz Pause (IsPlaying ölü olduğu için) | F6 | Yalnızca fallback dalı; resume için JXA sorgusu gerekir |
| ATLMCW/BLEUnlock | 4ceb3df | Rename Device (= PR #181) | F5 | CLAUDE.md alınmaz |
| jacksyen/BLEUnlock2 | 83be952 | UN migrasyon şekli; `CBCentralManagerOptionShowPowerAlertKey`; `bluetoothUnavailable(reason:)` | F4 / F6 | `effectiveThresholdRSSI = min(.., -100)` hatası ve status-bar rewrite alınmaz |
| cuckoohello/BLEUnlock | c8079cb | Sinyal kaybında pencere temizleme | F4 | Shift+usleep hack'i ve target 15 alınmaz |
| sqhome-jin/BLEUnlock | f7fd711 | Unlock delay submenu | — | Alınmaz; gecikme sabit, log ile ayarlanır |
| danysz / Eroyi / Bitzo | 88130f2 / 0e4f725 / 51c945f | he+ro; zh-Hans; "Show RSSI in Status Bar" | F5 / — | Bitzo'nun BLE.swift hunk'ı alınmaz; status-bar RSSI isteğe bağlı |
| mohuwamg/BLEUnlock | 9430aad | BLE kurtarma hunk'ları, "No Delay" seçeneği | F4 | 7 denemeli retype döngüsü ve dist/ binary ALINMAZ |
| JonathanSContreras/BLEUnlock | bebc342 | `SYSTEM_FRAMEWORK_SEARCH_PATHS` → `$(SDKROOT)/…`; `hasPassword()` | F6 / F2 | HTTP sunucusu kesinlikle alınmaz |

## 8. Bilinçli kapsam dışı

İlk keşifte tek cihaz takibinin yeniden düzenlenmesi gerekeceği için ertelenen
[çoklu cihaz kuralları](#menuden-sonra) 13 Aralık kararıyla bu listeden çıkarıldı.

| Ne | Neden (yeniden açmak yeni karar gerektirir) |
|---|---|
| Hosted CI (GitHub Actions/GitLab CI), PR #179/#183/#184/#192 workflow dosyaları, `brew tap-new` workflow'ları | Global kural §1; doğrulama check.sh + cihaz checklist |
| PR #179, #183, #184, #186, #189 toptan merge | Rebrand/team/CI/100 commit (#179); eski merge-base ile 3000+ satır sahte diff (#183/#184); bayat pencere regresyonu (#183/#186); 890 satır scheduler + hosted XCTest (#189). Fikirler F2–F5'te yeniden yazılır |
| PR #187 ve fred-lede Telegram/Synology/kamera/konum | Parola yazan uygulamaya üçüncü taraf ağ çıkışı + kamera/konum; event script zaten ntfy/Telegram'ı sağlıyor (#166) |
| HTTP uzaktan kontrol (JonathanSContreras), `bleunlock://unlock` | Ağdan erişilebilir parola yazma primitifi; yalnızca lock/pause dışa açılır |
| PR #154 Sleep RSSI | Kilidi atlar, varsayılan açık, displaySleep'i elle set eder; 0 reaksiyon |
| PR #167 / MDMMagic ad tabanlı dedupe | Aynı adlı farklı cihazları birleştirir; doğru çözüm TTL + RSSI sıralama (F5) |
| Apple Watch "bilekte ve açık" kapısı (#113/#125) | Format ölçülmedi (yerel: action nibble 0x00/0x09; 0x98/0x18 topluluk belgesi); önce 20 satırlık ölçüm prototipi, sonra ayrı karar; lock-only ara çözüm |
| IRK/MAC kimlik (#95, #161), Android/Wear OS desteği (#77, #49, #102, #112, #88), companion app, nonce challenge-response | CoreBluetooth reklam adresi ve IRK vermez (ölçüldü); özel HCI veya companion app gerekir. README: aynı Apple ID + Handoff veya bir kez eşleştirme |
| Admin parola prompt'larını doldurma (#91) | Odaklı her alana parola yazma = tehdit modeli regresyonu; Watch app-unlock ve pam_tid var |
| Sparkle 2 | Yeni production bağımlılık, EdDSA anahtar velayeti; Homebrew kullanıcı tabanı (242/30 gün) brew ile güncelliyor; düzeltilmiş JSON kontrolü yeterli |
| Swift 6 dil modu, SwiftUI ayar penceresi (JahanHe), XCTest target'ı | Fonksiyonel kazanç yok; swiftc koşucusu unsigned gate ile uyumlu; Swift 6 ~1 gün ayrı PR (D8) |
| `screenUnlockMode`, authorization plugin mimarisi, Input Monitoring izni | Gereksiz ve kırılgan (27 beta siyah ekran regresyonu); PostEvent zaten Accessibility paneline maplenir |
| PrivacyInfo.xcprivacy | Developer ID macOS uygulaması için zorunluluk/uygulama yolu yok; veri toplanmıyor |
| Yalnızca harici ekranda screensaver (#80), per-SSID eşik (#155), yerleşik saat aralığı UI (#129/#157/#139), gateway-MAC pause (PR #184) | Per-display API yok; SSID Location izni; pause + Shortcuts aynı değeri izinsiz verir |
| Safari'ye JS enjeksiyonu / per-app AppleScript / kör media-key toggle (Skyearn ce1ec4e) | Her sekmeye JS + Develop ayarı; 4 Automation prompt'u; toggle hiçbir şey çalmazken oynatmayı başlatır |
| mohuwamg 7 denemeli retype, cuckoohello Shift+usleep(200 ms) | Alan temizlenmeden yeniden yazma yanlış parola biriktirir; main thread uyutma #182 penceresini genişletir |
| Türkçe-kaynak yerelleştirme mimarisine geçiş | Base=İngilizce ve 7 çeviri ona bağlı; mimari değişiklik topluluk çevirilerini kırar; tr her anahtarla birlikte yazılır |
| homebrew/cask `bleunlock` repoint PR'ı | Homebrew politikası: fork mevcut projeyi devralamaz (ts1 halef atamadıkça); notability eşiği yok |
| App Sandbox / App Store | CGEvent, IOKit property yazma, Process(), private framework sandbox'ta çalışmaz; upstream 2019'da terk etti |
| CoreBluetooth state restoration | macOS'ta relaunch semantiği belgelenmemiş; sürekli çalışan menü çubuğu uygulamasına fayda yok |
| LSUIElement=true denemesi | Upstream yorumu tarama bozulur diyor, ShawnRn aksini iddia ediyor; F4 beginActivity A/B'si aynı sorunu daha düşük riskle çözüyor; bölüm 10'da doğrulanacak not |

## 9. Kaan'ın karar vermesi gerekenler

1. **D1 Bundle id.** (a) `jp.sone.BLEUnlock` kalsın: sıfır göç kodu; ama yeni team ile mevcut kullanıcılarda Accessibility "açık görünür, CGEvent reddedilir" (DTS) ve Keychain ACL prompt'u. (b) `com.kaanergun.BLEUnlock`: ~10 satır UserDefaults/script yolu göçü, cask zap yolları, README; tüm izinler bir kez yeniden. **Öneri: (b)**, ilk sürümden önce. Bloke: F6, F7 (karar F2 cihaz testlerinden önce).
2. **D2 Deployment target.** (a) 12.0 kalsın: SMAppService `#available` ile iki yol, Launcher target ve ikinci notarization kalır. (b) 13.0: Launcher tamamen silinir, tek login-item yolu; Monterey son güvenlik güncellemesi 2024-07. **Öneri: 13.0.** Bloke: F6.
3. **D3 Varsayılan mod.** (a) bugünkü gibi yazılı açma varsayılan. (b) yeni kurulumda "Lock only" (parola yok, Erişilebilirlik yok, Watch/Touch ID açar) + yazılı açma opt-in uyarı diyaloğuyla; mevcut kullanıcı etkilenmez. **Öneri: (b)** (upstream yazarının #90 tavsiyesi). Bloke: F7.
4. **D4 Açma onayı eşiği.** (a) 2 ardışık örnek / 3 s (aktif modda burst ile ~0.5–1 s, pasifte 1–3 s ek gecikme). (b) tek örnek + yalnızca 127 reddi (gecikme yok, spike riski kalır). (c) ortalama tabanlı (PR #183/#186; bayat pencere riski). **Öneri: (a)**; upstream 1.8.1'in "hızlı açma" kararı bilinçli değişir, README'ye yazılır. Bloke: F4.
5. **D5 Parola bellekte.** (a) launch/Set Password'de okuyup süreç belleğinde tut (kilit altında asla Keychain IPC yok; memory-dump yüzeyi). (b) `com.apple.screenIsLocked` anında (kullanıcı hâlâ oturumda) oku, açılınca sıfırla; bildirim kaçarsa (a) fallback. **Öneri: (b).** Bloke: F2.
6. **D6 Pasif mod varsayılan mı?** Aktif mod (#96/#108/#145 ses/çağrı sorunlarının kaynağı) vs pasif (RSSI reklam kadansına bağlı). **Öneri: yeni kurulumda pasif**; aktif opsiyonel + F4 burst örneklemesi. Bloke: F4.
7. **D7 Pause Now Playing.** (a) osascript/JXA sorgusuyla yaşat (Apple allowlist'ine bağlı; bozulursa pause-only). (b) "macOS <= 15.3" notuyla gizle. (c) tamamen kaldır (MediaRemote link'i de gider). **Öneri: (a).** Bloke: F6.
8. **D8 Swift 6 geçişi.** Şimdi değil; F6'da yalnızca warnings-only kıskaç; ayrı ~1 günlük PR. Yalnızca "şimdi değil" teyidi. Bloke: yok.
9. **D9 Homebrew.** (a) kişisel tap `KaanErgun/homebrew-tap` (git init + remote + push onayı). (b) yalnızca manuel zip. homebrew/cask repoint kapalı. **Öneri: (a).** Bloke: F7.
10. **D10 `CGEventPostToPid(loginwindow)` deneyi.** Cihaz testi başarılıysa `.cghidEventTap` yerine kullanılsın mı (sızıntıyı yapısal olarak imkânsız kılar)? Başarısızsa iptal, global tap'e dönüş değil. Karar test sonucuna göre. Bloke: yok (F2 içinde deney).
11. **D11 Push ve Issues.** 4 yerel Faz 0 commit'i ne zaman push edilsin: (a) şimdi, (b) F1 ile, (c) F7'de toplu. Fork'ta Issues açılsın mı (About kutusu ve güncelleme bildirimi zaten fork'a yönlendiriyor)? **Öneri: F1 sonunda push, Issues F7'de açılır.** Her push ayrı onay (AGENTS.md §2). Bloke: F7.
12. **D12 Harici DP ekranlı Apple Silicon Mac erişimi.** Varsa F3 "ekran kapatma" #169 senaryosuyla doğrulanır; yoksa seçenek "deneysel" etiketiyle kalır ve #169 "doğrulanamadı" işaretlenir. Bloke: F3 (kısmen).
13. **D13 Tag biçimi.** Global AGENTS.md §5 gereği annotated `vX.Y.Z` kullanılır. Proje kuralı global kuralı gevşetemez; çıplak tag önerisi geçersizdir. F6 güncelleme kontrolüne `v` toleransı ve F7 cask URL eşlemesi uygulanmadan sürüm çıkarılmaz.
14. **D14 Debug imza kimliği.** Bu Mac'te Apple Development sertifikası D3Z2N967NB ekibine ait; NG4TFJYB52 için yok. (a) Xcode hesabıyla NG4TFJYB52 development sertifikası üret, Debug `Automatic` + "Apple Development" (TCC/Keychain grant'leri build'ler arası korunur). (b) geçici olarak D3Z2N967NB ile imzala (grant'ler korunur ama ekip Release'ten farklı; release öncesi tekrar). (c) ad-hoc kal, her build'de Accessibility'yi yeniden ver. check.sh her durumda unsigned kalır. **Öneri: (a).** Bloke: F2 cihaz testlerinin verimi.
15. **D15 Tracked silme ve belge paketi (tek onay).** Launcher/*, Launcher target, CopyFiles fazı, Launcher.entitlements, apple-events entitlement, PlistBuddy bump fazı, `.github/FUNDING.yml`; README.ja.md: (a) "İngilizce sürüm günceldir" bandıyla tut, (b) sil. **Öneri: hepsi silinir, README.ja.md bandla tutulur.** Bloke: F6, F7.

## 10. Doğrulanacak varsayımlar

| # | Varsayım | Nasıl test edilir | Faz |
|---|---|---|---|
| V1 | Sol/yukarı ok tuşu 14/15/26/27'de alanı açar ve karakter eklemez; Esc 14/15'te kilit UI'ını iptal etmez | Her sürümde kilitle → tuşu gönder → `log show --predicate 'process == "loginwindow"'` + alan içeriği; 27.2 bu Mac'te, 14/15 varsa ikinci makine | F2 |
| V2 | `kCGSSessionSecureInputPID` 12–15'te de kilitliyken loginwindow | Kilitliyken `ioreg -l -w0 \| grep SecureInput` (12–15 makinesi); yoksa anahtar nil → yazma (fail-closed) kalır | F2 |
| V3 | `CGEvent.postToPid(loginwindow)` kilit ekranı alanına ulaşır | 27.2'de kilitle, pid-hedefli tuş gönder, `Screen unlock succeeded` logu | F2 (D10) |
| V4 | Cmd+A/Delete secure field'ı temizler; yanlış parola denemeleri lockout politikasını tetiklemez | Yanlış parola ile 2 deneme, `log show ... loginwindow \| grep -c 'Screen unlock failed'` ≤ 2; yönetilen Mac'te RetriesUntilHint | F2 |
| V5 | Return 0x24 vs 0x34: ikisi de 26/27'de submit eder | 10'ar deneme A/B, başarı oranı dev-log'a | F2 |
| V6 | Üç timer'ın çakışması kapak açılışında parolayı iki kez yazıyor (#182 hipotezi) | F1 logu ile "before" ölçümü: kapak kapat/aç döngüsünde `password_typed` sayısı | F1→F2 |
| V7 | `pmset displaysleepnow` + 1.5–2 s gecikme AS harici DP ekranda uyanma sorununu çözer | D12 donanımı; `pmset -g log \| grep 'Display is turned'` off→on 5/5 | F3 |
| V8 | `com.apple.screensaver.didstart/didstop` 14+'ta hâlâ atılıyor (WallpaperAgent) | Ekran koruyucu kur, kilitle, `log show` ile bildirimi say | F2/F3 |
| V9 | FUS: konsol dışı instance taramayı bırakınca diğer kullanıcının CBCentralManager'ı tarayabiliyor | İki hesap (uitest mevcut); `log stream --predicate 'process == "bluetoothd" OR process == "tccd"'` | F3 |
| V10 | `ProcessInfo.beginActivity` activation policy hack'inin yerini tutar (uyanma sonrası tarama sürer) | 5 uyku/uyanma döngüsü, 30 s içinde didDiscover | F4 |
| V11 | Pasif modda 2 ardışık örnek / 3 s penceresi iPhone (iOS 26) reklam kadansıyla açmayı ≤ 3 s geciktirir; ekranı kapalı iPhone 60 s'den uzun susmaz | iPhone ile 1 saat masa testi + 10 yaklaşma; log zaman damgaları (bu oturumda iPhone menzil dışındaydı) | F4 |
| V12 | `SMAppService.mainApp.register()` ad-hoc / Apple Development imzayla çalışır ve reboot sonrası kalır; eski Launcher kaydı unregister ile gider | `sfltool dumpbtm`, `launchctl print gui/$UID/jp.sone.BLEUnlock.Launcher`, reboot, `pgrep -c` | F6 |
| V13 | UN yetki prompt'u `.accessory` app'te görünür; kilit bildirimi kilit ekranında banner olur | Temiz hesap, `NSApp.activate` gerekirse; ekran görüntüsü | F6 |
| V14 | JXA `MRNowPlayingRequest.localIsPlaying` notarize GUI app'ten, kilit altında, TCC prompt'suz çalışır; SendCommand Music/Spotify/Safari'ye ulaşır | Oynatıcı tablosu (4 satır) dev-log'a | F6 |
| V15 | apple-events entitlement kalkınca SACLockScreenImmediate, ScreenSaverEngine ve MediaRemote SendCommand hardened runtime'da çalışır | `codesign -d --entitlements -` + üç cihaz testi | F6 |
| V16 | İlk notarization NG4TFJYB52 ile sözleşme/sertifika engeline takılmaz | `notarytool submit --wait` + `notarytool log`; `spctl -a -vv` | F7 |
| V17 | `x-apple.systempreferences:com.apple.ControlCenter-Settings.extension` Menü Çubuğu panelini açar; `VisibleCC` toggle'ı `statusItem.isVisible`'a yansır | 26/27'de dene; yansımıyorsa yalnızca defaults okunur | F5 |
| V18 | Düzeltilmiş `apple-device-names` üretici bu makinede hatasız çalışır ve ~250+ giriş verir | `python3 -I ./apple-device-names`, exit 0, giriş sayısı | F5 |
| V19 | `brew livecheck` livecheck bloğu olmadan fork release URL'sinden sürümü bulur; `conflicts_with` upstream cask kuruluyken anlamlı mesaj verir | `brew livecheck --debug`, `brew audit --cask --online --strict`, `brew install` | F7 |
| V20 | Apple Watch Nearby Info flags byte'ı bilekte/açık vs şarjda farklı (0x98/0x18 topluluk iddiası) | 20 satırlık tarama logu (kapsam dışı; yalnızca yeni karar öncesi ölçüm) | — |
| V21 | LSUIElement=true ile CBCentralManager taraması 26/27'de çalışıyor (upstream yorumunun aksine) | Debug build'de Info.plist anahtarı + activation policy hack'i kapalı; didDiscover logu | F4 (opsiyonel) |
