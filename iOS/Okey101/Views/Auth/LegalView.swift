import SwiftUI

// MARK: - Privacy Policy

struct PrivacyPolicyView: View {
    var body: some View {
        LegalScrollView(title: "Gizlilik Politikası") {
            LegalSection(heading: "Yürürlük Tarihi") {
                Text("30 Eylül 2026")
            }

            LegalSection(heading: "1. Toplanan Bilgiler") {
                Text("Okey 101 uygulaması yalnızca uygulamanın çalışması için zorunlu olan bilgileri toplar:")
                BulletList([
                    "Takma ad (kullanıcı tarafından girilen)",
                    "E-posta adresi (hesap doğrulama ve şifre sıfırlama için)",
                    "Cihaz kimliği (otomatik oturum açma için) ve bildirim göndermek için Apple'ın verdiği cihaz bildirim kodu",
                    "Üye olduğunuz gruplar ve oyun/el geçmişi",
                    "Oyun bittiğinde isteğe bağlı olarak çektiğiniz takım fotoğrafı",
                    "Hesap oluşturma ve son giriş tarihi"
                ])
                Text("Fotoğraf yalnızca siz çekmeyi seçerseniz alınır, cihaza kaydedilmez ve yalnızca o oyunun grubundaki üyelerle paylaşılır. Fotoğrafı bitiş ekranında basılı tutarak kaldırabilir veya bildirebilirsiniz. Ad-soyad, telefon, konum, kişiler, sağlık veya finansal veri toplanmaz.")
            }

            LegalSection(heading: "2. Bilgilerin Kullanımı") {
                Text("Toplanan veriler yalnızca şu amaçlarla kullanılır:")
                BulletList([
                    "Hesabınızı oluşturmak ve oturumunuzu açık tutmak",
                    "Grup üyeleri arasında oyun istatistiklerini paylaşmak",
                    "Geçmiş oyun ve el verilerini saklamak",
                    "Bir el veya oyun bittiğinde grup üyelerine bildirim göndermek (Profil'den kapatılabilir)"
                ])
                Text("Verileriniz reklam, profilleme veya pazarlama amacıyla kullanılmaz.")
            }

            LegalSection(heading: "3. Üçüncü Taraflarla Paylaşım") {
                Text("Verileriniz hiçbir üçüncü tarafla paylaşılmaz. Bildirimlerin iletilmesi için Apple Push Notification servisi ve sunucu barındırma sağlayıcımız dışında kimseye aktarılmaz; analitik veya reklam ağı kullanılmaz.")
            }

            LegalSection(heading: "4. Veri Saklama") {
                Text("Hesabınız aktif olduğu sürece verileriniz saklanır. Hesabınızı sildiğinizde tüm kişisel verileriniz ve oyun geçmişiniz kalıcı olarak silinir. Oyun fotoğrafları, ilgili oyun silindiğinde veya fotoğraf kaldırıldığında silinir.")
            }

            LegalSection(heading: "5. Haklarınız") {
                Text("Aşağıdaki haklara sahipsiniz:")
                BulletList([
                    "Verilerinize erişim talep etmek",
                    "Yanlış bilgilerin düzeltilmesini istemek",
                    "Hesabınızı ve verilerinizi silmek (uygulama içinden)",
                    "Verilerinizi taşınabilir bir formatta talep etmek"
                ])
                Text("Bu haklar için aşağıdaki destek e-postasıyla iletişime geçebilirsiniz.")
            }

            LegalSection(heading: "6. Çocukların Gizliliği") {
                Text("Uygulama 13 yaş altı çocuklara yönelik değildir. Bilerek bu yaş grubundan veri toplanmaz.")
            }

            LegalSection(heading: "7. Değişiklikler") {
                Text("Bu politikada yapılacak değişiklikler bu sayfada yayınlanır. Önemli değişikliklerde uygulama içinde bildirim gösterilir.")
            }

            LegalSection(heading: "8. İletişim") {
                Text("Gizlilikle ilgili sorularınız için:")
                Text("erhancoskun@icloud.com")
                    .foregroundStyle(Color.appPrimary)
                    .font(.system(size: 14, weight: .semibold))
            }
        }
    }
}

// MARK: - Terms of Service

struct TermsOfServiceView: View {
    var body: some View {
        LegalScrollView(title: "Hizmet Şartları") {
            LegalSection(heading: "Yürürlük Tarihi") {
                Text("26 Nisan 2026")
            }

            LegalSection(heading: "1. Hizmetin Tanımı") {
                Text("Okey 101, kullanıcıların gerçek hayatta oynadıkları okey oyunlarının skor takibini yapmasına yardımcı olan ücretsiz bir mobil uygulamadır.")
            }

            LegalSection(heading: "2. Hesap") {
                Text("Hesap oluşturmak için bir takma ad belirlemeniz yeterlidir. Hesabınızdaki tüm faaliyetlerden siz sorumlusunuz. Hesabınızı dilediğiniz zaman uygulama içinden silebilirsiniz.")
            }

            LegalSection(heading: "3. Kabul Edilebilir Kullanım — Sıfır Tolerans") {
                Text("Uygulamayı kullanırken aşağıdaki davranışlara KESİNLİKLE TOLERANS GÖSTERİLMEZ:")
                BulletList([
                    "Küfür, hakaret, taciz, nefret söylemi veya tehdit içeren içerik oluşturmak",
                    "Cinsel, ırkçı, ayrımcı veya şiddet içeren takma ad / grup adı / takım adı kullanmak",
                    "Başka kullanıcıları rahatsız edici veya yanıltıcı şekilde davranmak",
                    "Yasalara aykırı amaçlarla kullanmak",
                    "Başkalarının hesabına izinsiz erişmeye çalışmak",
                    "Hizmeti olağan dışı kullanım yöntemleriyle bozmaya çalışmak"
                ])
                Text("Bu kuralları ihlal eden içerik veya kullanıcılar uygulama içinden bildirilebilir veya engellenebilir. Bildirilen içerik 24 saat içinde incelenir; ihlal tespit edilirse içerik kaldırılır ve hesap askıya alınır veya silinir.")
            }

            LegalSection(heading: "4. İçerik Bildirme ve Engelleme") {
                Text("Her kullanıcı, başka bir kullanıcının takma adını, grup adını veya takım adını uygunsuz bulduğunda uygulama içindeki \"Bildir\" düğmesi ile rapor edebilir. Aynı şekilde rahatsız edici bir kullanıcıyı engelleyerek o kullanıcının içeriğini ve oyun davetlerini görmemeyi seçebilir. Engellenen kullanıcılar Profil ekranı üzerinden yönetilebilir.")
            }

            LegalSection(heading: "5. İçerik Sahipliği") {
                Text("Uygulama içinde girdiğiniz takma ad ve grup verileri size aittir. Hizmeti sağlamak amacıyla bu verileri saklamak ve grup üyelerine göstermek için bize sınırlı bir lisans vermiş olursunuz.")
            }

            LegalSection(heading: "6. Garanti Reddi") {
                Text("Uygulama \"olduğu gibi\" sunulur. Hizmetin kesintisiz, hatasız veya belirli bir amaca uygun olduğu yönünde herhangi bir garanti verilmez.")
            }

            LegalSection(heading: "7. Sorumluluğun Sınırlandırılması") {
                Text("Yasaların izin verdiği ölçüde, uygulamanın kullanımından doğan veya bununla bağlantılı dolaylı, arızi veya cezai zararlardan sorumlu tutulamayız.")
            }

            LegalSection(heading: "8. Hizmetin Sona Erdirilmesi") {
                Text("Bu şartları ihlal etmeniz halinde hesabınızın askıya alınması veya silinmesi hakkı saklıdır. Siz de istediğiniz zaman hesabınızı silebilirsiniz.")
            }

            LegalSection(heading: "9. Değişiklikler") {
                Text("Bu şartlar zaman zaman güncellenebilir. Önemli değişikliklerde uygulama içinden bildirim yapılır. Güncellemelerden sonra uygulamayı kullanmaya devam etmeniz yeni şartları kabul ettiğiniz anlamına gelir.")
            }

            LegalSection(heading: "10. Uygulanacak Hukuk") {
                Text("Bu şartlar Türkiye Cumhuriyeti yasalarına tabidir.")
            }

            LegalSection(heading: "11. İletişim") {
                Text("Sorularınız için:")
                Text("erhancoskun@icloud.com")
                    .foregroundStyle(Color.appPrimary)
                    .font(.system(size: 14, weight: .semibold))
            }
        }
    }
}

// MARK: - Building Blocks

private struct LegalScrollView<Content: View>: View {
    let title: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        ZStack {
            Color.appBg.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    content()
                }
                .padding(20)
                .padding(.bottom, 60)
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct LegalSection<Content: View>: View {
    let heading: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(heading)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Color.appTextPrimary)
            content()
                .font(.system(size: 14))
                .foregroundStyle(Color.appTextSecondary)
                .lineSpacing(4)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.appCardBorder, lineWidth: 1)
        )
    }
}

private struct BulletList: View {
    let items: [String]
    init(_ items: [String]) { self.items = items }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(items, id: \.self) { item in
                HStack(alignment: .top, spacing: 8) {
                    Text("•").foregroundStyle(Color.appPrimary)
                    Text(item)
                }
            }
        }
        .padding(.vertical, 2)
    }
}
