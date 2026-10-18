import SwiftUI

// MARK: - RulesView
struct RulesView: View {
    @StateObject private var vm = RulesViewModel()

    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBg.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        // Header
                        rulesHeader

                        // Content
                        if vm.isLoading {
                            loadingState
                        } else if vm.rules.isEmpty {
                            emptyState
                        } else {
                            rulesListCard
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                    .padding(.bottom, 100)
                }
                .refreshable {
                    await vm.load()
                }
            }
            .navigationTitle("Kurallar")
            .navigationBarTitleDisplayMode(.large)
        }
        .task { await vm.load() }
    }

    // MARK: - Header
    var rulesHeader: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color.appPrimary, Color.appPrimaryLight],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 58, height: 58)
                    .shadow(color: Color.appPrimary.opacity(0.45), radius: 12, y: 4)

                Image(systemName: "book.fill")
                    .font(.system(size: 24))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text("Okey 101 Kuralları")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Color.appTextPrimary)
                Text("Tüm puanlama ve oyun kuralları")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.appTextSecondary)

                if !vm.rules.isEmpty {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color.appSuccess)
                            .frame(width: 6, height: 6)
                        Text("\(vm.rules.count) kural")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.appSuccess)
                    }
                }
            }

            Spacer()
        }
        .padding(16)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.appCardBorder, lineWidth: 1)
        )
    }

    // MARK: - Rules List Card
    var rulesListCard: some View {
        VStack(spacing: 0) {
            ForEach(Array(vm.rules.enumerated()), id: \.element.id) { index, rule in
                RuleRow(
                    rule: rule,
                    index: index + 1,
                    isLast: index == vm.rules.count - 1
                )
                .transition(
                    .asymmetric(
                        insertion: .opacity.combined(with: .offset(y: 12)),
                        removal: .opacity
                    )
                )
            }
        }
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.appCardBorder, lineWidth: 1)
        )
    }

    // MARK: - Loading State
    var loadingState: some View {
        VStack(spacing: 0) {
            ForEach(0..<6, id: \.self) { i in
                ShimmerRuleRow(isLast: i == 5)
            }
        }
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.appCardBorder, lineWidth: 1)
        )
    }

    // MARK: - Empty State
    var emptyState: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.appTextTertiary.opacity(0.15))
                    .frame(width: 72, height: 72)
                Image(systemName: "book")
                    .font(.system(size: 28, weight: .light))
                    .foregroundStyle(Color.appTextTertiary)
            }
            VStack(spacing: 6) {
                Text("Henüz Kural Eklenmemiş")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.appTextSecondary)
                Text("Admin panelinden kural ekleyebilirsiniz")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.appTextTertiary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(48)
        .background(Color.appCard)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.appCardBorder, lineWidth: 1)
        )
    }
}

// MARK: - RuleRow
struct RuleRow: View {
    let rule: Rule
    let index: Int
    let isLast: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 14) {
                // Number badge
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color.appPrimary, Color.appPrimaryLight],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 28, height: 28)

                    Text("\(index)")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
                .padding(.top, 1)

                // Rule text
                Text(rule.text)
                    .font(.system(size: 15))
                    .foregroundStyle(Color.appTextSecondary)
                    .lineSpacing(5)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 15)

            // Separator
            if !isLast {
                Rectangle()
                    .fill(Color.appCardBorder)
                    .frame(height: 1)
                    .padding(.horizontal, 16)
            }
        }
    }
}

// MARK: - ShimmerRuleRow
struct ShimmerRuleRow: View {
    let isLast: Bool
    @State private var phase: CGFloat = -1.0

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 14) {
                // Circle shimmer
                Circle()
                    .fill(shimmerGradient)
                    .frame(width: 28, height: 28)

                // Text lines shimmer
                VStack(alignment: .leading, spacing: 8) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(shimmerGradient)
                        .frame(height: 13)
                        .frame(maxWidth: .infinity)

                    RoundedRectangle(cornerRadius: 4)
                        .fill(shimmerGradient)
                        .frame(height: 13)
                        .frame(maxWidth: 220)

                    RoundedRectangle(cornerRadius: 4)
                        .fill(shimmerGradient)
                        .frame(height: 13)
                        .frame(maxWidth: 160)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 15)

            if !isLast {
                Rectangle()
                    .fill(Color.appCardBorder)
                    .frame(height: 1)
                    .padding(.horizontal, 16)
            }
        }
        .onAppear {
            withAnimation(.linear(duration: 1.4).repeatForever(autoreverses: false)) {
                phase = 1.5
            }
        }
    }

    var shimmerGradient: LinearGradient {
        LinearGradient(
            stops: [
                .init(color: Color.appCardBorder, location: 0),
                .init(color: Color.appTextSecondary.opacity(0.7), location: 0.45),
                .init(color: Color.appCardBorder, location: 1)
            ],
            startPoint: .init(x: phase - 0.5, y: 0),
            endPoint: .init(x: phase + 0.5, y: 0)
        )
    }
}

// MARK: - RulesViewModel
class RulesViewModel: ObservableObject {
    @Published var rules: [Rule] = []
    @Published var isLoading = false
    @Published var errorMessage: String? = nil

    func load() async {
        await MainActor.run { isLoading = true; errorMessage = nil }
        do {
            struct Resp: Decodable {
                let ok: Bool?
                let rules: [Rule]?
            }
            let r: Resp = try await APIClient.shared.get("rules/list", params: [:])
            await MainActor.run {
                self.rules = (r.rules ?? []).sorted { $0.sortOrder < $1.sortOrder }
                self.isLoading = false
            }
        } catch {
            await MainActor.run {
                self.errorMessage = error.localizedDescription
                self.isLoading = false
            }
        }
    }
}
