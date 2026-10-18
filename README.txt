Bu paket: Dağıtıcı sırası düzeltmesi (Takımlı: A1→B1→A2→B2) + Oyun Kuralları yönetimi + El geçmişi detay.

Kurulum:
- public_html/okey101/ içine kopyala.
- config.local.php oluştur (DB + admin şifre).

DB:
- Sadece kurallar eklenecekse: migrate_rules.sql import et.
- İlk kurulumsa: schema.sql import et.

Sayfalar:
- /okey101/dashboard.html
- /okey101/admin_login.html (admin girişi)
- /okey101/admin.html (Takımlar + Kurallar)
- /okey101/new-game.html (Oyun oluştur)
- /okey101/game.html?id=... (El girişi)
