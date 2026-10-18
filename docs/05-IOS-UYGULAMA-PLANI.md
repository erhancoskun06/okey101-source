# Okey 101 Yazboz — iOS Uygulama Geliştirme Planı

> Teknik mimari, teknoloji seçimleri ve geliştirme yol haritası.

---

## 1. Teknik Mimari Genel Bakış

```
iOS App (SwiftUI)
    │
    ├── Network Layer (URLSession / Alamofire)
    │   └── API Client → Mevcut PHP Backend
    │
    ├── Persistence Layer
    │   ├── Core Data (oyun/el önbelleği)
    │   └── Keychain (admin token)
    │
    ├── Business Logic (ViewModels)
    │   ├── Puan hesaplama
    │   ├── Krupiye rotasyonu
    │   └── Oyun tamamlama kontrolü
    │
    └── UI Layer (SwiftUI Views)
        ├── Dashboard, Oyun Detayı, İstatistikler
        ├── Sihirbaz (Yeni Oyun)
        └── Admin Ekranları
```

---

## 2. Teknoloji Seçimleri

| Katman | Teknoloji | Gerekçe |
|--------|-----------|---------|
| UI Framework | SwiftUI | Modern, iOS 15+ |
| Networking | URLSession (native) | Bağımlılıksız |
| Local Cache | Core Data | Apple native, ilişkisel |
| Secure Storage | Keychain (Security.framework) | Token güvenliği |
| JSON Parsing | Codable | Native, tip-güvenli |
| State Management | @StateObject / ObservableObject | SwiftUI uyumlu |
| Minimum iOS | iOS 16.0 | SwiftUI kararlılık |
| Architecture | MVVM | SwiftUI ile uyumlu |

---

## 3. Proje Yapısı (Dosya Organizasyonu)

```
Okey101/
├── App/
│   ├── Okey101App.swift          (entry point)
│   └── ContentView.swift         (tab bar / root nav)
│
├── Models/
│   ├── Game.swift                (Codable struct)
│   ├── Hand.swift                (Codable struct)
│   ├── Team.swift                (Codable struct)
│   └── Rule.swift                (Codable struct)
│
├── ViewModels/
│   ├── DashboardViewModel.swift
│   ├── GameDetailViewModel.swift
│   ├── NewGameViewModel.swift
│   ├── StatsViewModel.swift
│   └── AdminViewModel.swift
│
├── Views/
│   ├── Dashboard/
│   │   ├── DashboardView.swift
│   │   ├── GameRowView.swift
│   │   └── KPICardView.swift
│   ├── Game/
│   │   ├── GameDetailView.swift
│   │   ├── HandEntryFormView.swift
│   │   ├── HandRowView.swift
│   │   ├── ScoreSummaryView.swift
│   │   └── GameOverView.swift
│   ├── NewGame/
│   │   ├── NewGameWizardView.swift
│   │   ├── ModeSelectionView.swift
│   │   ├── GameSettingsView.swift
│   │   ├── TeamSetupView.swift
│   │   ├── SeatArrangementView.swift
│   │   └── SoloSetupView.swift
│   ├── Stats/
│   │   ├── StatsView.swift
│   │   └── PlayerStatCardView.swift
│   ├── Rules/
│   │   └── RulesView.swift
│   └── Admin/
│       ├── AdminLoginView.swift
│       ├── AdminPanelView.swift
│       ├── TeamManagementView.swift
│       └── RuleManagementView.swift
│
├── Networking/
│   ├── APIClient.swift           (merkezi HTTP client)
│   ├── APIEndpoints.swift        (endpoint tanımları)
│   └── APIModels.swift           (request/response modelleri)
│
├── Persistence/
│   ├── CoreDataStack.swift
│   ├── GameRepository.swift
│   └── Okey101.xcdatamodeld
│
├── Services/
│   ├── AuthService.swift         (token, keychain)
│   └── GameLogicService.swift    (puan hesaplama)
│
└── Resources/
    ├── Assets.xcassets
    └── Localizable.strings       (Türkçe)
```

---

## 4. Temel Model Tanımları (Swift)

### 4.1 Game Modeli

```swift
struct Game: Codable, Identifiable {
    let id: Int
    let createdAt: String
    let mode: GameMode
    let playersCount: Int
    let teamAName: String
    let teamBName: String
    let p1: String
    let p2: String
    let p3: String
    let p4: String
    let handLimit: Int
    let dealerStart: Int
    var status: GameStatus
    var totalA: Int
    var totalB: Int
    var total1: Int
    var total2: Int
    var total3: Int
    var total4: Int
    var winner: String?
    var winnerPlayer: Int?
    
    enum GameMode: String, Codable {
        case team, solo
    }
    
    enum GameStatus: String, Codable {
        case open, completed
    }
    
    // Hesaplanan özellikler
    var isCompleted: Bool { status == .completed }
    var activePlayerCount: Int { mode == .team ? 4 : playersCount }
    
    func playerName(at index: Int) -> String {
        switch index {
        case 1: return p1
        case 2: return p2
        case 3: return p3
        case 4: return p4
        default: return "Oyuncu \(index)"
        }
    }
}
```

### 4.2 Hand Modeli

```swift
struct Hand: Codable, Identifiable {
    let id: Int
    let gameId: Int
    let handNo: Int
    var p1Points: Int
    var p2Points: Int
    var p3Points: Int
    var p4Points: Int
    var barajP1: Int  // 0 veya 1
    var barajP2: Int
    var barajP3: Int
    var barajP4: Int
    var finishedP1: Int
    var finishedP2: Int
    var finishedP3: Int
    var finishedP4: Int
    var teamAFinished: Int
    var teamBFinished: Int
    var teamAPoints: Int
    var teamBPoints: Int
    let createdAt: String
}
```

---

## 5. Puan Hesaplama Servisi (Kritik Mantık)

```swift
struct GameLogicService {
    
    // El puanını hesapla (Eşli mod)
    static func teamHandScore(
        p1: Int, p2: Int,
        barajP1: Bool, barajP2: Bool,
        teamFinished: Bool
    ) -> Int {
        return (p1 + p2)
             - 100 * (barajP1 ? 1 : 0)
             - 100 * (barajP2 ? 1 : 0)
             - 100 * (teamFinished ? 1 : 0)
    }
    
    // El puanını hesapla (Tekli mod)
    static func soloHandScore(
        raw: Int,
        baraj: Bool,
        finished: Bool
    ) -> Int {
        return raw
             - 100 * (baraj ? 1 : 0)
             - 100 * (finished ? 1 : 0)
    }
    
    // Oyun toplamlarını yeniden hesapla
    static func recomputeTotals(game: Game, hands: [Hand]) -> GameTotals {
        var totals = GameTotals()
        
        for hand in hands.sorted(by: { $0.handNo < $1.handNo }) {
            if game.mode == .team {
                totals.totalA += hand.teamAPoints
                totals.totalB += hand.teamBPoints
            } else {
                totals.total1 += soloHandScore(raw: hand.p1Points, baraj: hand.barajP1 == 1, finished: hand.finishedP1 == 1)
                totals.total2 += soloHandScore(raw: hand.p2Points, baraj: hand.barajP2 == 1, finished: hand.finishedP2 == 1)
                if game.playersCount >= 3 {
                    totals.total3 += soloHandScore(raw: hand.p3Points, baraj: hand.barajP3 == 1, finished: hand.finishedP3 == 1)
                }
                if game.playersCount >= 4 {
                    totals.total4 += soloHandScore(raw: hand.p4Points, baraj: hand.barajP4 == 1, finished: hand.finishedP4 == 1)
                }
            }
        }
        return totals
    }
    
    // Krupiye hesaplama (Eşli mod)
    static func nextDealer(seatOrder: [Int], handsCount: Int, dealerStart: Int) -> Int {
        guard !seatOrder.isEmpty else { return dealerStart }
        let startIndex = seatOrder.firstIndex(of: dealerStart) ?? 0
        let dealerIndex = (startIndex + handsCount) % seatOrder.count
        return seatOrder[dealerIndex]
    }
    
    // Krupiye hesaplama (Tekli mod)
    static func nextDealerSolo(playersCount: Int, handsCount: Int, dealerStart: Int) -> Int {
        return ((dealerStart - 1 + handsCount) % playersCount) + 1
    }
    
    // Kazanan belirle
    static func determineWinner(game: Game, totals: GameTotals) -> GameResult {
        if game.mode == .team {
            return totals.totalA <= totals.totalB
                ? .teamWinner("A", game.teamAName)
                : .teamWinner("B", game.teamBName)
        } else {
            let playerTotals = [(1, totals.total1), (2, totals.total2), (3, totals.total3), (4, totals.total4)]
            let active = playerTotals.prefix(game.playersCount)
            let winner = active.min(by: { $0.1 < $1.1 })!
            return .soloWinner(winner.0, game.playerName(at: winner.0))
        }
    }
}

struct GameTotals {
    var totalA = 0, totalB = 0
    var total1 = 0, total2 = 0, total3 = 0, total4 = 0
}

enum GameResult {
    case teamWinner(String, String)   // ("A", "A Takımı")
    case soloWinner(Int, String)      // (2, "Ali")
}
```

---

## 6. API Client

```swift
class APIClient: ObservableObject {
    let baseURL = "https://[SUNUCU_ADRESI]/api.php"
    
    // Generic request
    func request<T: Codable>(_ endpoint: String, method: String = "GET", body: Encodable? = nil) async throws -> T {
        var url = URL(string: "\(baseURL)?r=\(endpoint)")!
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Admin auth header
        if let token = AuthService.shared.token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            request.setValue(AuthService.shared.csrf ?? "", forHTTPHeaderField: "X-CSRF-Token")
        }
        
        if let body {
            request.httpBody = try JSONEncoder().encode(body)
        }
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let http = response as? HTTPURLResponse else {
            throw APIError.networkError
        }
        
        if http.statusCode == 401 {
            AuthService.shared.logout()
            throw APIError.unauthorized
        }
        
        return try JSONDecoder().decode(T.self, from: data)
    }
}
```

---

## 7. Geliştirme Aşamaları (Sprint Planı)

### Faz 1: Temel Altyapı (1-2 Hafta)
- [ ] Xcode projesi oluştur
- [ ] SwiftUI TabBar yapısı
- [ ] API Client (URLSession + Codable)
- [ ] AuthService (Keychain)
- [ ] Temel model tanımları

### Faz 2: Ana Ekranlar (2-3 Hafta)
- [ ] Dashboard / Ana Ekran
- [ ] Oyun Listesi (son 20)
- [ ] Yeni Oyun Sihirbazı (tam akış)
- [ ] Koltuk Düzeni görünümü

### Faz 3: Oyun Mantığı (2-3 Hafta)
- [ ] Oyun Detayı Ekranı
- [ ] El Giriş Formu
- [ ] Puan hesaplama (GameLogicService)
- [ ] Krupiye rotasyonu
- [ ] El düzenleme
- [ ] Oyun Sonu Ekranı

### Faz 4: Ek Özellikler (1-2 Hafta)
- [ ] İstatistikler Ekranı
- [ ] Kurallar Ekranı
- [ ] Admin Giriş + Panel
- [ ] Takım/Kural Yönetimi

### Faz 5: Cilalama (1-2 Hafta)
- [ ] Animasyonlar
- [ ] Hata yönetimi
- [ ] Offline durum
- [ ] UI/UX iyileştirmeleri
- [ ] App Store hazırlığı

---

## 8. App Store Gereksinimleri

### Uygulama Bilgileri
- **İsim:** Okey 101 Yazboz
- **Kategori:** Oyunlar / Kart Oyunları
- **Dil:** Türkçe
- **Minimum iOS:** 16.0
- **Desteklenen Cihazlar:** iPhone, iPad

### Gizlilik
- Kullanıcı hesabı gerektirmez
- Veriler kişisel sunucuda (kendi cPanel)
- Admin paneli şifre korumalı
- Privacy Manifest gerekebilir

### App Store Görseller
- iPhone 6.7" ekran görüntüleri (minimum)
- iPad görselleri (opsiyonel)
- App ikonu (1024×1024)

---

## 9. Sunucu Bağlantısı

Mevcut PHP backend'i olduğu gibi kullanılabilir. iOS uygulaması için sadece:

1. **HTTPS zorunlu:** cPanel'de SSL sertifikası aktif olmalı
2. **CORS:** Gerekirse PHP'de CORS header eklenmeli
3. **Base URL:** `config.php`'deki `APP_BASE` kontrolü
4. **Encoding:** `utf8mb4` Türkçe karakter desteği mevcut

### iOS'ta Base URL Yönetimi

```swift
enum Environment {
    static let baseURL = "https://[DOMAIN]/api.php"
    // Geliştirme için: "http://localhost/101/api.php"
}
```

---

## 10. Test Stratejisi

### Unit Tests
- `GameLogicService` tüm hesaplama senaryoları
- Krupiye rotasyonu (eşli ve tekli)
- Kazanan belirleme (eşitlik dahil)

### Integration Tests
- API endpoint'leri (test sunucusu)
- Oyun oluştur → El gir → Tamamla akışı

### UI Tests
- Yeni oyun sihirbazı akışı
- El giriş formu validasyonu
- Admin giriş/çıkış

### Manuel Test Senaryoları
- 4 oyunculu eşli oyun, 11 el
- 3 oyunculu tekli oyun
- Baraj ve bitirme kombinasyonları
- Oyun düzenleme (geçmiş eli değiştirme)
- Admin silme işlemleri
