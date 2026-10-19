# BLEUnlock çalışma kuralları

macOS menü çubuğunda BLE yakınlığıyla kilitleme/açma uygulaması; `ts1/BLEUnlock`
MIT fork'u. Kişisel çalışma, remote sahibi `github.com/KaanErgun/BLEUnlock`.

- Tek yaşayan durum belgesi: `docs/STATUS.md`. Keşif yol haritası: `docs/PLAN.md`.
  Tarihli komut/çıktı kanıtları: `docs/dev-log.md`.
- Gate: `./scripts/check.sh`; unsigned Debug derlemesi, yerelleştirme paritesi,
  headless Swift kontrolleri ve kaynak korumaları. Donanım/GUI doğrulaması ayrı tutulur.
- Saf karar politikaları yalnız Swift standart kütüphanesini kullanır; gate import
  sınırını denetler. XCTest host target eklenmez.
- Tanılama `os.Logger`, sabit nedenler ve sayısal değerlerle yapılır. Parola, cihaz
  adı, MAC, UUID, ham hata açıklaması ve reklam verisi loglanmaz.
- `origin` fork, `upstream` ts1 kaynağıdır. Upstream uyumu için dal `master` kalır.
  Upstream birleşiminde silinmiş workflow dosyaları geri getirilmez.
- Yerelleştirme Base=İngilizce mimarisini korur; her anahtar Türkçe dahil tüm
  mevcut lproj tablolarına eklenir. AboutBox Base kaynağı `.xib`, çevirileri `.strings`tir.

## Kolay gözden kaçan noktalar

- Xcode 27, 12.0 altındaki deployment target'larını reddeder.
- `CFBundleVersion` artıran build phase yalnız `[ "$ACTION" = install ]` altında
  çalışır. Bu guard kaldırılırsa sıradan derleme tracked Info.plist'i değiştirir.
- Parola sistem geneline CGEvent olarak gönderilir. Her blok ve Return öncesi kilit
  yeniden denetlenir; kontrol ve teslim atomik olmadığından bu, sızıntıyı tamamen çözmez.
- İmza/bundle id değişikliği Keychain, TCC, UserDefaults ve login item göçünü etkiler.
  Unsigned derleme izinlerin veya imzalı kurulumun çalıştığını kanıtlamaz.
  TCC anahtarı açıkken eski imza şartı PostEvent'i reddedebilir; etkin erişim sistem
  kaydı ve gerçek açma çevrimiyle doğrulanır, yalnız anahtar görüntüsüne güvenilmez.
- `.regular`/`.accessory` uyku/uyanma geçişi ölçülmüş BLE tarama karşılaştırması
  yapılmadan kaldırılmaz.
- `MediaRemote.h` özel framework arayüzüdür; platform davranışı ayrıca doğrulanır.
- `appleDeviceNames.swift` üretilir; değişiklik `apple-device-names` üreticisine yapılır.
- Tag biçimi global kurala göre annotated `vX.Y.Z` olur. İlk prefiksli sürümden önce
  güncelleme kontrolü `v` toleransını desteklemelidir.
- Keşif belgesi doğrulanmış platform sözleşmesi değildir; kod, SDK ve güncel test
  kanıtı önce gelir. Karar bekleyen kimlik/dağıtım işleri `docs/STATUS.md` içindedir.
