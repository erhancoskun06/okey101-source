# Okey 101 Yazboz — Oyun Kuralları ve Puanlama Sistemi

> Bu dosya, web uygulamasından aynen alınan oyun mantığını açıklar.  
> iOS uygulaması bu mantığı birebir uygulamalıdır.

---

## 1. Oyun Hakkında

Okey 101 Yazboz, **düşük puan kazanma** prensibine dayalı bir Türk kağıt oyununun puan takip uygulamasıdır.

### Oyun Modları

| Mod | Oyuncu Sayısı | Takım Yapısı |
|-----|--------------|--------------|
| **Eşli (Team)** | 4 | 2 takım × 2 oyuncu |
| **Tekli (Solo)** | 3 veya 4 | Bireysel yarışma |

---

## 2. El Puanlama Kuralları

### 2.1 Temel Formül

#### Eşli Mod — Takım Puanı (el başına)

```
Takım Puanı = (Oyuncu A Puanı + Oyuncu B Puanı)
              - 100 × (A_Baraj + B_Baraj)
              - 100 × Takım_Bitirdi
```

#### Tekli Mod — Bireysel Puan (el başına)

```
Oyuncu Puanı = Ham Puan
               - 100 × Baraj
               - 100 × Bitirdi
```

### 2.2 Bayraklar (Flags)

#### Baraj
- Oyuncu elden çıkmayı deneyip başarısız olduğunda uygulanır
- Ceza: **-100 puan** (o el için)
- Eşli ve Tekli modda geçerlidir

#### Bitirdi (Tekli Mod)
- Oyuncu eli başarıyla tamamladığında uygulanır
- Ceza: **-100 puan**
- Yalnızca **Tekli modda** vardır
- Baraj ile birlikte aynı anda seçilebilir

#### Takım Bitirdi (Eşli Mod)
- Bir takımın her iki oyuncusu da eli tamamladığında uygulanır
- Ceza: **-100 puan** (takıma, oyuncu başına değil)
- Yalnızca **Eşli modda** vardır
- Her el için üç seçenek: "A Takımı Bitirdi", "B Takımı Bitirdi", "Hiçbiri"

### 2.3 Puan Örnekleri

**Eşli Mod Örneği:**
```
P1 = 45 puan, baraj yok
P2 = 50 puan, baraj var
A Takımı Bitirdi = Evet

A Takımı El Puanı = (45 + 50) - 100×1 - 100×1 = 95 - 200 = -105
```

**Tekli Mod Örneği:**
```
P1 = 60 puan, baraj yok, bitirmedi  →  60
P2 = 55 puan, baraj var, bitirdi    →  55 - 100 - 100 = -145
P3 = 70 puan, baraj yok, bitirmedi  →  70
```

> Negatif puanlar geçerlidir ve stratejik olarak avantaj sağlar.

---

## 3. Kümülatif Puanlama

Her el sonunda puanlar **toplanır**:

```
El 1 sonrası: A Takımı = -105
El 2 sonrası: A Takımı = -105 + 80 = -25
El 3 sonrası: A Takımı = -25 + 120 = 95
...
```

Oyun, yapılandırılan **el sayısına** (varsayılan: 11) ulaşıldığında biter.

---

## 4. Kazanan Belirleme

### Eşli Mod
- **Düşük toplam puana sahip takım** kazanır
- Örnek: A Takımı = 250, B Takımı = 280 → **A Takımı kazanır**

### Tekli Mod
- **En düşük toplam puana sahip oyuncu** kazanır
- Eşitlik durumunda: düşük indeksli oyuncu kazanır (P1 > P2 > P3 > P4)

---

## 5. Krupiye (Dealer) Rotasyonu

### Eşli Mod — Koltuk Düzenine Göre
Masada koltuklar dairesel olarak atanır. Krupiye **saat yönünün tersine** döner:

```
Varsayılan koltuk sırası: 1 → 3 → 2 → 4 → 1 → ...
```

Koltuk düzeni oyun başında kullanıcı tarafından ayarlanabilir ve kaydedilir.

### Tekli Mod — Oyuncu Sırasına Göre
```
3 Oyuncu: 1 → 2 → 3 → 1 → ...
4 Oyuncu: 1 → 2 → 3 → 4 → 1 → ...
```

### Başlangıç Krupiyesi
- Oyun kurulumunda seçilir (1-4 arası)
- Varsayılan: rastgele veya P1

---

## 6. El Sayısı Sınırı

- Varsayılan: **11 el**
- Aralık: 1 ile 99 arasında
- Oyun başında yapılandırılır, sonradan değiştirilemez
- `eller.count >= el_sayisi_siniri` olduğunda oyun otomatik kapanır

---

## 7. Özel Durumlar

### 7.1 Negatif Toplam
- Birden fazla baraj ve/veya bitirme cezası biriktiğinde toplam puan negatife düşebilir
- Bu geçerlidir ve sistem bunu destekler

### 7.2 Tamamlanan Oyun
- El sınırına ulaşıldığında oyun `completed` (tamamlandı) durumuna geçer
- Tamamlanmış oyuna yeni el eklenemez
- Admin, önceki elleri düzenleyebilir/silebilir

### 7.3 Oyuncu Adı
- Adlar en fazla 80 karakter
- Büyük/küçük harf duyarlıdır (istatistiklerde)
- Aynı ad farklı oyunlarda = aynı oyuncu (istatistik birleştirmesi için)

### 7.4 Puanı Sıfır Olan Oyuncu
- Geçerlidir (herhangi bir ceza yoksa)
- Sıfır puan bazen en iyi sonuçtur

---

## 8. İstatistik Metrikleri

Tamamlanan oyunlardan oyuncu bazında hesaplanır:

| Metrik | Açıklama | Formül |
|--------|----------|--------|
| Toplam Net | Tüm ellerden net puan toplamı | Σ(ham - cezalar) |
| Ortalama El (Net) | El başına ortalama net | toplam_net / el_sayısı |
| Ortalama El (Ham) | El başına ortalama ham | toplam_ham / el_sayısı |
| Kazanma Oranı | Kazanılan oyun yüzdesi | (kazanılan / tamamlanan) × 100 |
| Baraj Sayısı | Toplam baraj alınan el | Σ baraj_bayrakları |
| Bitirme Sayısı | Tekli modda bitirilen el | Σ bitirdi_bayrakları |
| Takım Bitirme | Eşli modda takım bitirilen el | Σ takım_bitirdi_bayrakları |

### Zaman Aralığı Filtreleri
- **Bu Ay**: Takvim ayı bazında
- **Bu Yıl**: Takvim yılı bazında  
- **Tüm Zamanlar**: Tüm veriler

---

## 9. Kurallar Listesi (Yönetici Tarafından Düzenlenir)

Uygulama içinde görüntülenecek kural metinleri yönetici panelinden düzenlenebilir. Kurallar bir veritabanında saklanır ve sıralama sırasına göre gösterilir. iOS uygulamasında bu kurallar API'den çekilip "Kurallar" ekranında listelenir.
