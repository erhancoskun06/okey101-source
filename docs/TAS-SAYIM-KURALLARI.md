# Taş Sayım Kuralları (Okey 101)

Bu doküman, kamera ile çekilmiş taş dizilerinin **otomatik puan sayımında** uygulanacak kuralları tanımlar.

## 1. Tanımlar

- **Renk:** kırmızı (R), sarı (Y), siyah (K), mavi (B). Toplam 4 renk.
- **Sayı:** 1–13.
- **Okey (joker / ters taş):** Tahtada **ters duran** (yüzü görünmeyen) bir taş, yerine geçtiği taşın değerini alır. Görsel olarak sırtı (boş arka yüz) kameraya bakar. Sayım algoritması her ters taşı bir "wildcard" olarak kabul eder.
- **Geçerli grup:** En az **3 taş** içeren ve aşağıdaki iki şablondan birine uyan ardışık dizi.

## 2. Geçerli Grup Şablonları

### 2.1 Per (Run) — Ardışık sayı, aynı renk

- Tüm taşlar **aynı renkte**.
- Sayılar **ardışık ve artan** (örn. 5, 6, 7).
- Uzunluk **3–13**.
- "1" sadece **2'ye bağlanır** (1-2-3 başlangıcı). Sona eklenmez.

**Örnek:** Kırmızı 5 - Kırmızı 6 - Kırmızı 7 → `5+6+7 = 18`

### 2.2 Seri (Set) — Aynı sayı, farklı renk

- Tüm taşlar **aynı sayıda**.
- Renkler **birbirinden farklı** (en fazla 4 taş — 4 renk).
- Uzunluk **3–4**.

**Örnek:** Kırmızı 7 - Sarı 7 - Siyah 7 → `7+7+7 = 21`

## 3. Okey (Wildcard) Davranışı

Bir grup içindeki ters taş, gruptaki **kalan taşların şablonuna göre** değer alır:

- **Per içinde:** eksik olan ardışık sayıyı tutar.
  - Örn. K5 - [okey] - K7 → okey = K6 → toplam `5+6+7 = 18`
- **Seri içinde:** mevcut sayıyı tutar (renk önemli değil).
  - Örn. R7 - [okey] - K7 → okey = 7 → toplam `7+7+7 = 21`

### Çoklu Okey

Bir grupta birden fazla ters taş olabilir, **ancak**:
- En az **2 yüzü açık taş** olmalı ki şablon belirsizleşmesin.
- 3 taşlık grupta en fazla 1 okey, 4+ taşlık grupta en fazla 2 okey kabul edilir.

## 4. Sayım Algoritması (Yüksek Seviye)

1. Kameradan kare yakala.
2. OCR ile sayıları, renk örneklemesiyle renkleri tespit et. Ters taşları "boş yüz" olarak işaretle.
3. Taşları **yatay konumlarına göre** soldan sağa sırala (x koordinatı).
4. Ardışık taşları **gruplara** böl (taşlar arası boşluk eşiği aşılınca yeni grup).
5. Her grubu kontrol et:
   - Uzunluk < 3 → **sayma**.
   - Şablon eşleşirse (Per veya Seri, okey kuralları dahil) → grubun toplam puanını hesapla.
6. Tüm geçerli grupların puanlarını topla → ekrana yaz.

## 5. Sayılmayan Durumlar

- **2 ya da daha az taş**: yetersiz uzunluk.
- **Karma şablon** (ne Per ne Seri'ye uyuyor): atla.
- **Okey kuralı ihlali** (örn. 3'te 2 okey): atla.
- **OCR'nin sayı okuyamadığı** taş: o taşı yok say, kalan taşları yeni gruplara böl.
- **Aynı renkte aynı sayı** (örn. K7-K7): tekrar olamaz, geçersiz Seri.

## 6. UI Davranışı

- Canlı kamera akışı + üstüne bindirilmiş tespit kutuları.
- Her geçerli grup yeşil çerçeve + altında toplam.
- Geçersiz veya kısa gruplar gri/turuncu.
- Ekranın altında **tüm geçerli grupların toplamı** büyük puntoyla.
- Manuel düzeltme: kullanıcı yanlış okunan bir taşa dokunup elle sayı/renk girebilir.

## 7. Sınırlamalar (v1)

- Taşların kameraya **dik açılı**, tek satır halinde, iyi ışıkta olması beklenir.
- Eğik açılarda doğruluk düşer.
- Aynı kareye birden fazla satır geliyorsa **dikey kümelere** ayrılır, her satır ayrı işlenir.
- Sayısal eşiklerin ince ayarı (boşluk eşiği vb.) deneme-yanılma ile geliştirilir.
