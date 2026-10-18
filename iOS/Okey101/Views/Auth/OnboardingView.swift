import SwiftUI
import UIKit

// MARK: - Onboarding View

struct OnboardingView: View {
    @StateObject private var vm = OnboardingViewModel()
    @FocusState private var focusedField: Field?

    enum Field { case identifier, email, nickname, password, code }

    var body: some View {
        ZStack {
            backgroundLayer

            ScrollView {
                VStack(spacing: 24) {
                    Spacer().frame(height: 40)
                    logoSection
                    Spacer().frame(height: 8)

                    if vm.step == .codeEntry {
                        codeCard
                    } else {
                        modeTabs
                        formCard
                    }

                    Spacer(minLength: 24)
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 40)
            }

            if let error = vm.errorMessage {
                VStack {
                    Spacer()
                    ErrorToast(message: error)
                        .padding(.bottom, 40)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                .zIndex(10)
            }
        }
        .onTapGesture { focusedField = nil }
    }

    // MARK: - Background

    private var backgroundLayer: some View {
        ZStack {
            Color.appBg.ignoresSafeArea()
            GeometryReader { geo in
                RadialGradient(
                    colors: [Color.appPrimary.opacity(0.28), Color.appPrimary.opacity(0.06), .clear],
                    center: .init(x: 0.5, y: 0.0),
                    startRadius: 0,
                    endRadius: geo.size.width * 0.85
                )
                .ignoresSafeArea()
            }
        }
    }

    // MARK: - Logo

    private var logoSection: some View {
        VStack(spacing: 14) {
            Image("AppLogo")
                .resizable()
                .scaledToFit()
            .frame(width: 90, height: 90)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: Color.black.opacity(0.35), radius: 16, y: 6)

            HStack(spacing: 6) {
                Text("Okey")
                    .font(.system(size: 30, weight: .black, design: .rounded))
                    .foregroundStyle(Color.appTextPrimary)
                Text("101")
                    .font(.system(size: 30, weight: .black, design: .rounded))
                    .foregroundStyle(LinearGradient(colors: [Color.appPrimary, Color.appPrimaryLight],
                                                    startPoint: .topLeading, endPoint: .bottomTrailing))
            }
            Text("Yazboz")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.appAccent)
                .tracking(3)
        }
    }

    // MARK: - Mode Tabs

    private var modeTabs: some View {
        HStack(spacing: 0) {
            ForEach(OnboardingViewModel.Mode.allCases, id: \.self) { mode in
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        vm.mode = mode
                        vm.errorMessage = nil
                    }
                } label: {
                    Text(mode.title)
                        .font(.system(size: 14, weight: vm.mode == mode ? .semibold : .medium))
                        .foregroundStyle(vm.mode == mode ? .white : Color.appTextSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            ZStack {
                                if vm.mode == mode {
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color.appPrimary)
                                        .matchedGeometryEffect(id: "modeHighlight", in: ns)
                                }
                            }
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.appCardBorder, lineWidth: 1))
    }

    @Namespace private var ns

    // MARK: - Form Card

    private var formCard: some View {
        VStack(spacing: 14) {
            switch vm.mode {
            case .login:
                fieldRow(icon: "person.fill", placeholder: "E-posta veya takma ad",
                         text: $vm.identifier, field: .identifier,
                         keyboard: .emailAddress, autocap: .never, contentType: .username)
                fieldRow(icon: "lock.fill", placeholder: "Şifre",
                         text: $vm.password, field: .password, secure: true, contentType: .password)

                Button("Şifremi unuttum") {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        vm.mode = .forgot
                        vm.errorMessage = nil
                    }
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color.appPrimary)
                .frame(maxWidth: .infinity, alignment: .trailing)

            case .signup:
                fieldRow(icon: "person.fill", placeholder: "Takma ad (örn: Doğan)",
                         text: $vm.nickname, field: .nickname, autocap: .words, contentType: .nickname)
                fieldRow(icon: "envelope.fill", placeholder: "E-posta",
                         text: $vm.email, field: .email,
                         keyboard: .emailAddress, autocap: .never, contentType: .username)
                fieldRow(icon: "lock.fill", placeholder: "Şifre (en az 6 karakter)",
                         text: $vm.password, field: .password, secure: true, contentType: .newPassword)

            case .forgot:
                Text("E-postanı ve yeni şifreni gir. Doğrulama kodu gönderilecek.")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.appTextSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                fieldRow(icon: "envelope.fill", placeholder: "E-posta",
                         text: $vm.email, field: .email,
                         keyboard: .emailAddress, autocap: .never, contentType: .username)
                fieldRow(icon: "lock.fill", placeholder: "Yeni şifre (en az 6 karakter)",
                         text: $vm.password, field: .password, secure: true, contentType: .newPassword)
            }

            primaryButton(title: vm.mode.actionTitle) {
                Task { await vm.submit() }
            }
        }
        .padding(20)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.appCardBorder, lineWidth: 1))
        .shadow(color: Color.black.opacity(0.3), radius: 22, y: 8)
    }

    // MARK: - Code Card

    private var codeCard: some View {
        VStack(spacing: 16) {
            VStack(spacing: 6) {
                Text("Kodu gir")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Color.appTextPrimary)
                Text("\(vm.email) adresine 6 haneli bir kod gönderdik")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.appTextSecondary)
                    .multilineTextAlignment(.center)
            }

            fieldRow(icon: "number", placeholder: "6 haneli kod",
                     text: $vm.code, field: .code,
                     keyboard: .numberPad, autocap: .never)
                .onChange(of: vm.code) { newVal in
                    let digits = newVal.filter(\.isNumber)
                    if digits != newVal { vm.code = digits }
                    if digits.count > 6 { vm.code = String(digits.prefix(6)) }
                }

            primaryButton(title: "Doğrula") {
                Task { await vm.submitCode() }
            }

            HStack {
                Button("Geri") {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        vm.step = .form
                    }
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color.appTextSecondary)

                Spacer()

                Button(vm.canResend ? "Kodu yeniden gönder" : "Yeniden gönder (\(vm.resendCountdown)s)") {
                    Task { await vm.resend() }
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(vm.canResend ? Color.appPrimary : Color.appTextTertiary)
                .disabled(!vm.canResend)
            }
        }
        .padding(20)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.appCardBorder, lineWidth: 1))
        .shadow(color: Color.black.opacity(0.3), radius: 22, y: 8)
    }

    // MARK: - Reusable bits

    @ViewBuilder
    private func fieldRow(
        icon: String,
        placeholder: String,
        text: Binding<String>,
        field: Field,
        secure: Bool = false,
        keyboard: UIKeyboardType = .default,
        autocap: TextInputAutocapitalization = .sentences,
        contentType: UITextContentType? = nil
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15))
                .foregroundStyle(focusedField == field ? Color.appPrimary : Color.appTextTertiary)
                .frame(width: 22)

            Group {
                if secure {
                    SecureField(placeholder, text: text)
                } else {
                    TextField(placeholder, text: text)
                }
            }
            .font(.system(size: 15))
            .foregroundStyle(Color.appTextPrimary)
            .tint(Color.appPrimary)
            .keyboardType(keyboard)
            .textContentType(contentType)
            .textInputAutocapitalization(autocap)
            .autocorrectionDisabled()
            .focused($focusedField, equals: field)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(focusedField == field ? Color.appPrimary.opacity(0.7) : Color.appCardBorder,
                        lineWidth: focusedField == field ? 1.5 : 1)
        )
    }

    private func primaryButton(title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if vm.isLoading {
                    ProgressView().progressViewStyle(.circular).tint(.white).scaleEffect(0.85)
                } else {
                    Text(title).font(.system(size: 16, weight: .bold))
                    Image(systemName: "arrow.right").font(.system(size: 13, weight: .bold))
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(LinearGradient(colors: [Color.appPrimary, Color.appPrimaryLight],
                                       startPoint: .leading, endPoint: .trailing))
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .shadow(color: Color.appPrimary.opacity(0.4), radius: 10, y: 4)
        }
        .disabled(vm.isLoading)
    }
}

// MARK: - View Model

@MainActor
final class OnboardingViewModel: ObservableObject {
    enum Mode: CaseIterable {
        case login, signup, forgot
        var title: String {
            switch self {
            case .login:  return "Giriş Yap"
            case .signup: return "Kayıt Ol"
            case .forgot: return "Sıfırla"
            }
        }
        var actionTitle: String {
            switch self {
            case .login:  return "Giriş Yap"
            case .signup: return "Kod Gönder"
            case .forgot: return "Kod Gönder"
            }
        }
    }
    enum Step { case form, codeEntry }

    @Published var mode: Mode = .login
    @Published var step: Step = .form

    @Published var identifier = ""
    @Published var nickname = ""
    @Published var email = ""
    @Published var password = ""
    @Published var code = ""

    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var resendCountdown: Int = 0

    var canResend: Bool { resendCountdown == 0 }

    private var pendingMode: Mode = .signup    // remembered for verify step
    private var resendTask: Task<Void, Never>?

    private var deviceId: String {
        UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString
    }

    // MARK: - Submit

    func submit() async {
        errorMessage = nil
        switch mode {
        case .login:  await doLogin()
        case .signup: await doSignup()
        case .forgot: await doForgot()
        }
    }

    private func doLogin() async {
        let id = identifier.trimmingCharacters(in: .whitespaces)
        guard id.count >= 2, password.count >= 6 else {
            showError("Bilgileri eksiksiz gir"); return
        }
        isLoading = true; defer { isLoading = false }
        do {
            let r: VerifyResponse = try await APIClient.shared.request(
                "users/login", method: "POST",
                body: ["identifier": id, "password": password, "device_id": deviceId]
            )
            try finishAuth(r)
        } catch {
            showError(error.localizedDescription)
        }
    }

    private func doSignup() async {
        let nick = nickname.trimmingCharacters(in: .whitespaces)
        let mail = email.trimmingCharacters(in: .whitespaces).lowercased()
        guard nick.count >= 2 else { showError("Takma ad en az 2 karakter olmalı"); return }
        guard isValidEmail(mail) else { showError("Geçerli bir e-posta gir"); return }
        guard password.count >= 6 else { showError("Şifre en az 6 karakter olmalı"); return }

        email = mail
        isLoading = true; defer { isLoading = false }
        do {
            let _: GenericMessageResponse = try await APIClient.shared.request(
                "users/request-code", method: "POST",
                body: ["nickname": nick, "email": mail, "password": password, "device_id": deviceId]
            )
            pendingMode = .signup
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { step = .codeEntry }
            startResendCountdown()
        } catch {
            showError(error.localizedDescription)
        }
    }

    private func doForgot() async {
        let mail = email.trimmingCharacters(in: .whitespaces).lowercased()
        guard isValidEmail(mail) else { showError("Geçerli bir e-posta gir"); return }
        guard password.count >= 6 else { showError("Yeni şifre en az 6 karakter olmalı"); return }

        email = mail
        isLoading = true; defer { isLoading = false }
        do {
            let _: GenericMessageResponse = try await APIClient.shared.request(
                "users/forgot", method: "POST",
                body: ["email": mail, "password": password]
            )
            pendingMode = .forgot
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { step = .codeEntry }
            startResendCountdown()
        } catch {
            showError(error.localizedDescription)
        }
    }

    func submitCode() async {
        guard code.count == 6 else { showError("6 haneli kodu gir"); return }
        isLoading = true; defer { isLoading = false }
        do {
            let r: VerifyResponse = try await APIClient.shared.request(
                "users/verify-code", method: "POST",
                body: ["email": email, "code": code, "device_id": deviceId]
            )
            try finishAuth(r)
        } catch {
            showError(error.localizedDescription)
        }
    }

    func resend() async {
        guard canResend else { return }
        switch pendingMode {
        case .signup: await doSignup()
        case .forgot: await doForgot()
        case .login:  break
        }
    }

    // MARK: - Helpers

    private func finishAuth(_ r: VerifyResponse) throws {
        guard let token = r.token, let userId = r.userId, let nick = r.nickname else {
            showError("Kayıt başarısız"); return
        }
        AuthService.shared.login(user: User(id: userId, nickname: nick), token: token)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    private func showError(_ msg: String) {
        withAnimation { errorMessage = msg }
        UINotificationFeedbackGenerator().notificationOccurred(.error)
        Task {
            try? await Task.sleep(nanoseconds: 3_500_000_000)
            withAnimation { errorMessage = nil }
        }
    }

    private func isValidEmail(_ s: String) -> Bool {
        let re = #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        return s.range(of: re, options: .regularExpression) != nil
    }

    private func startResendCountdown() {
        resendTask?.cancel()
        resendCountdown = 30
        resendTask = Task { [weak self] in
            while let self, self.resendCountdown > 0 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                await MainActor.run { self.resendCountdown -= 1 }
            }
        }
    }
}

// MARK: - Response Models

private struct VerifyResponse: Decodable {
    let ok: Bool?
    let userId: Int?
    let token: String?
    let nickname: String?
    let claimedGroups: [Int]?
    let error: String?
    let message: String?
    enum CodingKeys: String, CodingKey {
        case ok, token, nickname, error, message
        case userId        = "user_id"
        case claimedGroups = "claimed_groups"
    }
}

private struct GenericMessageResponse: Decodable {
    let ok: Bool?
    let message: String?
    let error: String?
}

#Preview { OnboardingView() }
