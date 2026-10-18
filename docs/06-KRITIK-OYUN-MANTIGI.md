# Okey 101 Yazboz — Kritik Oyun Mantığı Referansı

> Bu dosya, iOS geliştirmesinde hata yapılmaması için en kritik hesaplama ve mantık kurallarını özetler.

---

## 1. MUTLAKA DOĞRU UYGULANMASI GEREKEN KURALLAR

### ⚠️ Kural 1: Puan Hesaplama Formülü

Her eldin net puanı şu şekilde hesaplanır:

**Eşli Mod — Takım Puanı:**
```
Takım Net = (P1_Ham + P2_Ham) - 100*(P1_Baraj + P2_Baraj) - 100*Takım_Bitirdi
```

**Tekli Mod — Oyuncu Puanı:**
```
Oyuncu Net = Ham_Puan - 100*Baraj - 100*Bitirdi
```

> Negatif sonuçlar geçerlidir. Ceza puanları **çıkarılır** (eklenMEZ).

---

### ⚠️ Kural 2: Takım Bitirdi vs. Bireysel Bitirdi

| Bayrak | Mod | Uygulama |
|--------|-----|----------|
| `baraj_p1` ... `baraj_p4` | Her iki mod | Bireysel oyuncuya -100 |
| `finished_p1` ... `finished_p4` | YALNIZCA Tekli | Bireysel oyuncuya -100 |
| `teamA_finished` | YALNIZCA Eşli | Takıma -100 (oyuncu başına değil) |
| `teamB_finished` | YALNIZCA Eşli | Takıma -100 (oyuncu başına değil) |

Eşli modda `finished_p*` alanları kullanılmaz, `teamA/B_finished` kullanılır.

---

### ⚠️ Kural 3: Her El Sonrası TAM YENIDEN HESAPLAMA

El eklendiğinde veya düzenlendiğinde sadece o elin farkı eklenmez — **tüm eller sıfırdan toplanır**:

```
total = 0
for each hand (sorted by hand_no ASC):
    total += hand.net_score
```

Bu yaklaşım düzenleme sonrası tutarlılığı garantiler.

---

### ⚠️ Kural 4: Krupiye Rotasyonu (Eşli Mod)

Koltuk düzeni dairesel rotasyonu belirler:

```
Varsayılan koltuk pozisyonları:
  Alt    = P1
  Üst    = P2
  Sağ    = P3
  Sol    = P4

Rotasyon sırası (saat yönü tersi):
  Koltuk 1 (alt) → Koltuk 3 (sağ) → Koltuk 2 (üst) → Koltuk 4 (sol) → ...

Formül:
  seatOrder = [1, 3, 2, 4] (varsayılan)
  dealerIndex = (başlangıç_indeksi + el_sayısı) % 4
  krupiye = seatOrder[dealerIndex]
```

Kullanıcı koltuk düzenini değiştirebilir. Değiştirilen düzen kaydedilmeli ve rotasyonda kullanılmalıdır.

---

### ⚠️ Kural 5: Oyun Tamamlama Koşulu

```
if hands.count >= game.hand_limit:
    game.status = "completed"
    # Kazananı belirle
```

Tamamlanan oyuna YENİ el eklenemez. Mevcut eller düzenlenebilir (admin).

---

### ⚠️ Kural 6: Kazanan Belirleme

**Eşli Mod:** `totalA <= totalB` ise A takımı kazanır (eşitlikte A kazanır)

**Tekli Mod:** En düşük toplam puana sahip oyuncu kazanır.  
Eşitlikte: Düşük oyuncu indeksi kazanır (P1 > P2 > P3 > P4)

---

## 2. EL GIRIŞ FORMU KURALLARI

### Zorunlu Alanlar
- Her aktif oyuncu için puan girişi (0 dahil geçerli)
- Boş bırakılamaz
- Sayısal değer olmalı

### Bayrak Kombinasyonları
- Baraj + Bitirdi aynı anda seçilebilir (tekli mod)
- Eşli modda `takımA_bitirdi` ve `takımB_bitirdi` aynı anda SEÇİLEMEZ
- Her elde maksimum bir takım bitebilir

### Puan Aralığı
- Teorik minimum: yok (negatife gidebilir)
- Teorik maksimum: yok
- Pratikte: 0-101 arası olur (oyun kuralı gereği)

---

## 3. KOLTUK DÜZENİ SAKLAMA

Koltuk düzeni her oyun için ayrı saklanmalıdır:

```
key: "seat_order_\(gameId)"
value: [1, 3, 2, 4]  // integer array
```

- Oyun oluşturulduğunda varsayılan veya kullanıcı seçimi kaydedilir
- Oyun detayı ekranında bu değer kullanılarak krupiye hesaplanır
- Değer değiştirilemez (oyun başladıktan sonra)

---

## 4. OYUNCU ADLARI VE İSTATİSTİKLER

### Ad Eşleştirme
- İstatistikler oyuncu adlarına göre birleştirilir
- "Ali" ve "ali" **farklı** oyunculardır
- Büyük/küçük harf duyarlıdır

### Validasyon
- Ad uzunluğu: 1-80 karakter
- Boş olamaz
- Özel karakter kısıtlaması yok (Türkçe karakterler dahil)

---

## 5. API ÇAĞRI SIRASI (Oyun Oluşturma)

```
1. GET /teams/list  →  Kayıtlı takımları yükle (opsiyonel)
2. Kullanıcı formu doldurur
3. POST /games/create  →  Oyun oluştur
4. Yanıttaki game.id ile → Oyun Detayı ekranına git
5. Koltuk düzenini lokal olarak kaydet
```

---

## 6. API ÇAĞRI SIRASI (El Girişi)

```
1. GET /games/get&id=X  →  Mevcut durum
2. Kullanıcı el puanlarını girer
3. POST /hands/create  →  El kaydet
4. GET /games/get&id=X  →  Güncel durumu çek (veya lokal güncelle)
5. Tamamlandıysa → Oyun Sonu göster
```

---

## 7. HATA DURUMLARI

| Hata | Ne Yapılmalı |
|------|-------------|
| `game_completed` (400) | "Oyun zaten tamamlandı" alert → Oyun sonu ekranı |
| `hand_exists` (409) | "Bu el zaten girilmiş" → `hand_no` düzelt |
| `unauthorized` (401) | Giriş ekranına yönlendir |
| `not_found` (404) | "Oyun bulunamadı" → Ana ekrana dön |
| Ağ hatası | "Bağlantı yok" + Tekrar dene butonu |

---

## 8. LOKAL HESAPLAMA vs. SUNUCU HESAPLAMA

iOS uygulamasında puan hesaplaması **iki yerde** yapılabilir:

### Seçenek A: Sunucu Yetkili (Önerilen)
- El kaydedilir → Sunucu hesaplar → Güncel veri çekilir
- Avantaj: Tek kaynak, tutarlılık
- Dezavantaj: Her el için 2 API isteği

### Seçenek B: Lokal Hesaplama + Senkronizasyon
- El kaydedilir → Lokal hesapla → UI güncelle → Arka planda API
- Avantaj: Anlık tepki
- Dezavantaj: Senkronizasyon riski

**Öneri:** Seçenek A ile başla. Performans sorunu olursa lokal önizleme ekle.

---

## 9. TEST SENARYOLARI

Geliştirirken aşağıdaki senaryoları test et:

### Senaryo 1: Negatif Puan
```
P1 = 0 puan, baraj = evet, bitirdi = evet (tekli)
Beklenen: 0 - 100 - 100 = -200
```

### Senaryo 2: Takım Bitirme
```
P1 = 30, P2 = 40, baraj yok
A Takımı Bitirdi = Evet
Beklenen: (30 + 40) - 0 - 100 = -30
```

### Senaryo 3: Çoklu Baraj
```
P1 = 50, baraj = evet
P2 = 60, baraj = evet
A Takımı Bitirdi = Hayır
Beklenen: (50 + 60) - 100 - 100 - 0 = -90
```

### Senaryo 4: Krupiye Rotasyonu
```
Koltuk düzeni: [1, 3, 2, 4]
Başlangıç krupiyesi: P1 (index 0)
El 1 → Krupiye: P1 (index 0)
El 2 → Krupiye: P3 (index 1)
El 3 → Krupiye: P2 (index 2)
El 4 → Krupiye: P4 (index 3)
El 5 → Krupiye: P1 (index 0) [döngü]
```

### Senaryo 5: Kazanan Belirleme (Eşitlik)
```
A Takımı toplam: 150
B Takımı toplam: 150
Beklenen kazanan: A Takımı (eşitlikte A kazanır)
```

### Senaryo 6: 3 Oyunculu Tekli
```
P1 = 80
P2 = 45, baraj = evet
P3 = 70
P4 = (kullanılmıyor)
Beklenen: P1=80, P2=-55, P3=70
Kazanan: P2 (en düşük)
```
