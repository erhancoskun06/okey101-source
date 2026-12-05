# Kaynak kodu yedeği

- Uygulama sürümü: **1.2.0 (6)**
- Kaynak klasör: `/Users/Erhan/Documents/Uygulamalar/101`
- Yedek tarihi: 18 Ekim 2026
- Bu bir yerel kaynak kodu anlık görüntüsüdür. App Store'a gönderilen binary ile birebir eşleştiği ayrıca doğrulanmamıştır.
- Mobil uygulama kodu değiştirilmeden kopyalandı. PHP sunucu dosyasındaki gömülü SMTP şifresi yalnızca bu yedek kopyada ortam değişkenine taşındı. İmzalama anahtarları, gerçek sunucu ayarları, Firebase yapılandırması, bağımlılıklar ve derleme çıktıları dahil edilmedi.
- Eksikler yerel güvenli yapılandırmalardan tamamlanmalı; anahtarları GitHub'a eklemeyin.
- Gizlilik ve destek sayfalarının mevcut yayın adresleri korunur. Bu özel depo için Pages veya otomatik dağıtım kurulmamıştır.

## 5 Aralık 2026 güncellemesi

1.2.0 (6) üzerine iOS Canlı Etkinlik ve sunucudaki ActivityKit bildirim desteği eklendi. Bu kaynak güncellemesi App Store yayını veya sunucu dağıtımı değildir.

## Kurulum

`iOS/Okey101.xcodeproj` dosyasını Xcode ile açın. PHP sunucusu için `config.example.php` dosyasını güvenli ortamda `config.php` olarak doldurun. Veritabanı dump veya kullanıcı verisi bu yedeğe dahil değildir.

Apple API anahtarları ve yerel yönetim/temizlik betikleri kopyalanmadı.

## Gizli bilgi temizliği

`api_mobile.php` içindeki SMTP şifresi `OKEY_SMTP_PASSWORD` ortam değişkeninden okunur. Sunucuda bu değişken güvenli biçimde ayarlanmalıdır. Gerçek giriş bilgileri içeren üç kurulum/mağaza belgesi yedeğe alınmadı. Asıl bilgisayar klasörü değiştirilmedi.
