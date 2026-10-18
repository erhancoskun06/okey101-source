# Okey 101 Yazboz — Kullanıcı ve Grup Sistemi Kurgusu

> Tasarım ilkesi: Sade, şifresiz, grup merkezli. App Store uyumlu.

---

## 1. Temel Mantık: "Grup = Her Şeyin Merkezi"

Uygulama kullanıcı değil **grup** etrafında döner. Kişi önce kendini tanıtır, sonra bir gruba girer. Grup dışarıya tamamen kapalıdır. Her grubun oyunları ve istatistikleri yalnızca o gruba aittir.

---

## 2. İlk Açılış — Kim Olduğunu Söyle

Uygulamayı ilk açtığında tek bir ekran çıkar:

```
Adın ne?
┌─────────────────┐
│ Doğan           │
└─────────────────┘
        [Devam →]
```

- Başka bir şey sorulmaz
- Şifre yok, e-posta yok, telefon doğrulaması yok
- Bu isim telefona kaydedilir, bir daha sorulmaz
- Telefon değiştirilirse sadece bu adım tekrarlanır

**App Store için neden bu yeter:**
Apple, uygulama yalnızca lakap (nickname) ile çalışıyor ve kişisel veri toplamıyorsa hesap kaydı zorunlu tutmaz. Puan takip uygulamaları bu kategoriye girer. "Sign in with Apple" zorunluluğu ancak Google/Facebook gibi sosyal giriş eklenirse devreye girer — biz hiçbirini eklemiyoruz.

---

## 3. Ana Ekran — Gruplarım

```
Merhaba Doğan 👋

GRUPALARIM
┌──────────────────────────┐
│ 🃏 Cumartesi Grubu       │ → Gir
│ Son oyun: 3 gün önce     │
└──────────────────────────┘
┌──────────────────────────┐
│ 🃏 İş Arkadaşları        │ → Gir
│ Son oyun: 10 gün önce    │
└──────────────────────────┘

[+ Yeni Grup Oluştur]
[🔑 Gruba Katıl — Kod Gir]
```

- Bir kişi birden fazla gruba üye olabilir
- Her grubun istatistikleri birbirinden tamamen bağımsızdır
- Doğan hem "Cumartesi Grubu"nda hem "İş Arkadaşları"nda olabilir, istatistikler karışmaz

---

## 4. Grup Oluşturma

"Yeni Grup Oluştur" tıklanır:

```
Grup adı:
┌────────────────────┐
│ Cumartesi Grubu    │
└────────────────────┘
      [Oluştur →]
```

Grup oluşunca sistem **6 haneli kalıcı bir davet kodu** üretir:

```
✅ Grup oluşturuldu!

Grubun kodu: CUM-447

Bu kodu arkadaşlarınla paylaş.
Onlar da bu kodla gruba katılacak.

[Kodu Kopyala] [Paylaş]
```

- Kod kalıcıdır, değişmez
- Kod sadece grup üyeleriyle paylaşılır, gizli tutulur
- Kod bilinmeden gruba girilmez

---

## 5. Gruba Katılma (Davet)

Diğer oyuncular uygulamayı açar, adını girer, "Gruba Katıl" der:

```
Grup kodu:
┌───────────┐
│ CUM-447   │
└───────────┘
   [Katıl →]
```

Sonra onay ekranı:

```
✅ Gruba katıldın!

Cumartesi Grubu
Üyeler: Doğan, Mehmet, Selin, Ayşe
```

Artık o kişi bu grubun tüm geçmiş oyunlarını, aktif oyunlarını ve istatistiklerini görebilir.

---

## 6. Oyun Sırasında Canlı Skor

Grup içinden biri oyun başlatır. Gruptaki diğer üyeler:

- Skoru **anlık görebilir** — uygulama 5 saniyede bir otomatik günceller, elle yenileme butonu da vardır
- Skoru **girebilir** — yetkili herkes girebilir, özel "el giriş yetkisi" yoktur
- **Kim girdi logunu** görebilir

**El Girişi Logu Örneği:**
```
El 3  •  12:34  •  Doğan girdi
  Ali:    45 puan
  Veli:   60 puan  [BARAJ]
  Ayşe:   30 puan
  Selin:  55 puan

El 2  •  12:18  •  Selin girdi
  ...
```

Her el kaydında "kim girdi" bilgisi saklanır. İstatistiklerde kullanılmasa da şeffaflık için gösterilir.

---

## 7. Gizlilik Modeli

| Kişi | Erişim |
|------|--------|
| Gruptaki üye | Tüm oyunlar + istatistikler ✓ |
| Grupta olmayan kişi | Hiçbir şey göremiyor ✗ |
| Kodu bilmeyen | Gruba girilemiyor ✗ |
| Farklı gruptaki aynı kişi | Yalnızca kendi grubunu görür ✓ |

Grup kodu paylaşılmadığı sürece dışarıdan erişim mümkün değildir.

---

## 8. Kimin Neyi Yapabileceği

Basit tutulur: **Gruptaki herkes her şeyi yapabilir.**

| Eylem | Kim Yapabilir |
|-------|--------------|
| Oyun başlat | Tüm üyeler |
| El puanı gir | Tüm üyeler |
| Geçmiş eli düzenle | Tüm üyeler |
| Davet kodunu paylaş | Tüm üyeler |
| Grubu sil | Yalnızca kurucu |

Karmaşık "yönetici / üye" hiyerarşisi yoktur. Bu tür oyun gruplarında zaten kültürel olarak "biri hesabı tutar" mantığı işler; uygulamayı kısıtlamak kullanımı zorlaştırır.

---

## 9. Oturum Sürekliliği

- Telefona bir kez isim girilince sunucu bir **token** (dijital anahtar) üretir
- Token telefona güvenli şekilde kaydedilir (iOS Keychain)
- Uygulama her açılışta bu anahtarı kullanır, tekrar sormaz
- Token süresi **1 yıldır**, sessiz şekilde yenilenir
- **Telefon değişirse:** Eski telefonda çıkış yap (token silinir). Yeni telefonda ismi tekrar gir, grup kodunu tekrar gir. Tüm veriler sunucuda durduğu için kayıp olmaz.

---

## 10. Veritabanı Değişiklikleri

Mevcut tablolara eklenecekler ve yeni tablolar:

### Yeni Tablo: `users`
```sql
CREATE TABLE users (
  id          INT AUTO_INCREMENT PRIMARY KEY,
  nickname    VARCHAR(80) NOT NULL,
  device_token VARCHAR(255) NOT NULL UNIQUE,  -- sunucu tarafı auth anahtarı
  created_at  DATETIME NOT NULL
);
```

### Yeni Tablo: `groups`
```sql
CREATE TABLE groups (
  id          INT AUTO_INCREMENT PRIMARY KEY,
  name        VARCHAR(100) NOT NULL,
  invite_code CHAR(7) NOT NULL UNIQUE,   -- örn: "CUM-447"
  owner_id    INT NOT NULL,              -- kurucu user_id
  created_at  DATETIME NOT NULL,
  FOREIGN KEY (owner_id) REFERENCES users(id)
);
```

### Yeni Tablo: `group_members`
```sql
CREATE TABLE group_members (
  id         INT AUTO_INCREMENT PRIMARY KEY,
  group_id   INT NOT NULL,
  user_id    INT NOT NULL,
  joined_at  DATETIME NOT NULL,
  UNIQUE KEY (group_id, user_id),
  FOREIGN KEY (group_id) REFERENCES groups(id) ON DELETE CASCADE,
  FOREIGN KEY (user_id)  REFERENCES users(id)  ON DELETE CASCADE
);
```

### Mevcut `games` Tablosuna Ek Sütun
```sql
ALTER TABLE games ADD COLUMN group_id INT NOT NULL;
ALTER TABLE games ADD FOREIGN KEY (group_id) REFERENCES groups(id);
```

### Mevcut `hands` Tablosuna Ek Sütun
```sql
ALTER TABLE hands ADD COLUMN entered_by INT NULL;  -- user_id (kim girdi)
ALTER TABLE hands ADD FOREIGN KEY (entered_by) REFERENCES users(id);
```

### Yeni Tablo: `action_log` (Kim Ne Yaptı Logu)
```sql
CREATE TABLE action_log (
  id         INT AUTO_INCREMENT PRIMARY KEY,
  group_id   INT NOT NULL,
  user_id    INT NOT NULL,
  action     VARCHAR(50) NOT NULL,   -- 'hand_create', 'hand_update', 'hand_delete', 'game_create'
  detail     TEXT NULL,              -- JSON özet
  created_at DATETIME NOT NULL,
  FOREIGN KEY (group_id) REFERENCES groups(id),
  FOREIGN KEY (user_id)  REFERENCES users(id)
);
```

---

## 11. Yeni API Endpoint'leri

Mevcut endpoint'lere ek olarak:

### Kullanıcı Kaydı / Giriş
```
POST /api.php?r=users/register
Body: { "nickname": "Doğan", "device_id": "uuid-xxxx" }
Yanıt: { "ok": true, "user_id": 1, "token": "...", "nickname": "Doğan" }
```
- `device_id`: Telefonun UUID'si (her cihaz için sabit)
- Aynı `device_id` tekrar gelirse mevcut token döndürülür (tekrar kayıt olmaz)

### Benim Gruplarım
```
GET /api.php?r=groups/list
Auth: Bearer {token}
Yanıt: { "ok": true, "groups": [ { "id":1, "name":"Cumartesi Grubu", "member_count":4, "last_game_at":"..." } ] }
```

### Grup Oluştur
```
POST /api.php?r=groups/create
Auth: Bearer {token}
Body: { "name": "Cumartesi Grubu" }
Yanıt: { "ok": true, "id": 1, "invite_code": "CUM-447" }
```

### Gruba Katıl
```
POST /api.php?r=groups/join
Auth: Bearer {token}
Body: { "invite_code": "CUM-447" }
Yanıt: { "ok": true, "group": { "id":1, "name":"Cumartesi Grubu", "members": [...] } }
```

### Grup Üyeleri
```
GET /api.php?r=groups/members&group_id=1
Auth: Bearer {token}
Yanıt: { "ok": true, "members": [ { "user_id":1, "nickname":"Doğan", "joined_at":"..." } ] }
```

### Mevcut Endpoint Değişiklikleri
- `games/create` → `group_id` zorunlu parametresi eklenir
- `games/list` → `group_id` filtresi eklenir (yalnızca o grubun oyunları döner)
- `hands/create` → `entered_by` (user_id) otomatik eklenir
- Tüm endpoint'lere grup üyeliği kontrolü eklenir (üye değilsen veri göremezsin)

---

## 12. iOS Tarafında Saklanan Veriler

```
Keychain (güvenli):
  okey101_token      → sunucu auth token'ı
  okey101_user_id    → kişinin user_id'si

UserDefaults (hızlı erişim):
  okey101_nickname          → "Doğan"
  okey101_last_group_id     → son açılan grup ID'si
  okey101_seat_{gameId}     → koltuk düzeni (mevcut)
```

---

## 13. Canlı Veri Senkronizasyonu

Gerçek zamanlı bağlantı (WebSocket) yerine sade **polling** kullanılır:

| Durum | Güncelleme Sıklığı |
|-------|-------------------|
| Oyun detayı ekranı açıkken | Her 5 saniye otomatik |
| Arka planda | Güncelleme yok (pil tasarrufu) |
| Ekran yenilenince | Anında çeker |
| El kaydedilince | Anında çeker |

El kaydedildiğinde sunucu diğer üyelere **push notification** gönderebilir (opsiyonel):
> 🃏 Doğan 3. eli girdi — Cumartesi Grubu

---

## 14. App Store Uyumluluk Özeti

| Gereklilik | Durum |
|-----------|-------|
| Sign in with Apple | Gerekmiyor (sosyal giriş yok) |
| Şifre yönetimi | Yok |
| E-posta / telefon doğrulama | Yok |
| Kişisel veri toplama | Yalnızca lakap (nickname) |
| Gizlilik politikası | "Kişisel veri toplamıyoruz" — basit |
| Hesap silme (App Store zorunluluğu) | "Gruptan Ayrıl" + "Hesabımı Sil" ekranı eklenir |

> **Önemli:** Apple, uygulama içinde hesap oluşturulabiliyorsa "Hesabı Sil" özelliği zorunludur. Bu sadece bir buton ve bir API endpoint'i — kolayca eklenir.

---

## 15. Özet — Tek Paragraflık Kurgu

> Kullanıcı uygulamayı açar, adını girer, bir daha sorulmaz. Yeni grup oluşturur ya da arkadaşının paylaştığı 6 haneli koda girer ve gruba katılır. Grupta herkes aynı oyunları görür, herkes skor girebilir, kim ne girdi logda yazar. Farklı gruptaki kişiler bu bilgilere ulaşamaz. Telefon değişince isim + kod tekrar girilir, veriler kaybolmaz çünkü her şey sunucudadır.
