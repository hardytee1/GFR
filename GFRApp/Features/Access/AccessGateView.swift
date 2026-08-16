import SwiftUI
import UIKit

struct AccessGateView: View {
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject var purchaseManager: PurchaseManager
    @State private var isShowingLifetimeUnlock = false

    var body: some View {
        accessContent
            .task {
                await purchaseManager.start()
            }
            .onChange(of: scenePhase) { _, nextPhase in
                guard nextPhase == .active else { return }
                Task {
                    await purchaseManager.refreshForForeground()
                }
            }
            .onChange(of: purchaseManager.accessState) { _, nextState in
                guard case .trialActive = nextState else {
                    isShowingLifetimeUnlock = false
                    return
                }
            }
            .onChange(of: purchaseManager.message) { _, message in
                guard let message else { return }
                UIAccessibility.post(notification: .announcement, argument: message)
            }
            .sheet(isPresented: $isShowingLifetimeUnlock) {
                PaywallView(
                    purchaseManager: purchaseManager,
                    context: .duringTrial,
                    allowsDismissal: true
                )
                .presentationBackground(AppColor.canvas)
            }
    }

    @ViewBuilder
    private var accessContent: some View {
        switch purchaseManager.accessState {
        case .loading:
            AccessLoadingView()
        case .trialNotStarted:
            PaywallView(
                purchaseManager: purchaseManager,
                context: .beforeTrial,
                allowsDismissal: false
            )
        case .trialActive(let expiresAt):
            CalculatorView(trialExpiresAt: expiresAt) {
                purchaseManager.clearMessage()
                isShowingLifetimeUnlock = true
            }
        case .trialExpired(let expiresAt):
            PaywallView(
                purchaseManager: purchaseManager,
                context: .expired(expiresAt: expiresAt),
                allowsDismissal: false
            )
        case .lifetime:
            CalculatorView()
        }
    }
}

private struct AccessLoadingView: View {
    var body: some View {
        ZStack {
            AppColor.canvas
                .ignoresSafeArea()

            VStack(spacing: 16) {
                ProgressView()
                    .controlSize(.large)
                    .tint(AppColor.accent)

                Text("Memeriksa akses…")
                    .font(.body)
                    .foregroundStyle(AppColor.textSecondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Memeriksa akses aplikasi")
        .accessibilityIdentifier("access.loading")
    }
}

struct TrialStatusBanner: View {
    let expiresAt: Date
    let unlockAction: () -> Void

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            HStack(spacing: 12) {
                Image(systemName: "clock")
                    .font(.body.weight(.semibold))
                    .accessibilityHidden(true)

                Text(trialStatus(at: context.date))
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Spacer(minLength: 4)

                Button("Buka selamanya", action: unlockAction)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppColor.onAccent)
                    .frame(minHeight: 44)
                    .accessibilityHint("Menampilkan pembelian satu kali untuk akses seumur hidup")
                    .accessibilityIdentifier("access.trial.unlock")
            }
            .foregroundStyle(AppColor.onAccent)
            .padding(.horizontal, 16)
            .background(AppColor.accent)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("access.trial.banner")
        }
    }

    private func trialStatus(at date: Date) -> String {
        let days = AppAccessState.trialActive(expiresAt: expiresAt)
            .remainingTrialDays(at: date) ?? 0

        if days <= 1 {
            return "Uji coba • kurang dari 1 hari"
        }
        return "Uji coba • \(days) hari tersisa"
    }
}

struct PaywallView: View {
    enum Context: Equatable {
        case beforeTrial
        case duringTrial
        case expired(expiresAt: Date)
    }

    @Environment(\.dismiss) private var dismiss
    @ObservedObject var purchaseManager: PurchaseManager
    let context: Context
    let allowsDismissal: Bool
    @State private var isShowingInformation = false

    var body: some View {
        NavigationStack {
            ZStack {
                AppColor.canvas
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        paywallHeader
                        accessSummaryCard
                        purchaseActions
                        supportingActions
                    }
                    .frame(maxWidth: 560, alignment: .leading)
                    .padding(20)
                    .frame(maxWidth: .infinity)
                }
            }
            .toolbarBackground(AppColor.canvas, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                if allowsDismissal {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Tutup") {
                            dismiss()
                        }
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isShowingInformation = true
                    } label: {
                        Image(systemName: "info.circle")
                    }
                    .accessibilityLabel("Tentang kalkulator")
                    .accessibilityHint("Menampilkan metode, keterbatasan, dan privasi")
                    .accessibilityIdentifier("access.information")
                }
            }
            .sheet(isPresented: $isShowingInformation) {
                CalculationInformationView()
                    .presentationBackground(AppColor.canvas)
            }
        }
    }

    private var paywallHeader: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: headerSymbol)
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(AppColor.accent)
                .accessibilityHidden(true)

            Text(headerTitle)
                .font(.system(.largeTitle, design: .serif, weight: .semibold))
                .foregroundStyle(AppColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("access.paywall.title")

            Text(headerMessage)
                .font(.body)
                .foregroundStyle(AppColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var accessSummaryCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            AccessBenefitRow(
                symbol: "function",
                title: "Kalkulator lengkap",
                detail: "Input pasien, estimasi e-LFG, rentang pembanding, dan rincian perhitungan."
            )

            Divider()
                .overlay(AppColor.separator)

            AccessBenefitRow(
                symbol: "lock.shield",
                title: "Tetap privat",
                detail: "Perhitungan dilakukan di perangkat dan informasi pasien tidak disimpan."
            )

            Divider()
                .overlay(AppColor.separator)

            AccessBenefitRow(
                symbol: "creditcard.trianglebadge.exclamationmark",
                title: "Tanpa langganan",
                detail: "Uji coba tidak menagih otomatis. Akses seumur hidup adalah pembelian satu kali."
            )
        }
        .padding(20)
        .background(AppColor.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(AppColor.separator, lineWidth: 1)
        }
        .accessibilityIdentifier("access.paywall.disclosure")
    }

    private var purchaseActions: some View {
        VStack(spacing: 12) {
            if context == .beforeTrial {
                AccessActionButton(
                    title: "Mulai uji coba gratis 14 hari",
                    subtitle: "Dikonfirmasi melalui App Store tanpa biaya",
                    systemImage: "clock.arrow.circlepath",
                    isLoading: purchaseManager.isProcessingPurchase,
                    isDisabled: !purchaseManager.canStartTrial
                ) {
                    Task {
                        await purchaseManager.startTrial()
                    }
                }
                .accessibilityIdentifier("access.paywall.startTrial")
            }

            AccessActionButton(
                title: lifetimeButtonTitle,
                subtitle: "Pembelian satu kali • tidak kedaluwarsa",
                systemImage: "infinity",
                isLoading: purchaseManager.isProcessingPurchase,
                isDisabled: !purchaseManager.canBuyLifetime
            ) {
                Task {
                    await purchaseManager.buyLifetime()
                }
            }
            .accessibilityIdentifier("access.paywall.buyLifetime")

            if purchaseManager.isLoadingProducts {
                HStack(spacing: 8) {
                    ProgressView()
                    Text("Memuat produk App Store…")
                }
                .font(.footnote)
                .foregroundStyle(AppColor.textSecondary)
                .frame(maxWidth: .infinity)
            } else if purchaseManager.trialProduct == nil || purchaseManager.lifetimeProduct == nil {
                Button("Coba muat lagi") {
                    Task {
                        await purchaseManager.loadProducts()
                    }
                }
                .font(.body.weight(.semibold))
                .foregroundStyle(AppColor.accent)
                .frame(minHeight: 44)
                .accessibilityIdentifier("access.paywall.retryProducts")
            }

            if let message = purchaseManager.message {
                Label(message, systemImage: "info.circle")
                    .font(.footnote)
                    .foregroundStyle(AppColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier("access.paywall.message")
            }
        }
    }

    private var supportingActions: some View {
        VStack(spacing: 4) {
            Button("Pulihkan pembelian") {
                Task {
                    await purchaseManager.restorePurchases()
                }
            }
            .font(.body.weight(.semibold))
            .foregroundStyle(AppColor.accent)
            .frame(minHeight: 44)
            .disabled(purchaseManager.isProcessingPurchase)
            .accessibilityHint("Memeriksa uji coba atau akses seumur hidup dari akun App Store ini")
            .accessibilityIdentifier("access.paywall.restore")

            Text("Pembelian diproses oleh Apple dan dapat dipulihkan dengan akun App Store yang sama.")
                .font(.footnote)
                .foregroundStyle(AppColor.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
    }

    private var headerSymbol: String {
        switch context {
        case .beforeTrial:
            "clock.badge.checkmark"
        case .duringTrial:
            "infinity.circle"
        case .expired:
            "lock.circle"
        }
    }

    private var headerTitle: String {
        switch context {
        case .beforeTrial:
            "Coba gratis selama 14 hari"
        case .duringTrial:
            "Buka akses seumur hidup"
        case .expired:
            "Uji coba telah berakhir"
        }
    }

    private var headerMessage: String {
        switch context {
        case .beforeTrial:
            "Akses penuh tersedia selama 14 hari sejak Anda memulai uji coba. Setelah itu, kalkulator akan terkunci sampai Anda membeli akses seumur hidup."
        case .duringTrial:
            "Gunakan kalkulator tanpa batas waktu dengan satu pembelian. Uji coba Anda tetap aktif jika Anda memilih untuk menunggu."
        case .expired(let expiresAt):
            "Uji coba 14 hari berakhir pada \(expiresAt.formatted(date: .long, time: .omitted)). Beli sekali untuk menggunakan kalkulator tanpa batas waktu."
        }
    }

    private var lifetimeButtonTitle: String {
        if let lifetimePrice = purchaseManager.lifetimePrice {
            return "Buka seumur hidup • \(lifetimePrice)"
        }
        return "Buka seumur hidup"
    }
}

private struct AccessBenefitRow: View {
    let symbol: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol)
                .font(.title3.weight(.semibold))
                .foregroundStyle(AppColor.accent)
                .frame(width: 28)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(AppColor.textPrimary)

                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(AppColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct AccessActionButton: View {
    let title: String
    let subtitle: String
    let systemImage: String
    let isLoading: Bool
    let isDisabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: systemImage)
                    .font(.title3.weight(.semibold))
                    .frame(width: 28)

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.headline)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(subtitle)
                        .font(.footnote)
                        .opacity(0.86)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                if isLoading {
                    ProgressView()
                        .tint(AppColor.onAccent)
                } else {
                    Image(systemName: "chevron.right")
                        .font(.body.weight(.semibold))
                }
            }
            .foregroundStyle(AppColor.onAccent)
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
            .background(AppColor.accent, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.5 : 1)
    }
}
