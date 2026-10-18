import SwiftUI
import UIKit

// MARK: - Report Content Sheet

struct ReportContentSheet: View {
    let targetUserId: Int?
    let targetName: String
    @Environment(\.dismiss) private var dismiss

    @State private var category: String = "Uygunsuz isim"
    @State private var details: String = ""
    @State private var isSending = false
    @State private var sentOk = false
    @State private var errorMessage: String?

    private let categories = [
        "Uygunsuz isim",
        "Taciz / hakaret",
        "Nefret söylemi",
        "Cinsel içerik",
        "Şiddet / tehdit",
        "Spam",
        "Diğer"
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBg.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        infoBanner

                        Text("Bildirilen kullanıcı / içerik")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Color.appTextSecondary)
                        Text(targetName)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Color.appTextPrimary)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.appCard)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.appCardBorder, lineWidth: 1))

                        Text("Sebep")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Color.appTextSecondary)
                        VStack(spacing: 0) {
                            ForEach(categories, id: \.self) { cat in
                                Button {
                                    category = cat
                                } label: {
                                    HStack {
                                        Text(cat)
                                            .font(.system(size: 14))
                                            .foregroundStyle(Color.appTextPrimary)
                                        Spacer()
                                        if category == cat {
                                            Image(systemName: "checkmark.circle.fill")
                                                .foregroundStyle(Color.appPrimary)
                                        }
                                    }
                                    .contentShape(Rectangle())
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 12)
                                }
                                .buttonStyle(.plain)
                                if cat != categories.last {
                                    Divider().padding(.leading, 14)
                                }
                            }
                        }
                        .background(Color.appCard)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.appCardBorder, lineWidth: 1))

                        Text("Açıklama (opsiyonel)")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Color.appTextSecondary)
                        TextEditor(text: $details)
                            .frame(minHeight: 100)
                            .padding(8)
                            .background(Color.appCard)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.appCardBorder, lineWidth: 1))
                            .scrollContentBackground(.hidden)

                        if let errorMessage {
                            Text(errorMessage)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Color.appDanger)
                        }

                        Button {
                            Task { await submit() }
                        } label: {
                            HStack {
                                if isSending {
                                    ProgressView().tint(.white)
                                } else {
                                    Image(systemName: "paperplane.fill")
                                }
                                Text(isSending ? "Gönderiliyor…" : "Bildirimi Gönder")
                                    .font(.system(size: 15, weight: .semibold))
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(LinearGradient.primaryGradient)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .disabled(isSending)

                        Text("Bildirimler 24 saat içinde incelenir. Gerekli durumlarda ihlal eden içerik kaldırılır ve hesap askıya alınır veya silinir.")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.appTextTertiary)
                            .lineSpacing(3)
                    }
                    .padding(16)
                }
            }
            .navigationTitle("İçerik Bildir")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("İptal") { dismiss() }
                        .foregroundStyle(Color.appTextSecondary)
                }
            }
            .alert("Teşekkürler", isPresented: $sentOk) {
                Button("Tamam") { dismiss() }
            } message: {
                Text("Bildiriminiz alındı. 24 saat içinde incelenecek.")
            }
        }
    }

    private var infoBanner: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "shield.lefthalf.filled")
                .foregroundStyle(Color.appPrimary)
                .font(.system(size: 18))
            Text("Okey 101 küfür, taciz, nefret söylemi ve uygunsuz isimlere karşı sıfır tolerans uygular.")
                .font(.system(size: 13))
                .foregroundStyle(Color.appTextSecondary)
                .lineSpacing(3)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.appPrimary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func submit() async {
        isSending = true
        errorMessage = nil
        let ok = await ModerationService.shared.submitReport(
            targetUserId: targetUserId,
            targetName: targetName,
            category: category,
            details: details
        )
        if ok {
            isSending = false
            sentOk = true
        } else {
            // Fallback: open mail composer via mailto:
            sendMailFallback()
            isSending = false
            sentOk = true
        }
    }

    private func sendMailFallback() {
        let subject = "Okey 101 İçerik Bildirimi: \(category)"
        let body = """
        Bildirilen: \(targetName)
        Kullanıcı ID: \(targetUserId.map(String.init) ?? "-")
        Sebep: \(category)

        Açıklama:
        \(details)
        """
        let s = subject.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let b = body.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        if let url = URL(string: "mailto:erhancoskun@icloud.com?subject=\(s)&body=\(b)") {
            UIApplication.shared.open(url)
        }
    }
}

// MARK: - Blocked Users View

struct BlockedUsersView: View {
    @StateObject private var moderation = ModerationService.shared
    @State private var resolvedNames: [Int: String] = [:]

    var body: some View {
        ZStack {
            Color.appBg.ignoresSafeArea()
            if moderation.blockedUserIds.isEmpty {
                emptyState
            } else {
                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(Array(moderation.blockedUserIds), id: \.self) { uid in
                            row(for: uid)
                        }
                    }
                    .padding(16)
                }
            }
        }
        .navigationTitle("Engellenenler")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "person.crop.circle.badge.checkmark")
                .font(.system(size: 48))
                .foregroundStyle(Color.appPrimary)
            Text("Engellenmiş kullanıcı yok")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color.appTextPrimary)
            Text("Bir kullanıcıyı engellediğinizde burada görünür.")
                .font(.system(size: 13))
                .foregroundStyle(Color.appTextSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(32)
    }

    private func row(for uid: Int) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(Color.appPrimary.opacity(0.15)).frame(width: 38, height: 38)
                Image(systemName: "person.fill")
                    .foregroundStyle(Color.appPrimary)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(resolvedNames[uid] ?? "Kullanıcı #\(uid)")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.appTextPrimary)
                Text("Engellendi")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.appTextTertiary)
            }
            Spacer()
            Button("Kaldır") {
                moderation.unblock(userId: uid)
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(Color.appPrimary)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.appPrimary.opacity(0.12))
            .clipShape(Capsule())
        }
        .padding(12)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.appCardBorder, lineWidth: 1))
    }
}
