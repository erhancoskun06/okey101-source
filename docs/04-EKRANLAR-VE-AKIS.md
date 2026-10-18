# Okey 101 Yazboz — Ekranlar ve Uygulama Akışı

> iOS uygulamasında yer alacak tüm ekranlar, navigasyon ve kullanıcı akışı.

---

## 1. Ekran Haritası

```
TabBar veya Navigation Stack:
├── Ana Ekran (Dashboard)
│   ├── Yeni Oyun → Oyun Kurulum Sihirbazı
│   ├── Oyun Listesi → Oyun Detayı
│   └── İstatistikler
├── Kurallar
├── Admin (şifreli)
│   ├── Takım Yönetimi
│   ├── Kural Yönetimi
│   └── Oyun Yönetimi
└── Ayarlar (opsiyonel)
```

---

## 2. Ekran Detayları

### 2.1 Ana Ekran (Dashboard)

**Amaç:** Genel bakış ve hızlı erişim noktası

**Bileşenler:**

**Üst KPI Kartları:**
- Toplam Oyun Sayısı (all-time)
- En İyi Oyuncu (en düşük net puan, tüm zamanlar)
- Aktif Oyun Sayısı (status = 'open')

**Son Oyunlar Listesi (max 20):**
- Her satır: Tarih, mod (Eşli/Tekli), oyuncular, durum
- Eşli modda güç dengesi çubuğu (A vs B puan oranı)
- Tıklanınca → Oyun Detayı ekranı
- "Devam Et" butonu (oyun açıksa)

**Hızlı Eylemler:**
- "Yeni Oyun" butonu → Oyun Kurulum ekranı
- "Takımları Yönet" → Admin (giriş gerektirir)
- İstatistiklere link

**İstatistik Özeti:**
- Ortalama puan (tamamlanan oyunlar)
- Detaylı istatistiklere git linki

---

### 2.2 Oyun Kurulum Sihirbazı

**Amaç:** Yeni oyun oluşturma

#### Adım 1: Mod Seçimi
- İki büyük seçenek butonu: **Eşli** ve **Tekli**
- Seçilen mod vurgulanır
- "Devam" butonu

#### Adım 2: Oyun Ayarları
- **El Sayısı:** Sayısal giriş, +/- butonları (1-99, varsayılan 11)
- **Başlangıç Krupiyesi:** Segmented control (Rastgele / O1 / O2 / O3 / O4)
- "Devam" butonu

#### Adım 3A: Eşli Mod — Takım ve Oyuncu Kurulumu

**Takım A Bölümü:**
- Takım adı metin girişi
- "Kayıtlı Takım Yükle" Picker (API'den çekilen takım listesi)
- P1 adı, P2 adı

**Takım B Bölümü:**
- Takım adı metin girişi
- "Kayıtlı Takım Yükle" Picker
- P3 adı, P4 adı

**Koltuk Düzeni (Masayı Görsel Olarak):**
- Dairesel masa görseli
- Her koltukta oyuncu seçim picker'ı (P1/P2/P3/P4)
- Varsayılan: Alt=P1, Üst=P2, Sağ=P3, Sol=P4
- Sıfırla butonu
- Krupiye rotasyonu bu düzene göre belirlenir

**"Oyunu Başlat" butonu:**
- Validasyon: Tüm adlar dolu, koltuklar tekrarsız
- API çağrısı: POST /games/create
- Başarıda: Oyun Detayı ekranına git

#### Adım 3B: Tekli Mod — Oyuncu Kurulumu

- Oyuncu Sayısı: Segmented control (3 / 4)
- P1, P2, P3 adları (zorunlu)
- P4 adı (4 oyuncu seçildiyse zorunlu)
- "Oyunu Başlat" butonu

---

### 2.3 Oyun Detayı / El Girişi

**Amaç:** Aktif oyunun yönetimi ve el girişi

**Navigasyon başlığı:** Oyun adı + Tarih

#### Sol Panel / Üst Bölge (Özet):

**Eşli Modda:**
- A Takımı Kartı: Büyük toplam puan, oyuncu adları
- B Takımı Kartı: Büyük toplam puan, oyuncu adları
- Kazanma durumu vurgusu (düşük puan)

**Tekli Modda:**
- Her oyuncu için kart
- En düşük puan vurgulanır

**Durum Çubuğu:**
- Puan farkı
- Sıradaki Krupiye adı
- El sayacı (ör: "5/11")

#### Ana İçerik — El Giriş Formu (Oyun açıksa):

Başlık: "El [N] Puanları Gir"

**Her aktif oyuncu için:**
- Oyuncu adı etiketi
- Puan giriş alanı (sayısal klavye)
- Baraj toggle switch'i

**Tekli Modda ek:**
- "Bitirdi" toggle switch'i (her oyuncu için ayrı)

**Eşli Modda ek:**
- Takım tamamlama radio group:
  - A Takımı Bitirdi
  - B Takımı Bitirdi
  - Hiçbiri (varsayılan)

**Butonlar:**
- KAYDET (birincil, mavi)
- İPTAL (ikincil, gri) — yalnızca düzenleme modunda

#### Girilen Eller Listesi:

- Sondan başa doğru sıralı liste
- Her el hücresi:
  - El numarası
  - Puanlar özeti (oyuncu bazında)
  - Düzenle butonu
  - Sil butonu (yalnızca admin)
- Düzenleme: Aynı form, mevcut değerler doldurulmuş

#### Kurallar Bölümü (Collapsible):

- "Kuralları Göster/Gizle" butonu
- API'den çekilen kurallar listesi

---

### 2.4 Oyun Sonu Ekranı

**Amaç:** Oyun tamamlandığında sonuç gösterimi

**Bileşenler:**
- Büyük "Oyun Bitti" başlığı
- **Kazanan** vurgusu (konfeti animasyonu opsiyonel)
- Final skortablosu
- Tüm eller özeti
- "Yeni Oyun" butonu
- "Ana Menü" butonu

---

### 2.5 İstatistikler Ekranı

**Amaç:** Tüm oyunlardan toplanan oyuncu istatistikleri

**Filtre Çubuğu:**
- Segmented control: Bu Ay / Bu Yıl / Tüm Zamanlar

**KPI Kartları:**
- Toplam Oyun
- Eşli Oyun Sayısı
- Tekli Oyun Sayısı

**En İyi Eşleşme:**
- En çok karşılaşan takım ikilisi
- Kazanma oranı çubuğu

**Oyuncu Listesi / Grid:**
Her oyuncu için:
- Ad ve takım bilgisi
- Kazanma sayısı + Kazanma oranı (%)
- Toplam el sayısı
- Ortalama net puan / el
- Toplam net puan
- Baraj sayısı
- Bitirme sayısı (tekli)
- Takım bitirme sayısı (eşli)

**Metrik Açıklamaları:**
- Küçük info butonu → Modal/Tooltip ile açıklama

---

### 2.6 Kurallar Ekranı

**Amaç:** Oyun kurallarının görüntülenmesi

- API'den `/rules/list` çekilen liste
- Sıralı madde listesi görünümü
- salt okunur (yalnızca admin düzenleyebilir)
- Admin girişliyse "Düzenle" butonu görünür

---

### 2.7 Admin Ekranları

#### Admin Giriş
- Kullanıcı adı ve şifre
- POST /api.php?r=admin/login
- Token Keychain'e kaydedilir
- Başarıda admin paneline yönlendirilir

#### Admin Paneli (Admin Menu)
- Takım Yönetimi
- Kural Yönetimi
- Oyun Yönetimi (silme)

#### Takım Yönetimi
- Kayıtlı takımlar listesi
- "Yeni Takım Ekle" formu (ad + P1 + P2)
- Silme

#### Kural Yönetimi
- Kurallar listesi (sürükle-bırak sıralama)
- Her kurala: Düzenle / Sil butonu
- "Yeni Kural Ekle" formu
- Max 500 karakter

#### Oyun Yönetimi
- Tüm oyunlar listesi
- Her oyuna: Görüntüle / Sil butonu
- Oyun silme onay alert'i

---

## 3. Navigasyon Yapısı (Önerilen)

```
Tab Bar:
├── Tab 1: Ana (Dashboard icon)
├── Tab 2: Kurallar (book icon)
├── Tab 3: İstatistikler (chart icon)
└── Tab 4: Admin (gear icon) — şartlı: giriş yapılmışsa

Modal/Sheet:
├── Yeni Oyun Sihirbazı (Full Screen Modal)
├── El Giriş Formu (Bottom Sheet veya satır içi)
└── Admin Giriş (Modal Sheet)
```

---

## 4. Uygulama Akış Diyagramları

### 4.1 Yeni Oyun Akışı

```
Ana Ekran
    │
    └─ "Yeni Oyun" tıkla
         │
         ▼
    Mod Seçimi (Eşli/Tekli)
         │
         ▼
    Oyun Ayarları (El sayısı, Krupiye)
         │
         ▼
    [Eşli] → Takım/Oyuncu Kurulumu → Koltuk Düzeni
    [Tekli] → Oyuncu Sayısı → Oyuncu Adları
         │
         ▼
    Oyunu Başlat (API isteği)
         │
         ├── Hata → Alert göster
         └── Başarı → Oyun Detayı Ekranı
```

### 4.2 El Girişi Akışı

```
Oyun Detayı Ekranı
    │
    ├── [Oyun Açık] El Giriş Formu görünür
    │       │
    │       ├─ Puanları gir
    │       ├─ Bayrakları ayarla
    │       └─ "Kaydet" tıkla
    │               │
    │               ▼
    │         API: hands/create
    │               │
    │               ├── Hata → Alert
    │               └── Başarı → Ekranı yenile
    │                       │
    │                       ├── [El sınırı dolmadı] → Yeni el formu
    │                       └── [El sınırı doldu] → Oyun Sonu Ekranı
    │
    └── [Oyun Tamamlandı] → Sonuç görünümü
```

### 4.3 El Düzenleme Akışı

```
Oyun Detayı → Eller Listesi
    │
    └─ El hücresinde "Düzenle" tıkla
         │
         ▼
    Form açılır (mevcut değerler dolu)
         │
         ├─ Değerleri güncelle
         └─ "Kaydet" tıkla
                 │
                 ▼
           API: hands/update
                 │
                 ├── Hata → Alert
                 └── Başarı → Liste güncelle, form kapat
```

---

## 5. Durum Yönetimi (State Management)

### Global State
```
AppState:
├── currentUser: AdminUser? (nil = giriş yapılmamış)
├── isAdminLoggedIn: Bool
└── adminToken: String?
```

### Oyun State (Oyun Detayı ekranı)
```
GameDetailViewModel:
├── game: Game
├── hands: [Hand]
├── isLoading: Bool
├── isSubmitting: Bool
├── editingHand: Hand? (nil = yeni el formu)
├── seatOrder: [Int] (koltuk düzeni)
└── nextDealer: String (hesaplanan krupiye adı)
```

### Hesaplanan Değerler
```
// Krupiye hesaplaması (Eşli mod)
func nextDealer(seatOrder: [Int], handsCount: Int, dealerStart: Int) -> Int {
    let dealerIndex = (dealerStart - 1 + handsCount) % seatOrder.count
    return seatOrder[dealerIndex]
}

// Krupiye hesaplaması (Tekli mod)
func nextDealer(playersCount: Int, handsCount: Int, dealerStart: Int) -> Int {
    return ((dealerStart - 1 + handsCount) % playersCount) + 1
}
```

---

## 6. Ekran Geçiş Animasyonları (Öneriler)

| Geçiş | Animasyon |
|-------|-----------|
| Ana → Yeni Oyun | Modal slide up |
| Sihirbaz adım değişimi | Horizontal slide |
| Ana → Oyun Detayı | Push |
| Oyun Detayı → Oyun Sonu | Fade / confetti |
| Oyun Sonu → Ana | Pop to root |
| El kaydetme | Smooth scroll + yeni hücre animasyonu |

---

## 7. Boş Durumlar (Empty States)

| Durum | Gösterim |
|-------|----------|
| Hiç oyun yok | İllüstrasyon + "İlk oyunu başlat" butonu |
| İstatistik yok | "Henüz tamamlanan oyun yok" mesajı |
| Kural yok | "Kural eklenmemiş" mesajı |
| Takım yok | "Kayıtlı takım yok, ekle" butonu |
