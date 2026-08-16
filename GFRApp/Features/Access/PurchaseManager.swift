import Foundation
import StoreKit

@MainActor
final class PurchaseManager: ObservableObject {
    enum ProductID {
        static let trial = "com.hardytee.GFRApp.trial14day"
        static let lifetime = "com.hardytee.GFRApp.lifetime"
        static let all = [trial, lifetime]
    }

    @Published private(set) var accessState: AppAccessState = .loading
    @Published private(set) var trialProduct: Product?
    @Published private(set) var lifetimeProduct: Product?
    @Published private(set) var isLoadingProducts = false
    @Published private(set) var isProcessingPurchase = false
    @Published private(set) var message: String?

    private var hasStarted = false
    private var transactionUpdatesTask: Task<Void, Never>?
    private var expirationTask: Task<Void, Never>?
    private var refreshTask: Task<Void, Never>?
    private var refreshRequestNumber = 0
    private let now: @Sendable () -> Date
    private let debugAccessOverride: AppAccessState?

    init(
        now: @escaping @Sendable () -> Date = { .now },
        arguments: [String] = ProcessInfo.processInfo.arguments
    ) {
        self.now = now

        #if DEBUG
        if arguments.contains("-access-unlocked") {
            debugAccessOverride = .lifetime
        } else if arguments.contains("-access-trial-active") {
            debugAccessOverride = .trialActive(
                expiresAt: now().addingTimeInterval(7 * TrialAccessPolicy.secondsPerDay)
            )
        } else if arguments.contains("-access-trial-expired") {
            debugAccessOverride = .trialExpired(
                expiresAt: now().addingTimeInterval(-TrialAccessPolicy.secondsPerDay)
            )
        } else if arguments.contains("-access-trial-not-started") {
            debugAccessOverride = .trialNotStarted
        } else {
            debugAccessOverride = nil
        }
        #else
        debugAccessOverride = nil
        #endif
    }

    isolated deinit {
        transactionUpdatesTask?.cancel()
        expirationTask?.cancel()
        refreshTask?.cancel()
    }

    var lifetimePrice: String? {
        lifetimeProduct?.displayPrice
    }

    var canStartTrial: Bool {
        trialProduct != nil && lifetimeProduct != nil && !isProcessingPurchase
    }

    var canBuyLifetime: Bool {
        lifetimeProduct != nil && !isProcessingPurchase
    }

    func start() async {
        if let debugAccessOverride {
            accessState = debugAccessOverride
            return
        }

        guard !hasStarted else {
            await refreshAccess()
            return
        }

        hasStarted = true
        observeTransactionUpdates()
        await refreshAccess()
        await loadProducts()
    }

    func refreshForForeground() async {
        await refreshAccess()
        if trialProduct == nil || lifetimeProduct == nil {
            await loadProducts()
        }
    }

    func loadProducts() async {
        guard debugAccessOverride == nil else { return }

        isLoadingProducts = true
        defer { isLoadingProducts = false }

        do {
            let products = try await Product.products(for: ProductID.all)
            guard let trial = products.first(where: { $0.id == ProductID.trial }),
                  let lifetime = products.first(where: { $0.id == ProductID.lifetime }) else {
                trialProduct = nil
                lifetimeProduct = nil
                message = "Produk App Store belum tersedia. Periksa koneksi lalu coba lagi."
                return
            }

            guard trial.type == .nonConsumable,
                  trial.price == .zero,
                  lifetime.type == .nonConsumable,
                  lifetime.price > .zero else {
                trialProduct = nil
                lifetimeProduct = nil
                message = "Konfigurasi produk App Store belum sesuai. Silakan hubungi pengembang."
                return
            }

            trialProduct = trial
            lifetimeProduct = lifetime
            message = nil
        } catch {
            message = "Produk App Store tidak dapat dimuat. Periksa koneksi lalu coba lagi."
        }
    }

    func startTrial() async {
        guard let trialProduct, lifetimeProduct != nil else {
            message = "Uji coba dan harga akses seumur hidup belum tersedia. Muat ulang produk App Store lalu coba lagi."
            return
        }

        await purchase(trialProduct)
    }

    func buyLifetime() async {
        guard let lifetimeProduct else {
            message = "Akses seumur hidup belum tersedia. Muat ulang produk App Store lalu coba lagi."
            return
        }

        await purchase(lifetimeProduct)
    }

    func restorePurchases() async {
        guard debugAccessOverride == nil else { return }

        isProcessingPurchase = true
        message = nil
        defer { isProcessingPurchase = false }

        do {
            try await AppStore.sync()
            await refreshAccess()

            switch accessState {
            case .lifetime:
                message = "Akses seumur hidup berhasil dipulihkan."
            case .trialActive:
                message = "Uji coba aktif berhasil dipulihkan."
            case .trialExpired:
                message = "Uji coba yang dipulihkan telah berakhir."
            case .trialNotStarted:
                message = "Tidak ada pembelian sebelumnya untuk dipulihkan."
            case .loading:
                break
            }
        } catch {
            message = "Pembelian tidak dapat dipulihkan. Periksa koneksi lalu coba lagi."
        }
    }

    func clearMessage() {
        message = nil
    }

    private func purchase(_ product: Product) async {
        isProcessingPurchase = true
        message = nil
        defer { isProcessingPurchase = false }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verificationResult):
                switch verificationResult {
                case .verified(let transaction):
                    await refreshAccess(including: transaction)
                    await transaction.finish()
                case .unverified:
                    message = "Transaksi tidak dapat diverifikasi. Tidak ada akses yang dibuka."
                }
            case .pending:
                message = "Transaksi menunggu persetujuan. Akses akan diperbarui setelah disetujui."
            case .userCancelled:
                break
            @unknown default:
                message = "Status transaksi belum dikenali. Coba periksa kembali pembelian Anda."
            }
        } catch {
            message = "Pembelian tidak berhasil. Silakan coba lagi."
        }
    }

    private func observeTransactionUpdates() {
        transactionUpdatesTask?.cancel()
        transactionUpdatesTask = Task { [weak self] in
            for await result in Transaction.updates {
                guard !Task.isCancelled, let self else { return }

                switch result {
                case .verified(let transaction):
                    await self.refreshAccess(including: transaction)
                    await transaction.finish()
                case .unverified:
                    self.message = "Perubahan transaksi tidak dapat diverifikasi."
                }
            }
        }
    }

    private func refreshAccess(including additionalTransaction: Transaction? = nil) async {
        if let debugAccessOverride {
            accessState = debugAccessOverride
            return
        }

        refreshRequestNumber &+= 1
        let requestNumber = refreshRequestNumber
        let previousRefresh = refreshTask
        let currentRefresh = Task { @MainActor [weak self] in
            await previousRefresh?.value
            guard !Task.isCancelled, let self else { return }
            await self.performAccessRefresh(including: additionalTransaction)
        }

        refreshTask = currentRefresh
        await currentRefresh.value

        if refreshRequestNumber == requestNumber {
            refreshTask = nil
        }
    }

    private func performAccessRefresh(including additionalTransaction: Transaction?) async {

        var trialPurchaseDate: Date?
        var ownsLifetimeUnlock = false
        var encounteredUnverifiedTransaction = false

        for await result in Transaction.currentEntitlements {
            switch result {
            case .verified(let transaction):
                guard transaction.revocationDate == nil else { continue }

                switch transaction.productID {
                case ProductID.lifetime:
                    ownsLifetimeUnlock = true
                case ProductID.trial:
                    if let existingDate = trialPurchaseDate {
                        trialPurchaseDate = min(existingDate, transaction.purchaseDate)
                    } else {
                        trialPurchaseDate = transaction.purchaseDate
                    }
                default:
                    break
                }
            case .unverified:
                encounteredUnverifiedTransaction = true
            }
        }

        if let additionalTransaction, additionalTransaction.revocationDate == nil {
            switch additionalTransaction.productID {
            case ProductID.lifetime:
                ownsLifetimeUnlock = true
            case ProductID.trial:
                if let existingDate = trialPurchaseDate {
                    trialPurchaseDate = min(existingDate, additionalTransaction.purchaseDate)
                } else {
                    trialPurchaseDate = additionalTransaction.purchaseDate
                }
            default:
                break
            }
        }

        accessState = TrialAccessPolicy.resolve(
            trialPurchaseDate: trialPurchaseDate,
            ownsLifetimeUnlock: ownsLifetimeUnlock,
            now: now()
        )
        scheduleExpirationIfNeeded()

        if encounteredUnverifiedTransaction {
            message = "Sebagian transaksi tidak dapat diverifikasi dan tidak digunakan untuk membuka akses."
        }
    }

    private func scheduleExpirationIfNeeded() {
        expirationTask?.cancel()
        expirationTask = nil

        guard case .trialActive(let expiresAt) = accessState else { return }
        let delay = max(0, expiresAt.timeIntervalSince(now()))

        expirationTask = Task { [weak self] in
            do {
                try await Task.sleep(for: .seconds(delay))
            } catch {
                return
            }

            guard !Task.isCancelled, let self else { return }
            await self.refreshAccess()
        }
    }
}
