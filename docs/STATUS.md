# Durum

Ölçüm: 2026-10-19, commit `aed8e21` (master), Xcode 27.1 / macOS 27.2.

## Yapılanlar (Faz 0)

- `KaanErgun/BLEUnlock` GitHub fork'u açıldı; Actions API ile kapatıldı (`enabled:false` doğrulandı).
- `1c89f8d` `.github/workflows/` silindi.
- `4898edb` Xcode 27 derlemesi: deployment target 10.13 → 12.0, `kIOMasterPortDefault` →
  `kIOMainPortDefault`, `CFBundleVersion` artışı yalnızca archive'da.
- `db434d1` Hakkında/güncelleme linkleri ve update check fork'a yönlendirildi.
- `aed8e21` `scripts/check.sh` eklendi.

Doğrulama: upstream `2eeb35d` → `BUILD FAILED` (2 hata). `aed8e21` → `./scripts/check.sh`
exit 0, ~15 s, `BLEUnlock.app` + `LoginItems/Launcher.app`, `LSMinimumSystemVersion=12.0`;
iki ardışık build sonrası ağaç temiz. 37 derleme uyarısı kaldı (çoğu `NSUserNotification`).
Cihazda kilit/açma testi yapılmadı.

## Plan

`docs/PLAN.md` çok ajanlı bir taramayla üretildi (77 açık issue, 20 PR, 46 fork, platform
araştırması). **Uyarı:** iddia doğrulama ve eleştiri turları kullanıcı tarafından durduruldu;
plandaki `dosya:satır` referansları ve platform iddiaları (§4, §10) doğrulanmadı — kullanmadan
önce kodla/kaynakla kontrol et.

## Açık / onay bekleyen

- 4 commit push edilmedi (`ahead 4`); push Kaan onayı ister.
- `docs/PLAN.md`, `docs/STATUS.md`, `AGENTS.md` commit edilmedi.
- Dal adı `master` (global kural `main`) — karar Kaan'da.
- İmza/bundle id kararı Kaan'da (PLAN §9).

## Sonraki adım: #182 şifre sızıntısı

`BLEUnlock/AppDelegate.swift` `fakeKeyStrokes` (~247) ve `tryUnlockScreen` (~280):
kilit durumu yalnızca 0.5 s timer başında bir kez kontrol ediliyor; arada Mac Watch/Touch ID
ile açılırsa şifre + Return odaktaki alana yazılıyor.

Önerilen en küçük düzeltme (henüz uygulanmadı — Claude'un denemesi reddedildi):
- `fakeKeyStrokes` her 20 karakterlik bloktan önce ve Return'den önce `isScreenLocked()`
  kontrol etsin; kilit açıksa dur, `false` dön.
- `tryUnlockScreen` dönüş `false` ise `playNowPlaying()` / `runScript("unlocked")` çağırmasın.
- Doğrulama: `./scripts/check.sh` + cihaz testi (kilitliyken Watch ile aç, yakınlaşma
  sırasında şifrenin hiçbir alana yazılmadığını gözle).
