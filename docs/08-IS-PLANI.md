# Okey 101 Yazboz — iOS Uygulama Geliştirme İş Planı

> Mevcut web uygulamasının iOS'a taşınması için adım adım, öncelik sıralı iş planı.  
> Toplam tahmini süre: **10–14 hafta** (tek geliştirici, yarı zamanlı)

---

## Genel Bakış — Fazlar

```
FAZ 1  Backend Hazırlık           (2 hafta)
FAZ 2  iOS Temel Altyapı          (2 hafta)
FAZ 3  Kullanıcı & Grup Sistemi   (2 hafta)
FAZ 4  Oyun ve El Yönetimi        (3 hafta)
FAZ 5  İstatistik & Kurallar      (1 hafta)
FAZ 6  Admin & Yönetim            (1 hafta)
FAZ 7  Cilalama & Test            (1–2 hafta)
FAZ 8  App Store Yayını           (1 hafta)
```

---

## FAZ 1 — Backend Hazırlık

> **Amaç:** Mevcut PHP backend'i iOS için hazır hale getir.  
> **Süre:** 2 hafta  
> **Bağımlılık:** Bu faz bitmeden iOS geliştirme başlayamaz.

---

### 1.1 Veritabanı Güncellemeleri

**Görev 1.1.1 — Yeni tabloları oluştur**
```sql
-- users tablosu
CREATE TABLE users (
  id            INT AUTO_INCREMENT PRIMARY KEY,
  nickname      VARCHAR(80) NOT NULL,
  device_token  VARCHAR(255) NOT NULL UNIQUE,
  created_at    DATETIME NOT NULL
);

-- groups tablosu
CREATE TABLE `groups` (
  id            INT AUTO_INCREMENT PRIMARY KEY,
  name          VARCHAR(100) NOT NULL,
  invite_code   CHAR(7) NOT NULL UNIQUE,
  owner_id      INT NOT NULL,
  created_at    DATETIME NOT NULL,
  FOREIGN KEY (owner_id) REFERENCES users(id)
);

-- group_members tablosu
CREATE TABLE group_members (
  id         INT AUTO_INCREMENT PRIMARY KEY,
  group_id   INT NOT NULL,
  user_id    INT NOT NULL,
  joined_at  DATETIME NOT NULL,
  UNIQUE KEY uq_member (group_id, user_id),
  FOREIGN KEY (group_id) REFERENCES `groups`(id) ON DELETE CASCADE,
  FOREIGN KEY (user_id)  REFERENCES users(id)    ON DELETE CASCADE
);

-- action_log tablosu
CREATE TABLE action_log (
  id         INT AUTO_INCREMENT PRIMARY KEY,
  group_id   INT NOT NULL,
  user_id    INT NOT NULL,
  action     VARCHAR(50) NOT NULL,
  detail     TEXT NULL,
  created_at DATETIME NOT NULL,
  FOREIGN KEY (group_id) REFERENCES `groups`(id),
  FOREIGN KEY (user_id)  REFERENCES users(id)
);
```

**Görev 1.1.2 — Mevcut tablolara sütun ekle**
```sql
-- games tablosuna group_id
ALTER TABLE games ADD COLUMN group_id INT NULL;
ALTER TABLE games ADD FOREIGN KEY (group_id) REFERENCES `groups`(id);

-- hands tablosuna entered_by
ALTER TABLE hands ADD COLUMN entered_by INT NULL;
ALTER TABLE hands ADD FOREIGN KEY (entered_by) REFERENCES users(id);
```

**Görev 1.1.3 — Migration scripti yaz**
- Mevcut oyunlar için `group_id = NULL` kalabilir (eski web verileri)
- Yeni oyunlar zorunlu olarak `group_id` içermeli
- Geriye dönük uyumluluk: `group_id IS NULL` olan oyunlar yalnızca admin panelinden erişilebilir

---

### 1.2 Yeni API Endpoint'leri (PHP)

**Görev 1.2.1 — Kullanıcı sistemi**

```
POST /api.php?r=users/register
  Body: { "nickname": "Doğan", "device_id": "uuid" }
  Yanıt: { "ok": true, "user_id": 1, "token": "...", "nickname": "Doğan" }
  
  Mantık:
  - device_id ile mevcut kayıt aranır
  - Varsa: token yenile, döndür
  - Yoksa: yeni user oluştur, token üret

POST /api.php?r=users/update-nickname
  Auth: Bearer
  Body: { "nickname": "Yeni Ad" }
  Yanıt: { "ok": true }

DELETE /api.php?r=users/delete
  Auth: Bearer
  Yanıt: { "ok": true }
  Mantık: Kullanıcıyı sil (App Store zorunluluğu)
```

**Görev 1.2.2 — Grup sistemi**

```
POST /api.php?r=groups/create
  Auth: Bearer
  Body: { "name": "Cumartesi Grubu" }
  Yanıt: { "ok": true, "id": 1, "invite_code": "CUM-447" }

POST /api.php?r=groups/join
  Auth: Bearer
  Body: { "invite_code": "CUM-447" }
  Yanıt: { "ok": true, "group": { ... } }
  Hata: "invalid_code" | "already_member"

GET /api.php?r=groups/list
  Auth: Bearer
  Yanıt: { "ok": true, "groups": [ { "id", "name", "invite_code", "member_count", "last_game_at" } ] }

GET /api.php?r=groups/members&group_id=1
  Auth: Bearer + grup üyeliği kontrolü
  Yanıt: { "ok": true, "members": [ { "user_id", "nickname", "joined_at" } ] }

POST /api.php?r=groups/leave
  Auth: Bearer
  Body: { "group_id": 1 }
  Yanıt: { "ok": true }
  Not: Kurucu gruba eleman varsa ayrılamaz (önce grubu silmeli)

DELETE /api.php?r=groups/delete
  Auth: Bearer (yalnızca kurucu)
  Body: { "group_id": 1 }
  Yanıt: { "ok": true }
```

**Görev 1.2.3 — Mevcut endpoint'lere grup kontrolü ekle**

Her endpoint'e eklenecek kontrol:
```php
// Kullanıcı bu grubun üyesi mi?
function requireGroupMember($pdo, $user_id, $group_id) {
    $stmt = $pdo->prepare("SELECT id FROM group_members WHERE group_id=? AND user_id=?");
    $stmt->execute([$group_id, $user_id]);
    if (!$stmt->fetch()) {
        http_response_code(403);
        die(json_encode(["error" => "not_group_member"]));
    }
}
```

Etkilenen endpoint'ler:
- `games/create` → `group_id` zorunlu, üyelik kontrolü
- `games/list` → `group_id` filtresi zorunlu
- `games/get` → oyunun grubu, kullanıcının grubu eşleşmeli
- `hands/create` → `entered_by` otomatik eklenir, log yazılır
- `hands/update` → grup üyeliği kontrolü
- `stats/players` → `group_id` filtresi zorunlu

**Görev 1.2.4 — Action log yazımı**

El kaydedildiğinde ve oyun oluşturulduğunda otomatik log:
```php
function write_log($pdo, $group_id, $user_id, $action, $detail) {
    $stmt = $pdo->prepare(
        "INSERT INTO action_log (group_id, user_id, action, detail, created_at) 
         VALUES (?, ?, ?, ?, NOW())"
    );
    $stmt->execute([$group_id, $user_id, $action, json_encode($detail)]);
}
```

**Görev 1.2.5 — Son değişiklikler endpoint'i (polling için)**

```
GET /api.php?r=games/since&game_id=X&since=2025-01-15T10:00:00Z
  Auth: Bearer + grup üyeliği
  Yanıt: { "ok": true, "changed": true/false, "game": {...}, "hands": [...] }
  
  Mantık: since tarihinden sonra el eklendi/değişti mi kontrol et
  iOS bu endpoint'i 5 saniyede bir çağırır, değişiklik yoksa UI güncellenmez
```

---

### 1.3 Güvenlik ve CORS

**Görev 1.3.1 — CORS header'ları ekle (iOS için)**
```php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Headers: Authorization, Content-Type, X-CSRF-Token");
header("Access-Control-Allow-Methods: GET, POST, DELETE, OPTIONS");
```

**Görev 1.3.2 — Token doğrulama güncelle**
- Mevcut admin token sistemi korunur
- Yeni user token sistemi eklenir (farklı prefix ile)
- `Bearer user_xxx` → kullanıcı token'ı
- `Bearer admin_xxx` → admin token'ı (mevcut)

**Görev 1.3.3 — HTTPS kontrolü**
- cPanel'de SSL sertifikası aktif mi kontrol et
- Tüm API çağrıları HTTPS üzerinden çalışmalı
- HTTP isteği gelirse HTTPS'e yönlendir

---

### 1.4 Test (Backend)

**Görev 1.4.1 — Postman / curl ile tüm endpoint'leri test et**

Test senaryoları:
- [ ] Yeni kullanıcı kaydı
- [ ] Aynı device_id ile tekrar kayıt → aynı token döner
- [ ] Grup oluşturma → davet kodu üretildi mi
- [ ] Farklı kullanıcı ile koda katılma
- [ ] Grup üyesi olmayan kullanıcı oyun listesi isteği → 403
- [ ] El kaydı sonrası action_log yazıldı mı
- [ ] `/games/since` değişiklik tespiti

---

## FAZ 2 — iOS Temel Altyapı

> **Amaç:** Xcode projesi, temel mimari, network katmanı.  
> **Süre:** 2 hafta  
> **Bağımlılık:** FAZ 1 tamamlanmış olmalı (en azından auth endpoint'leri)

---

### 2.1 Xcode Projesi Kurulumu

**Görev 2.1.1 — Proje oluştur**
- Xcode → New Project → App
- Interface: SwiftUI
- Language: Swift
- Bundle ID: `com.[isim].okey101`
- Minimum iOS: 16.0
- Team: Apple Developer hesabı bağlanır

**Görev 2.1.2 — Klasör yapısını oluştur**
```
Okey101/
├── App/
├── Models/
├── ViewModels/
├── Views/
│   ├── Auth/
│   ├── Dashboard/
│   ├── Group/
│   ├── Game/
│   ├── NewGame/
│   ├── Stats/
│   ├── Rules/
│   └── Admin/
├── Networking/
├── Persistence/
├── Services/
└── Resources/
```

**Görev 2.1.3 — Renk ve font sistemi tanımla**
```swift
// Assets.xcassets içinde
Color "Primary"    → mavi tonu (oyun teması)
Color "Background" → koyu arka plan
Color "Card"       → kart arka planı
Color "Accent"     → vurgu rengi
Color "Success"    → yeşil (kazanan)
Color "Danger"     → kırmızı (baraj)
```

---

### 2.2 Network Katmanı

**Görev 2.2.1 — APIClient.swift**
```swift
// Merkezi HTTP istek yöneticisi
// - URLSession tabanlı (harici kütüphane yok)
// - async/await
// - Otomatik token ekleme
// - Hata çevirme (APIError enum)
// - JSON decode (Codable)
```

**Görev 2.2.2 — APIError.swift**
```swift
enum APIError: Error, LocalizedError {
    case networkError
    case unauthorized        // 401 → logout
    case forbidden           // 403
    case notFound            // 404
    case conflict            // 409
    case serverError(String) // 500
    case decodingError
    case gameCompleted       // oyun tamamlandı
}
```

**Görev 2.2.3 — Environment.swift (URL yönetimi)**
```swift
enum Environment {
    #if DEBUG
    static let baseURL = "https://[SUNUCU]/api.php"
    #else
    static let baseURL = "https://[SUNUCU]/api.php"
    #endif
}
```

---

### 2.3 Model Tanımları

**Görev 2.3.1 — Tüm Codable struct'ları yaz**

- `User.swift` — id, nickname, token
- `Group.swift` — id, name, inviteCode, memberCount, lastGameAt
- `GroupMember.swift` — userId, nickname, joinedAt
- `Game.swift` — mevcut tüm alanlar + groupId
- `Hand.swift` — mevcut tüm alanlar + enteredBy, enteredByName
- `Team.swift` — id, name, p1, p2
- `Rule.swift` — id, text, sortOrder
- `PlayerStat.swift` — istatistik modeli
- `ActionLog.swift` — logId, userId, nickname, action, detail, createdAt

**Görev 2.3.2 — CodingKeys tanımla**

API snake_case döndürür, Swift camelCase kullanır:
```swift
struct Hand: Codable {
    let handNo: Int
    let p1Points: Int
    let barajP1: Int
    let teamAFinished: Int
    // ...
    enum CodingKeys: String, CodingKey {
        case handNo = "hand_no"
        case p1Points = "p1_points"
        case barajP1 = "baraj_p1"
        case teamAFinished = "teamA_finished"
        // ...
    }
}
```

---

### 2.4 Servisler

**Görev 2.4.1 — AuthService.swift**
```swift
// Keychain okuma/yazma
// Token saklama ve okuma
// Kullanıcı bilgisi saklama
// Logout (token silme)
```

**Görev 2.4.2 — GameLogicService.swift**
```swift
// Puan hesaplama formülleri (01-OYUN-KURALLARI.md'den)
// Krupiye rotasyonu
// Kazanan belirleme
// Oyun tamamlanma kontrolü
```

**Görev 2.4.3 — SyncService.swift**
```swift
// 5 saniyelik polling timer
// /games/since endpoint çağrısı
// Değişiklik tespiti → ViewModel bildirim
// Arka plana geçince durdur, öne gelince başlat
```

---

### 2.5 App Başlangıç Akışı

**Görev 2.5.1 — Okey101App.swift**
```swift
// Keychain'de token var mı kontrol et
// Varsa → Ana ekrana git
// Yoksa → İlk açılış ekranına git (isim gir)
```

**Görev 2.5.2 — ContentView.swift (Tab Bar)**
```swift
TabView {
    DashboardView()   // Ana
    RulesView()       // Kurallar
    StatsView()       // İstatistikler
    AdminView()       // Admin (koşullu)
}
```

---

## FAZ 3 — Kullanıcı ve Grup Sistemi

> **Amaç:** İsim girişi, grup oluşturma, davet, üyelik akışı.  
> **Süre:** 2 hafta

---

### 3.1 İlk Açılış Ekranı

**Görev 3.1.1 — OnboardingView.swift**
- Büyük başlık: "Okey 101'e Hoşgeldin"
- Alt başlık: "Adını gir, hemen başla"
- İsim metin alanı
- "Devam" butonu
- Validasyon: 2-80 karakter
- API çağrısı: `users/register`
- Başarıda token Keychain'e → Ana ekrana git

---

### 3.2 Ana Ekran — Grup Listesi

**Görev 3.2.1 — GroupListView.swift**
- "Merhaba [Doğan]" başlığı
- Gruplar listesi (GroupRowView)
- "Yeni Grup Oluştur" butonu
- "Gruba Katıl" butonu
- Grup yoksa empty state

**Görev 3.2.2 — GroupRowView.swift**
- Grup adı
- Üye sayısı
- Son oyun tarihi
- Tıklanınca → Grup Detayı

---

### 3.3 Grup Oluşturma

**Görev 3.3.1 — CreateGroupView.swift**
- Grup adı metin alanı
- "Oluştur" butonu
- API: `groups/create`
- Başarıda → Davet Kodu ekranı

**Görev 3.3.2 — InviteCodeView.swift**
- Büyük davet kodu gösterimi (CUM-447)
- "Kodu Kopyala" butonu
- "Paylaş" butonu (iOS share sheet)
- "Devam" butonu → Grup Detayı

---

### 3.4 Gruba Katılma

**Görev 3.4.1 — JoinGroupView.swift**
- "Davet kodunu gir" başlığı
- 7 karakterli kod girişi (otomatik büyük harf)
- "Katıl" butonu
- Hata durumları: geçersiz kod, zaten üyesin
- Başarıda → Grup Detayı

---

### 3.5 Grup Detayı

**Görev 3.5.1 — GroupDetailView.swift**
- Grup adı başlık
- Üyeler listesi (kim katıldı, ne zaman)
- Davet kodunu görüntüle / paylaş
- "Yeni Oyun Başlat" butonu → NewGameWizard
- Oyunlar listesi → GameDetailView
- "Gruptan Ayrıl" butonu (kurucu için "Grubu Sil")

---

### 3.6 Profil ve Ayarlar

**Görev 3.6.1 — ProfileView.swift**
- Mevcut isim göster
- "İsmi Değiştir" formu
- "Hesabımı Sil" butonu (App Store zorunluluğu)
  - Onay alert'i: "Tüm verileriniz silinecek"
  - API: `users/delete`
  - Sonra → Onboarding ekranı

---

## FAZ 4 — Oyun ve El Yönetimi

> **Amaç:** Yeni oyun kurulumu, el girişi, canlı skor, krupiye rotasyonu.  
> **Süre:** 3 hafta  
> **En kritik faz — tüm oyun mantığı burada.**

---

### 4.1 Yeni Oyun Sihirbazı

**Görev 4.1.1 — NewGameWizardView.swift (kapsayıcı)**
- Progress indicator (adım 1/3, 2/3, 3/3)
- Adımlar arası animasyon (horizontal slide)
- Geri butonu

**Görev 4.1.2 — Adım 1: ModeSelectionView.swift**
- İki büyük seçenek kartı: EŞLİ / TEKLİ
- Açıklama metni altında
- "Devam" butonu

**Görev 4.1.3 — Adım 2: GameSettingsView.swift**
- El Sayısı: Stepper + sayısal giriş (1-99, varsayılan 11)
- Başlangıç Krupiyesi: Segmented control

**Görev 4.1.4 — Adım 3A: TeamSetupView.swift (Eşli)**
- Takım A: Ad + P1 + P2
- Takım B: Ad + P3 + P4
- "Kayıtlı Takım Yükle" picker (API: `teams/list`)
- Yüklenince alanlar otomatik dolar

**Görev 4.1.5 — SeatArrangementView.swift**
- Dairesel masa görseli
- 4 koltuk pozisyonu (alt/üst/sağ/sol)
- Her koltukta oyuncu seçim picker
- Sıfırla butonu
- Validasyon: tekrar eden koltuk yok

**Görev 4.1.6 — Adım 3B: SoloSetupView.swift (Tekli)**
- Oyuncu sayısı seçimi (3 / 4)
- P1, P2, P3 (zorunlu), P4 (koşullu)

**Görev 4.1.7 — Oyun Oluşturma**
- Tüm validasyonlar
- API: `games/create` (group_id dahil)
- Koltuk düzeni UserDefaults'a kaydet
- Başarıda → GameDetailView

---

### 4.2 Oyun Detayı Ana Görünümü

**Görev 4.2.1 — GameDetailView.swift**
- NavigationBar: Grup adı + tarih
- Üst: Skor özeti (ScoreSummaryView)
- Orta: El giriş formu VEYA sadece liste
- Alt: Girilen eller listesi
- SyncService başlatır (5s polling)
- Oyun tamamlandıysa → GameOverView

**Görev 4.2.2 — ScoreSummaryView.swift (Eşli)**
- A Takımı kartı: büyük toplam + isimler
- B Takımı kartı: büyük toplam + isimler
- Düşük puan vurgulama (kazanan rengi)
- Puan farkı
- Sıradaki krupiye adı
- El sayacı (5/11)

**Görev 4.2.3 — ScoreSummaryView.swift (Tekli)**
- Her oyuncu için kart
- En düşük puan öne çıkar
- Krupiye ve el sayacı

---

### 4.3 El Giriş Formu

**Görev 4.3.1 — HandEntryFormView.swift**
- Başlık: "El [N] Puanları"
- Her oyuncu için:
  - Ad etiketi
  - Sayısal puan girişi (numPad klavye)
  - Baraj toggle switch
- Tekli modda ek: Bitirdi toggle
- Eşli modda ek: Takım Bitirme seçimi (üç seçenekli radio group)
- KAYDET butonu (birincil)
- İPTAL butonu (yalnızca düzenlemede)
- Validasyon: tüm puanlar girilmiş olmalı
- Kaydet → API: `hands/create` → ekranı yenile

**Görev 4.3.2 — El formu validasyonu**
- Boş alan kontrolü
- Sayısal alan kontrolü
- Eşli modda: A ve B aynı anda bitirdi seçilemez
- Hata mesajı: form üstünde kırmızı banner

---

### 4.4 Girilen Eller Listesi

**Görev 4.4.1 — HandListView.swift**
- Sondan başa doğru sıralı
- Her el: HandRowView
- Aralarında ince ayraç çizgisi

**Görev 4.4.2 — HandRowView.swift**
- El numarası ve tarih
- Her oyuncu puanı (baraj/bitirme ikonu ile)
- "Kim girdi" bilgisi (küçük metin, gri)
- "Düzenle" butonu → HandEditView
- Swipe to delete (grup kurucusu veya girenin kendisi)

**Görev 4.4.3 — HandEditView.swift**
- HandEntryFormView ile aynı, mevcut değerler dolu
- API: `hands/update`
- Kaydet → listeyi güncelle

---

### 4.5 Canlı Skor (Polling)

**Görev 4.5.1 — SyncService entegrasyonu**
- GameDetailView açıkken timer başlar
- Her 5 saniyede `/games/since` çağrılır
- Değişiklik varsa: oyun ve eller yeniden çekilir
- UI smooth güncellenir (animasyonlu)
- Ekran kapanınca timer durur

**Görev 4.5.2 — Değişiklik bildirimi (opsiyonel)**
- Başkası el girdiğinde push notification
- "Doğan 4. eli girdi — Cumartesi Grubu"
- iOS APNs entegrasyonu gerekir
- Önce polling, sonra push notification eklenebilir

---

### 4.6 Oyun Sonu Ekranı

**Görev 4.6.1 — GameOverView.swift**
- Büyük "Oyun Bitti!" başlığı
- Kazanan vurgusu (sarı/altın rengi)
- Final skorlar tablosu
- Tüm eller özeti (kaç el oynandı, ortalama puan)
- "Yeni Oyun" butonu
- "Grup Ana Sayfası" butonu
- Basit konfeti animasyonu (opsiyonel)

---

## FAZ 5 — İstatistik ve Kurallar

> **Süre:** 1 hafta

---

### 5.1 İstatistikler Ekranı

**Görev 5.1.1 — StatsView.swift**
- Grup seçici (birden fazla grupta üyeyse)
- Zaman filtresi: Bu Ay / Bu Yıl / Tüm Zamanlar
- KPI kartları (toplam oyun, eşli/tekli dağılım)
- Oyuncu listesi

**Görev 5.1.2 — PlayerStatCardView.swift**
- Ad ve üyelik bilgisi
- Kazanma sayısı + oran
- Toplam el, ortalama net puan
- Baraj / Bitirme sayıları
- "?" butonu → metrik açıklama popup

**Görev 5.1.3 — En İyi Eşleşme Bölümü**
- En çok karşılaşan iki takım
- Kazanma oranı çubuğu

---

### 5.2 Kurallar Ekranı

**Görev 5.2.1 — RulesView.swift**
- API: `rules/list` (grup bağımsız)
- Sıralı madde listesi
- Yükleme sırasında skeleton loader
- Admin girişliyse "Düzenle" butonu görünür

---

## FAZ 6 — Admin ve Yönetim

> **Süre:** 1 hafta  
> **Not:** Admin panel yalnızca uygulamayı yöneten kişi için.

---

### 6.1 Admin Girişi

**Görev 6.1.1 — AdminLoginView.swift**
- Kullanıcı adı + şifre (mevcut sistem)
- API: `admin/login`
- Token Keychain'e
- Tab bar'da Admin sekmesi aktif olur

---

### 6.2 Admin Paneli

**Görev 6.2.1 — AdminPanelView.swift**
- Takım Yönetimi
- Kural Yönetimi
- Tüm Oyunlar (silme)
- Çıkış butonu

**Görev 6.2.2 — Takım Yönetimi**
- Liste: TeamManagementView
- Yeni takım formu
- Silme (swipe)

**Görev 6.2.3 — Kural Yönetimi**
- Liste: RuleManagementView
- Sıralama (drag & drop)
- Yeni kural / düzenle / sil

**Görev 6.2.4 — Tüm Oyunlar**
- Grup filtreli oyun listesi
- El silme, oyun silme

---

## FAZ 7 — Cilalama ve Test

> **Süre:** 1–2 hafta

---

### 7.1 UI/UX Cilalama

**Görev 7.1.1 — Loading durumları**
- Her API isteğinde skeleton veya spinner
- Butonlar yüklenirken disabled + spinner

**Görev 7.1.2 — Hata durumları**
- Ağ bağlantısı yok → banner + retry butonu
- Sunucu hatası → alert
- 401 → otomatik çıkış + login ekranı

**Görev 7.1.3 — Boş durumlar (Empty States)**
- Hiç oyun yok → illüstrasyon + "İlk oyunu başlat" butonu
- Hiç üye yok → "Kodu paylaş" yönlendirmesi
- İstatistik yok → "Henüz tamamlanan oyun yok"

**Görev 7.1.4 — Animasyonlar**
- Sayfa geçişleri (slide, fade)
- El kaydedilince liste animasyonu
- Skor güncelleme animasyonu (sayı değişirken)

**Görev 7.1.5 — Dark mode**
- iOS dark mode desteği (Assets.xcassets renk tanımları)

---

### 7.2 Test

**Görev 7.2.1 — Unit testler (GameLogicService)**
- [ ] Eşli mod puan hesaplama — tüm kombinasyonlar
- [ ] Tekli mod puan hesaplama
- [ ] Krupiye rotasyonu (eşli ve tekli)
- [ ] Kazanan belirleme (eşitlik dahil)
- [ ] Oyun tamamlama koşulu

**Görev 7.2.2 — Gerçek cihaz testleri**
- [ ] iPhone SE (küçük ekran)
- [ ] iPhone 15 Pro (büyük ekran)
- [ ] iPad (opsiyonel)
- [ ] Zayıf bağlantı (airplane mode geçişi)
- [ ] Uygulama arka plana → öne gelme

**Görev 7.2.3 — Çok kullanıcılı test**
- 4 farklı telefon ile aynı gruba gir
- Biri el girer → diğerleri görür mü? (polling)
- Aynı anda iki kişi el girerse ne olur? (conflict)

**Görev 7.2.4 — App Store gereksinimleri kontrol**
- [ ] "Hesabımı Sil" işlevi çalışıyor mu
- [ ] Kişisel veri toplanmıyor mu (Privacy manifest)
- [ ] Crash yok (Xcode Instruments)

---

## FAZ 8 — App Store Yayını

> **Süre:** 1 hafta

---

### 8.1 Apple Developer Hesabı

**Görev 8.1.1 — Hesap gereksinimleri**
- Apple Developer Program üyeliği (yıllık $99 / ~3.200 TL)
- Bundle ID kayıt: `com.[isim].okey101`
- App ID oluşturma

---

### 8.2 App Store Görselleri

**Görev 8.2.1 — Uygulama ikonu**
- 1024×1024 px PNG (şeffaf arka plan yok)
- Basit, okunabilir tasarım
- Tüm boyutlar Xcode tarafından üretilir

**Görev 8.2.2 — Ekran görüntüleri**
- iPhone 6.7" (iPhone 15 Pro Max boyutu) — zorunlu
- iPhone 5.5" (iPhone 8 Plus boyutu) — zorunlu
- En az 3, en fazla 10 görsel
- Önerilen ekranlar:
  1. Ana ekran — grup listesi
  2. Oyun detayı — canlı skor
  3. El giriş formu
  4. İstatistikler

---

### 8.3 App Store Connect

**Görev 8.3.1 — Uygulama bilgileri**
- Ad: "Okey 101 Yazboz"
- Alt başlık: "Grup Skor Takibi"
- Kategori: Eğlence veya Utility
- Fiyat: Ücretsiz
- Yaş sınırı: 4+

**Görev 8.3.2 — Açıklama metni (Türkçe)**
```
Okey 101 Yazboz, arkadaş gruplarının Okey 101 oyunlarını 
kolayca takip etmesini sağlar.

• Grup oluştur, arkadaşlarını davet et
• El puanlarını birlikte girin
• Canlı skor güncellemeleri
• Detaylı oyuncu istatistikleri
• Grup gizliliği — sadece üyeler görebilir
```

**Görev 8.3.3 — Gizlilik politikası**
- Basit bir sayfa yeterli
- "Kişisel veri (ad, e-posta, konum vb.) toplamıyoruz"
- Yalnızca lakap ve oyun puanları saklanır
- Veriler kişisel sunucuda tutulur

**Görev 8.3.4 — Build yükleme**
- Xcode → Product → Archive
- App Store Connect'e yükle (Xcode veya Transporter)
- TestFlight ile önce beta test (isteğe bağlı)
- Review'a gönder (1-3 iş günü onay süresi)

---

## Özet Tablo

| Faz | İçerik | Süre | Öncelik |
|-----|--------|------|---------|
| 1 | Backend (DB + API güncellemeleri) | 2 hafta | 🔴 Kritik |
| 2 | iOS altyapı (proje, network, modeller) | 2 hafta | 🔴 Kritik |
| 3 | Kullanıcı & Grup sistemi | 2 hafta | 🔴 Kritik |
| 4 | Oyun & El yönetimi | 3 hafta | 🔴 Kritik |
| 5 | İstatistik & Kurallar | 1 hafta | 🟡 Önemli |
| 6 | Admin paneli | 1 hafta | 🟢 İkincil |
| 7 | Cilalama & Test | 1–2 hafta | 🟡 Önemli |
| 8 | App Store yayını | 1 hafta | 🔴 Kritik |
| **TOPLAM** | | **13–15 hafta** | |

---

## Bağımlılık Sırası

```
FAZ 1 (Backend)
  └─ FAZ 2 (iOS Altyapı)
       └─ FAZ 3 (Kullanıcı/Grup)
            └─ FAZ 4 (Oyun/El)
                 ├─ FAZ 5 (İstatistik)
                 ├─ FAZ 6 (Admin)
                 └─ FAZ 7 (Test)
                      └─ FAZ 8 (App Store)
```

Her faz bir öncekine bağımlıdır. Paralel çalışılamaz.

---

## Riskler ve Önlemler

| Risk | Olasılık | Önlem |
|------|---------|-------|
| App Store reddi | Düşük | "Hesap sil" özelliği ekle, gizlilik politikası hazırla |
| Backend uyumsuzluk | Orta | FAZ 1'de Postman testlerini atla |
| Polling performansı | Düşük | 5s yeterli, gerekirse 10s'ye çık |
| Türkçe karakter sorunu | Düşük | utf8mb4 mevcut, iOS Codable otomatik çözer |
| Çoklu kullanıcı çakışması | Orta | `hand_exists` (409) hatası yakala, kullanıcıya bildir |
| cPanel SSL sertifikası | Düşük | cPanel'den Let's Encrypt aktif et |
