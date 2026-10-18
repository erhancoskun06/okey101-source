# Okey 101 Yazboz — API Dokümantasyonu

> Mevcut PHP backend ile iOS uygulaması arasındaki tüm iletişim noktaları.  
> Base URL: `https://[sunucu]/api.php`

---

## 1. Genel Yapı

### İstek Formatı
- Tüm POST istekleri: `Content-Type: application/json`
- GET istekleri: Query string parametreleri

### Yanıt Formatı
```json
// Başarı
{ "ok": true, ...ek alanlar... }

// Hata
{ "error": "error_code", "message": "Hata açıklaması" }
```

### HTTP Durum Kodları
| Kod | Anlam |
|-----|-------|
| 200 | Başarılı |
| 400 | Geçersiz istek / eksik alan |
| 401 | Kimlik doğrulama gerekli |
| 403 | Yetkisiz (CSRF veya izin) |
| 404 | Kaynak bulunamadı |
| 409 | Çakışma (duplicate el) |
| 500 | Sunucu hatası |

---

## 2. Kimlik Doğrulama

### Admin Girişi
```
POST /api.php?r=admin/login
```
**İstek:**
```json
{
  "user": "admin",
  "pass": "şifre"
}
```
**Yanıt:**
```json
{
  "ok": true,
  "token": "bearer_token_string",
  "csrf": "csrf_token"
}
```
- Token 30 gün geçerlidir
- iOS uygulamasında Keychain'de sakla

### Oturum Kontrolü
```
GET /api.php?r=admin/me
Authorization: Bearer {token}
```
**Yanıt:**
```json
{ "ok": true, "csrf": "csrf_token" }
```

### Çıkış
```
POST /api.php?r=admin/logout
Authorization: Bearer {token}
```

### Admin Endpoint'leri için Header
```
Authorization: Bearer {token}
X-CSRF-Token: {csrf}
```

> iOS uygulamasında admin işlemleri için her istekte bu iki header gönderilmeli.

---

## 3. Takımlar

### Takım Listesi
```
GET /api.php?r=teams/list
```
**Yanıt:**
```json
{
  "ok": true,
  "teams": [
    {
      "id": 1,
      "name": "Takım Adı",
      "p1": "Oyuncu1",
      "p2": "Oyuncu2",
      "created_at": "2025-01-15 10:30:00"
    }
  ]
}
```

### Takım Oluştur (Admin)
```
POST /api.php?r=teams/create
Authorization: Bearer {token}
X-CSRF-Token: {csrf}
```
**İstek:**
```json
{
  "name": "Takım Adı",
  "p1": "Oyuncu1",
  "p2": "Oyuncu2"
}
```
**Yanıt:**
```json
{ "ok": true, "id": 123 }
```

---

## 4. Oyunlar

### Oyun Oluştur

```
POST /api.php?r=games/create
```

**Eşli Mod İsteği:**
```json
{
  "mode": "team",
  "hand_limit": 11,
  "dealer_start": 1,
  "teamA_id": null,
  "teamB_id": null,
  "teamA_name": "A Takımı",
  "teamB_name": "B Takımı",
  "p1": "Ali",
  "p2": "Veli",
  "p3": "Ayşe",
  "p4": "Fatma"
}
```

**Tekli Mod İsteği:**
```json
{
  "mode": "solo",
  "players_count": 3,
  "hand_limit": 11,
  "dealer_start": 1,
  "p1": "Ali",
  "p2": "Veli",
  "p3": "Ahmet",
  "p4": ""
}
```

**Yanıt:**
```json
{ "ok": true, "id": 456 }
```

**Notlar:**
- `teamA_id` / `teamB_id`: Kayıtlı takım şablonu ID'si, kullanılmıyorsa `null`
- `players_count`: Yalnızca solo modda gereklidir (3 veya 4)
- 3 oyunculu solo'da `p4` boş bırakılabilir

---

### Oyun Listesi
```
GET /api.php?r=games/list
```
**Yanıt:**
```json
{
  "ok": true,
  "games": [
    {
      "id": 1,
      "created_at": "2025-01-15 10:00:00",
      "mode": "team",
      "players_count": 4,
      "teamA_name": "A Takımı",
      "teamB_name": "B Takımı",
      "p1": "Ali", "p2": "Veli", "p3": "Ayşe", "p4": "Fatma",
      "hand_limit": 11,
      "dealer_start": 1,
      "status": "open",
      "totalA": 120,
      "totalB": 95,
      "total1": 60, "total2": 60, "total3": 45, "total4": 50,
      "winner": null,
      "winner_player": null
    }
  ]
}
```

Son 500 oyun döndürülür (en yeniden eskiye).

---

### Oyun Detayı (Ellerle Birlikte)
```
GET /api.php?r=games/get&id=123
```
**Yanıt:**
```json
{
  "ok": true,
  "game": { ...oyun objesi... },
  "hands": [
    {
      "id": 1,
      "game_id": 123,
      "hand_no": 1,
      "p1_points": 45,
      "p2_points": 50,
      "p3_points": 60,
      "p4_points": 55,
      "baraj_p1": 0,
      "baraj_p2": 1,
      "baraj_p3": 0,
      "baraj_p4": 0,
      "finished_p1": 0,
      "finished_p2": 0,
      "finished_p3": 0,
      "finished_p4": 0,
      "teamA_finished": 1,
      "teamB_finished": 0,
      "teamA_points": -105,
      "teamB_points": 115,
      "created_at": "2025-01-15 10:05:00"
    }
  ]
}
```

---

### Oyun Sil (Admin)
```
POST /api.php?r=admin/games/delete
Authorization: Bearer {token}
X-CSRF-Token: {csrf}
```
**İstek:**
```json
{ "id": 123 }
```
**Yanıt:**
```json
{ "ok": true }
```

> Oyun silindiğinde tüm elleri de silinir (CASCADE).

---

## 5. Eller

### El Kaydet
```
POST /api.php?r=hands/create
```
**İstek:**
```json
{
  "game_id": 123,
  "hand_no": 1,
  "p1_points": 45,
  "p2_points": 50,
  "p3_points": 60,
  "p4_points": 55,
  "baraj_p1": 0,
  "baraj_p2": 1,
  "baraj_p3": 0,
  "baraj_p4": 0,
  "finished_p1": 0,
  "finished_p2": 0,
  "finished_p3": 0,
  "finished_p4": 0,
  "teamA_finished": 1,
  "teamB_finished": 0
}
```
**Yanıt:**
```json
{ "ok": true }
```

**Davranış:**
- Takım/oyuncu puanlarını otomatik hesaplar
- Oyun toplamlarını yeniden hesaplar
- El sınırına ulaşıldıysa oyunu tamamlar

**Olası Hatalar:**
- `game_completed`: Oyun zaten tamamlanmış
- `hand_exists`: Bu el numarası zaten mevcut

---

### El Güncelle
```
POST /api.php?r=hands/update
```
**İstek:**
```json
{
  "id": 456,
  "game_id": 123,
  "hand_no": 1,
  "p1_points": 50,
  ...aynı alanlar...
}
```
**Yanıt:**
```json
{ "ok": true }
```

**Davranış:**
- El güncellendikten sonra tüm oyun toplamları yeniden hesaplanır
- Oyun durumu değişebilir (tamamlanmış → açık veya tersi)

---

### El Sil (Admin)
```
POST /api.php?r=admin/hands/delete
Authorization: Bearer {token}
X-CSRF-Token: {csrf}
```
**İstek:**
```json
{
  "id": 456,
  "game_id": 123
}
```
**Yanıt:**
```json
{ "ok": true }
```

---

## 6. Kurallar

### Kural Listesi
```
GET /api.php?r=rules/list
```
**Yanıt:**
```json
{
  "ok": true,
  "rules": [
    {
      "id": 1,
      "text": "Kural metni...",
      "sort_order": 0
    }
  ]
}
```

### Kural Ekle (Admin)
```
POST /api.php?r=admin/rules/create
```
**İstek:**
```json
{
  "text": "Kural metni (max 500 karakter)",
  "sort_order": 0
}
```

### Kural Güncelle (Admin)
```
POST /api.php?r=admin/rules/update
```
**İstek:**
```json
{
  "id": 1,
  "text": "Güncellenmiş metin",
  "sort_order": 1
}
```

### Kural Sil (Admin)
```
POST /api.php?r=admin/rules/delete
```
**İstek:**
```json
{ "id": 1 }
```

---

## 7. İstatistikler

### Oyuncu İstatistikleri
```
GET /api.php?r=stats/players&range=all
```

**range Seçenekleri:** `all`, `year`, `month`

**Yanıt:**
```json
{
  "ok": true,
  "range": "all",
  "games_considered": 42,
  "players": [
    {
      "name": "Ali",
      "games_total": 10,
      "games_completed": 8,
      "games_open": 2,
      "wins": 3,
      "win_rate": 37.5,
      "hands_total": 88,
      "raw_points": 4400,
      "net_points": 2200,
      "avg_hand_raw": 50.0,
      "avg_hand_net": 25.0,
      "baraj_count": 3,
      "finished_count": 2,
      "team_finished_hands": 4,
      "team_games": 8,
      "solo_games": 0,
      "team_wins": 3,
      "solo_wins": 0
    }
  ]
}
```

---

## 8. Hata Kodları Referansı

| Kod | HTTP | Açıklama |
|-----|------|----------|
| `not_found` | 404 | Kaynak bulunamadı |
| `missing_fields` | 400 | Zorunlu alan eksik |
| `invalid` | 400 | Geçersiz veri formatı |
| `unauthorized` | 401 | Kimlik doğrulama gerekli |
| `csrf` | 403 | CSRF token uyuşmazlığı |
| `game_completed` | 400 | Tamamlanan oyuna el eklenemez |
| `hand_exists` | 409 | Bu el numarası zaten var |
| `bad_json` | 400 | Geçersiz JSON formatı |

---

## 9. iOS Networking Notları

### Token Yönetimi
```swift
// Keychain'e kaydet
KeychainService.save(key: "okey101_token", value: token)
KeychainService.save(key: "okey101_csrf", value: csrf)

// Her admin isteğinde ekle
var request = URLRequest(url: url)
request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
request.setValue(csrf, forHTTPHeaderField: "X-CSRF-Token")
```

### Retry Stratejisi
- 401 alındığında → yeniden giriş yap
- 403 alındığında → `/admin/me` ile CSRF yenile, tekrar dene
- 500 alındığında → kullanıcıya hata göster, tekrar deneme

### Offline Durum
- El girişleri lokal queue'da bekletilebilir
- Senkronizasyon açık bağlantıda yapılır
- Conflict: `hand_exists` → zaten senkronize, görmezden gel

### Koltuk Düzeni (Seating)
- Web uygulamasında localStorage'da saklanıyor
- iOS'ta UserDefaults veya Core Data'da sakla
- Key: `okey101_seat_{gameId}` → "1,3,2,4" formatında
- Krupiye rotasyonu için kritik
