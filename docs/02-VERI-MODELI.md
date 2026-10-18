# Okey 101 Yazboz — Veri Modeli

> Mevcut web uygulamasının MySQL şemasına karşılık gelen veri yapıları.  
> iOS uygulaması Core Data veya başka bir yerel depolama için bu yapıyı kullanabilir.

---

## 1. Tablolar / Varlıklar

### 1.1 `games` — Oyun Kaydı

| Alan | Tür | Açıklama |
|------|-----|----------|
| `id` | INT (PK) | Benzersiz oyun ID'si |
| `created_at` | DATETIME | Oyun oluşturma zamanı |
| `mode` | ENUM('team','solo') | Oyun modu |
| `players_count` | TINYINT | Aktif oyuncu sayısı (3 veya 4) |
| `teamA_name` | VARCHAR(100) | A Takımı adı |
| `teamB_name` | VARCHAR(100) | B Takımı adı |
| `teamA_id` | INT (FK, nullable) | Kaydedilmiş takım referansı |
| `teamB_id` | INT (FK, nullable) | Kaydedilmiş takım referansı |
| `p1` | VARCHAR(80) | 1. oyuncu adı |
| `p2` | VARCHAR(80) | 2. oyuncu adı |
| `p3` | VARCHAR(80) | 3. oyuncu adı |
| `p4` | VARCHAR(80) | 4. oyuncu adı |
| `hand_limit` | INT | Oynanacak toplam el sayısı |
| `dealer_start` | TINYINT | Başlangıç krupiyesi (1-4) |
| `status` | ENUM('open','completed') | Oyun durumu |
| `totalA` | INT | A Takımı birikimli toplam |
| `totalB` | INT | B Takımı birikimli toplam |
| `total1` | INT | P1 birikimli toplam |
| `total2` | INT | P2 birikimli toplam |
| `total3` | INT | P3 birikimli toplam |
| `total4` | INT | P4 birikimli toplam |
| `winner` | CHAR(1) (nullable) | Takım kazananı: 'A' veya 'B' |
| `winner_player` | TINYINT (nullable) | Solo kazanan: 1-4 |

**Notlar:**
- `totalA/B`: Yalnızca eşli modda kullanılır
- `total1-4`: Her iki modda da kullanılır (eşli modda takım toplamları ayrıca hesaplanır)
- `winner` ve `winner_player` yalnızca status='completed' olduğunda dolu

---

### 1.2 `hands` — El Kayıtları

| Alan | Tür | Açıklama |
|------|-----|----------|
| `id` | INT (PK) | Benzersiz el ID'si |
| `game_id` | INT (FK) | Bağlı oyun |
| `hand_no` | INT | El sırası (1'den başlar) |
| `p1_points` | INT | P1 ham puanı |
| `p2_points` | INT | P2 ham puanı |
| `p3_points` | INT | P3 ham puanı |
| `p4_points` | INT | P4 ham puanı |
| `baraj_p1` | TINYINT (0/1) | P1 baraj bayrağı |
| `baraj_p2` | TINYINT (0/1) | P2 baraj bayrağı |
| `baraj_p3` | TINYINT (0/1) | P3 baraj bayrağı |
| `baraj_p4` | TINYINT (0/1) | P4 baraj bayrağı |
| `finished_p1` | TINYINT (0/1) | P1 bitirdi bayrağı (solo) |
| `finished_p2` | TINYINT (0/1) | P2 bitirdi bayrağı (solo) |
| `finished_p3` | TINYINT (0/1) | P3 bitirdi bayrağı (solo) |
| `finished_p4` | TINYINT (0/1) | P4 bitirdi bayrağı (solo) |
| `teamA_finished` | TINYINT (0/1) | A Takımı bitirdi bayrağı (team) |
| `teamB_finished` | TINYINT (0/1) | B Takımı bitirdi bayrağı (team) |
| `teamA_points` | INT | A Takımı net puanı (hesaplanmış) |
| `teamB_points` | INT | B Takımı net puanı (hesaplanmış) |
| `created_at` | DATETIME | El oluşturma zamanı |

**Kısıtlamalar:**
- `UNIQUE(game_id, hand_no)`: Aynı oyunda aynı el iki kez girilemez
- `game_id` → `games.id` CASCADE DELETE

---

### 1.3 `teams` — Kayıtlı Takım Şablonları

| Alan | Tür | Açıklama |
|------|-----|----------|
| `id` | INT (PK) | Benzersiz takım ID'si |
| `name` | VARCHAR(100) | Takım adı |
| `p1` | VARCHAR(80) | 1. oyuncu adı |
| `p2` | VARCHAR(80) | 2. oyuncu adı |
| `created_at` | DATETIME | Oluşturma zamanı |

**Notlar:**
- Yeni oyun kurulumunda "Hızlı Yükle" için kullanılır
- Takım adı + 2 oyuncu adı saklanır

---

### 1.4 `rules` — Oyun Kuralları Metinleri

| Alan | Tür | Açıklama |
|------|-----|----------|
| `id` | INT (PK) | Benzersiz kural ID'si |
| `sort_order` | INT | Görüntülenme sırası |
| `text` | VARCHAR(500) | Kural metni |
| `created_at` | DATETIME (nullable) | Oluşturma zamanı |
| `updated_at` | DATETIME (nullable) | Güncellenme zamanı |

---

## 2. İlişkiler (ER Diyagramı)

```
teams (şablon)
  │
  ├── teamA_id ←──┐
  └── teamB_id ←──┤
                  │
               games ──── hands (1:N)
               (1 oyun)    (N el)

rules (bağımsız)
```

- Bir oyunun birden fazla eli vardır
- Takımlar isteğe bağlı şablonlardır (oyunla zorunlu ilişki yok)
- Kurallar tüm oyunlara aittir (paylaşımlı)

---

## 3. Hesaplanan Alanlar

Bu alanlar sunucu tarafında otomatik hesaplanır, iOS uygulamasında da aynı mantık uygulanmalıdır:

### 3.1 El Kaydedildiğinde (Eşli Mod)

```swift
// Takım A net puanı
handTeamAPoints = (p1Points + p2Points) 
                 - 100 * (barajP1 + barajP2) 
                 - 100 * (teamAFinished ? 1 : 0)

// Takım B net puanı
handTeamBPoints = (p3Points + p4Points) 
                 - 100 * (barajP3 + barajP4) 
                 - 100 * (teamBFinished ? 1 : 0)
```

### 3.2 El Kaydedildiğinde (Tekli Mod)

```swift
// Her oyuncu için
playerNetPoints = rawPoints 
                 - 100 * (baraj ? 1 : 0) 
                 - 100 * (finished ? 1 : 0)
```

### 3.3 Oyun Toplamlarının Yeniden Hesaplanması

Her el eklendiğinde veya düzenlendiğinde **tüm eller sıfırdan yeniden toplanır**:

```swift
func recomputeGame(game: Game, hands: [Hand]) {
    var totalA = 0, totalB = 0
    var totals = [0, 0, 0, 0] // p1, p2, p3, p4
    
    for hand in hands.sorted(by: { $0.handNo < $1.handNo }) {
        if game.mode == .team {
            totalA += hand.teamAPoints
            totalB += hand.teamBPoints
            totals[0] += hand.p1Points - 100 * hand.barajP1
            totals[1] += hand.p2Points - 100 * hand.barajP2
            totals[2] += hand.p3Points - 100 * hand.barajP3
            totals[3] += hand.p4Points - 100 * hand.barajP4
        } else {
            for i in 0..<game.playersCount {
                totals[i] += hands[i].rawPoints - 100 * baraj[i] - 100 * finished[i]
            }
        }
    }
    
    // Oyun tamamlandı mı?
    if hands.count >= game.handLimit {
        game.status = .completed
        if game.mode == .team {
            game.winner = totalA <= totalB ? "A" : "B"
        } else {
            game.winnerPlayer = totals.prefix(game.playersCount).enumerated()
                                      .min(by: { $0.element < $1.element })?.offset + 1
        }
    }
}
```

---

## 4. iOS Core Data Varlık Önerileri

```
GameEntity
├── id: String (UUID veya server ID)
├── createdAt: Date
├── mode: String ("team" | "solo")
├── playersCount: Int16
├── teamAName: String
├── teamBName: String
├── p1: String, p2: String, p3: String, p4: String
├── handLimit: Int16
├── dealerStart: Int16
├── status: String ("open" | "completed")
├── totalA: Int32, totalB: Int32
├── total1: Int32, total2: Int32, total3: Int32, total4: Int32
├── winner: String?
├── winnerPlayer: Int16?
├── seatOrder: String? (örn: "1,3,2,4")
└── hands: Set<HandEntity>

HandEntity
├── id: String
├── gameId: String
├── handNo: Int16
├── p1Points: Int32 ... p4Points: Int32
├── barajP1: Bool ... barajP4: Bool
├── finishedP1: Bool ... finishedP4: Bool
├── teamAFinished: Bool, teamBFinished: Bool
├── teamAPoints: Int32, teamBPoints: Int32
└── createdAt: Date

TeamEntity
├── id: String
├── name: String
├── p1: String
├── p2: String
└── createdAt: Date

RuleEntity
├── id: String
├── sortOrder: Int16
├── text: String
└── updatedAt: Date?
```
