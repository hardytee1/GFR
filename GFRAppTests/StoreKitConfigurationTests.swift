#if !SWIFT_PACKAGE
import StoreKit
import StoreKitTest
import XCTest
@testable import GFRApp

@MainActor
final class StoreKitConfigurationTests: XCTestCase {
    func testLocalConfigurationLoadsBothNonConsumableProducts() async throws {
        let osVersion = ProcessInfo.processInfo.operatingSystemVersion
        if osVersion.majorVersion == 26 && (4...5).contains(osVersion.minorVersion) {
            throw XCTSkip(
                "iOS Simulator 26.4–26.5 cannot save SKTestSession configuration from xcodebuild."
            )
        }

        XCTAssertNotNil(Bundle.main.url(forResource: "Products", withExtension: "storekit"))
        let session = try SKTestSession(configurationFileNamed: "Products")
        session.disableDialogs = true
        session.clearTransactions()
        defer { session.clearTransactions() }

        let products = try await Product.products(for: PurchaseManager.ProductID.all)
        let productsByID = Dictionary(uniqueKeysWithValues: products.map { ($0.id, $0) })

        XCTAssertEqual(productsByID[PurchaseManager.ProductID.trial]?.type, .nonConsumable)
        XCTAssertEqual(productsByID[PurchaseManager.ProductID.lifetime]?.type, .nonConsumable)
        XCTAssertEqual(productsByID[PurchaseManager.ProductID.trial]?.price, .zero)
        XCTAssertGreaterThan(
            productsByID[PurchaseManager.ProductID.lifetime]?.price ?? .zero,
            .zero
        )

        let trialTransaction = try await session.buyProduct(
            identifier: PurchaseManager.ProductID.trial
        )
        let lifetimeTransaction = try await session.buyProduct(
            identifier: PurchaseManager.ProductID.lifetime
        )

        XCTAssertEqual(trialTransaction.productID, PurchaseManager.ProductID.trial)
        XCTAssertEqual(trialTransaction.productType, .nonConsumable)
        XCTAssertEqual(lifetimeTransaction.productID, PurchaseManager.ProductID.lifetime)
        XCTAssertEqual(lifetimeTransaction.productType, .nonConsumable)

        await trialTransaction.finish()
        await lifetimeTransaction.finish()
    }
}
#endif
