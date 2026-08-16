import SwiftUI
import UIKit

@main
struct GFRApp: App {
    @StateObject private var purchaseManager = PurchaseManager()

    init() {
        let segmentedControl = UISegmentedControl.appearance()
        segmentedControl.backgroundColor = UIColor(named: "ControlSurface")
        segmentedControl.selectedSegmentTintColor = UIColor(named: "AccentColor")
        segmentedControl.setTitleTextAttributes(
            [.foregroundColor: UIColor(named: "TextPrimary") ?? UIColor.label],
            for: .normal
        )
        segmentedControl.setTitleTextAttributes(
            [.foregroundColor: UIColor(named: "OnAccent") ?? UIColor.systemBackground],
            for: .selected
        )
    }

    var body: some Scene {
        WindowGroup {
            AccessGateView(purchaseManager: purchaseManager)
                .tint(AppColor.accent)
        }
    }
}
