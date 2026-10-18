# Okey 101 Yazboz — iOS Uygulama Dokümantasyonu

Bu klasör, mevcut web uygulamasının iOS'a taşınması için hazırlanmış kapsamlı teknik dokümantasyonu içerir.

---

## Dosyalar

| Dosya | İçerik |
|-------|--------|
| [01-OYUN-KURALLARI.md](01-OYUN-KURALLARI.md) | Oyun kuralları, puanlama formülleri, kazanan belirleme, istatistik metrikleri |
| [02-VERI-MODELI.md](02-VERI-MODELI.md) | Veritabanı şeması, tablo yapıları, ilişkiler, Core Data önerileri |
| [03-API-DOKUMANI.md](03-API-DOKUMANI.md) | Tüm API endpoint'leri, istek/yanıt formatları, hata kodları |
| [04-EKRANLAR-VE-AKIS.md](04-EKRANLAR-VE-AKIS.md) | Ekran tasarımları, navigasyon, kullanıcı akışı diyagramları |
| [05-IOS-UYGULAMA-PLANI.md](05-IOS-UYGULAMA-PLANI.md) | Teknik mimari, SwiftUI proje yapısı, geliştirme sprint planı |
| [06-KRITIK-OYUN-MANTIGI.md](06-KRITIK-OYUN-MANTIGI.md) | Kritik hesaplama kuralları, test senaryoları, hata durumları |

---

## Hızlı Başvuru

### Puan Formülü
```
Eşli:  Takım Net = (P1 + P2) - 100*(Baraj_A + Baraj_B) - 100*Takım_Bitirdi
Tekli: Oyuncu Net = Ham - 100*Baraj - 100*Bitirdi
```

### API Base URL
```
https://[SUNUCU]/api.php?r=[endpoint]
```

### Oyun Modları
- **Eşli (team):** 4 oyuncu, 2 takım × 2 kişi
- **Tekli (solo):** 3 veya 4 oyuncu, bireysel yarışma

### Kazanma Koşulu
**Düşük puan kazanır.** Oyun el sınırına ulaşınca biter.

---

## Notlar

- Sunucu PHP backend'i olduğu gibi kullanılmaya devam eder
- iOS uygulaması yalnızca mevcut API'yi tüketir
- Tüm iş mantığı sunucu tarafında mevcuttur
- Görsel tasarım tamamen yenilenebilir, mantık aynı kalmalıdır
- Türkçe dil desteği zorunludur
