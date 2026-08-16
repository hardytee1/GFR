import XCTest

final class CalculatorUITests: XCTestCase {
    private enum Identifier {
        static let methodNotice = "calculator.methodNotice"
        static let patientGroup = "calculator.patientGroup"
        static let height = "calculator.height"
        static let ageClear = "calculator.age.clear"
        static let heightClear = "calculator.height.clear"
        static let creatinineClear = "calculator.creatinine.clear"
        static let inputPrevious = "calculator.inputPrevious"
        static let inputNext = "calculator.inputNext"
        static let inputDone = "calculator.inputDone"
        static let sex = "calculator.sex"
        static let validation = "calculator.validation"
        static let result = "calculator.result"
        static let resultValue = "calculator.resultValue"
        static let referenceRange = "calculator.referenceRange"
        static let comparisonStatus = "calculator.comparisonStatus"
        static let belowRangePercentage = "calculator.belowRangePercentage"
        static let aboveRangeDifference = "calculator.aboveRangeDifference"
        static let detailsLink = "calculator.detailsLink"
        static let detailsComparisonStatus = "calculator.detailsComparisonStatus"
        static let detailsBelowRangePercentage = "calculator.detailsBelowRangePercentage"
        static let detailsAboveRangeDifference = "calculator.detailsAboveRangeDifference"
        static let infoButton = "calculator.infoButton"
        static let paywallTitle = "access.paywall.title"
        static let paywallDisclosure = "access.paywall.disclosure"
        static let trialBanner = "access.trial.banner"
    }

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testTrialOfferExplainsDurationLockAndNoAutomaticCharge() {
        let app = launchApplication(accessArgument: "-access-trial-not-started")
        let title = element(Identifier.paywallTitle, in: app)
        let disclosure = element(Identifier.paywallDisclosure, in: app)

        XCTAssertTrue(title.waitForExistence(timeout: 5))
        XCTAssertEqual(title.label, "Coba gratis selama 14 hari")
        XCTAssertTrue(disclosure.waitForExistence(timeout: 2))
        XCTAssertTrue(app.staticTexts["Tanpa langganan"].exists)
        XCTAssertTrue(
            app.staticTexts[
                "Uji coba tidak menagih otomatis. Akses seumur hidup adalah pembelian satu kali."
            ].exists
        )
        XCTAssertFalse(app.staticTexts["Data pasien"].exists)
    }

    @MainActor
    func testExpiredTrialLocksCalculatorAndOffersLifetimeAccess() {
        let app = launchApplication(accessArgument: "-access-trial-expired")
        let title = element(Identifier.paywallTitle, in: app)

        XCTAssertTrue(title.waitForExistence(timeout: 5))
        XCTAssertEqual(title.label, "Uji coba telah berakhir")
        XCTAssertTrue(app.staticTexts["Pembelian satu kali • tidak kedaluwarsa"].exists)
        XCTAssertFalse(app.staticTexts["Data pasien"].exists)
    }

    @MainActor
    func testActiveTrialShowsCalculatorAndRemainingTimeBanner() {
        let app = launchApplication(accessArgument: "-access-trial-active")

        XCTAssertTrue(element(Identifier.trialBanner, in: app).waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Data pasien"].exists)
        XCTAssertTrue(app.staticTexts["Uji coba • 7 hari tersisa"].exists)
    }

    @MainActor
    func testInitialStateHidesMethodNoticeAndResult() {
        let app = launchApplication()

        XCTAssertTrue(app.staticTexts["Data pasien"].waitForExistence(timeout: 5))
        XCTAssertTrue(element(Identifier.patientGroup, in: app).exists)
        XCTAssertTrue(app.staticTexts["(P)reterm"].exists)
        XCTAssertFalse(element(Identifier.methodNotice, in: app).exists)
        XCTAssertFalse(element(Identifier.result, in: app).exists)
    }

    @MainActor
    func testSampleCalculationDisplaysResultAndOpensDetails() {
        let app = launchApplication(arguments: ["-sample-calculation"])
        let result = element(Identifier.result, in: app)
        let resultValue = element(Identifier.resultValue, in: app)
        let referenceRange = element(Identifier.referenceRange, in: app)
        let comparisonStatus = element(Identifier.comparisonStatus, in: app)

        XCTAssertTrue(result.waitForExistence(timeout: 5))
        XCTAssertTrue(resultValue.waitForExistence(timeout: 2))
        XCTAssertEqual(
            resultValue.value as? String,
            "87,43 mililiter per menit per 1,73 meter persegi"
        )
        XCTAssertTrue(referenceRange.waitForExistence(timeout: 2))
        XCTAssertEqual(
            referenceRange.value as? String,
            "84,00 hingga 108,40 mililiter per menit per 1,73 meter persegi"
        )
        XCTAssertTrue(comparisonStatus.waitForExistence(timeout: 2))
        XCTAssertEqual(comparisonStatus.label, "Status perbandingan e-LFG")
        XCTAssertEqual(comparisonStatus.value as? String, "Dalam rentang pembanding")
        XCTAssertFalse(element(Identifier.belowRangePercentage, in: app).exists)
        XCTAssertFalse(app.staticTexts["Penurunan dari baseline (%)"].exists)
        XCTAssertFalse(app.staticTexts["Penurunan dari midline (%)"].exists)

        let detailsLink = element(Identifier.detailsLink, in: app)
        XCTAssertTrue(detailsLink.waitForExistence(timeout: 2))
        detailsLink.tap()

        XCTAssertTrue(app.navigationBars["Rincian perhitungan"].waitForExistence(timeout: 5))
        let detailsStatus = element(Identifier.detailsComparisonStatus, in: app)
        XCTAssertTrue(detailsStatus.waitForExistence(timeout: 2))
        XCTAssertEqual(detailsStatus.value as? String, "Dalam rentang pembanding")
        XCTAssertFalse(element(Identifier.detailsBelowRangePercentage, in: app).exists)
        XCTAssertFalse(app.staticTexts["Penurunan dari baseline (%)"].exists)
        XCTAssertFalse(app.staticTexts["Penurunan dari midline (%)"].exists)
    }

    @MainActor
    func testBelowRangeShowsPositiveBoundaryPercentageOnResultAndDetails() {
        let app = launchApplication(arguments: ["-sample-below-range"])
        let comparisonStatus = element(Identifier.comparisonStatus, in: app)
        let belowRangePercentage = element(Identifier.belowRangePercentage, in: app)

        XCTAssertTrue(comparisonStatus.waitForExistence(timeout: 5))
        XCTAssertEqual(comparisonStatus.label, "Status perbandingan e-LFG")
        XCTAssertEqual(comparisonStatus.value as? String, "Di bawah rentang pembanding")
        XCTAssertTrue(belowRangePercentage.waitForExistence(timeout: 2))
        XCTAssertEqual(
            belowRangePercentage.label,
            "Selisih dari batas bawah rentang pembanding"
        )
        XCTAssertEqual(
            belowRangePercentage.value as? String,
            "73,24 persen di bawah batas bawah rentang pembanding"
        )
        XCTAssertFalse(app.staticTexts["Penurunan dari baseline (%)"].exists)
        XCTAssertFalse(app.staticTexts["Penurunan dari midline (%)"].exists)

        let detailsLink = element(Identifier.detailsLink, in: app)
        XCTAssertTrue(detailsLink.waitForExistence(timeout: 2))
        detailsLink.tap()

        XCTAssertTrue(app.navigationBars["Rincian perhitungan"].waitForExistence(timeout: 5))
        let detailsStatus = element(Identifier.detailsComparisonStatus, in: app)
        XCTAssertTrue(detailsStatus.waitForExistence(timeout: 2))
        XCTAssertEqual(detailsStatus.value as? String, "Di bawah rentang pembanding")
        let detailsPercentage = element(Identifier.detailsBelowRangePercentage, in: app)
        XCTAssertTrue(detailsPercentage.waitForExistence(timeout: 2))
        XCTAssertEqual(
            detailsPercentage.value as? String,
            "73,24 persen di bawah batas bawah rentang pembanding"
        )
        XCTAssertFalse(app.staticTexts["Penurunan dari baseline (%)"].exists)
        XCTAssertFalse(app.staticTexts["Penurunan dari midline (%)"].exists)
    }

    @MainActor
    func testAboveRangeShowsStatusWithoutPercentageOnResultAndDetails() {
        let app = launchApplication(arguments: ["-sample-above-range"])
        let comparisonStatus = element(Identifier.comparisonStatus, in: app)

        XCTAssertTrue(comparisonStatus.waitForExistence(timeout: 5))
        XCTAssertEqual(comparisonStatus.label, "Status perbandingan e-LFG")
        XCTAssertEqual(comparisonStatus.value as? String, "Di atas rentang pembanding")
        XCTAssertFalse(element(Identifier.belowRangePercentage, in: app).exists)
        XCTAssertFalse(element(Identifier.aboveRangeDifference, in: app).exists)
        XCTAssertFalse(app.staticTexts["Penurunan dari baseline (%)"].exists)
        XCTAssertFalse(app.staticTexts["Penurunan dari midline (%)"].exists)

        let detailsLink = element(Identifier.detailsLink, in: app)
        XCTAssertTrue(detailsLink.waitForExistence(timeout: 2))
        detailsLink.tap()

        XCTAssertTrue(app.navigationBars["Rincian perhitungan"].waitForExistence(timeout: 5))
        let detailsStatus = element(Identifier.detailsComparisonStatus, in: app)
        XCTAssertTrue(detailsStatus.waitForExistence(timeout: 2))
        XCTAssertEqual(detailsStatus.value as? String, "Di atas rentang pembanding")
        XCTAssertFalse(element(Identifier.detailsBelowRangePercentage, in: app).exists)
        XCTAssertFalse(element(Identifier.detailsAboveRangeDifference, in: app).exists)
        XCTAssertFalse(app.staticTexts["Penurunan dari baseline (%)"].exists)
        XCTAssertFalse(app.staticTexts["Penurunan dari midline (%)"].exists)
    }

    @MainActor
    func testTinyAboveRangeShowsBoundaryQualifierOnResultAndDetails() {
        let app = launchApplication(arguments: ["-sample-tiny-above-range"])
        let comparisonStatus = element(Identifier.comparisonStatus, in: app)
        let aboveRangeDifference = element(Identifier.aboveRangeDifference, in: app)

        XCTAssertTrue(comparisonStatus.waitForExistence(timeout: 5))
        XCTAssertEqual(comparisonStatus.label, "Status perbandingan e-LFG")
        XCTAssertEqual(comparisonStatus.value as? String, "Di atas rentang pembanding")
        XCTAssertTrue(aboveRangeDifference.waitForExistence(timeout: 2))
        XCTAssertEqual(
            aboveRangeDifference.label,
            "Selisih dari batas atas rentang pembanding"
        )
        XCTAssertEqual(
            aboveRangeDifference.value as? String,
            "kurang dari 0,01 mililiter per menit per 1,73 meter persegi di atas batas atas rentang pembanding"
        )
        XCTAssertFalse(element(Identifier.belowRangePercentage, in: app).exists)
        XCTAssertFalse(app.staticTexts["Penurunan dari baseline (%)"].exists)
        XCTAssertFalse(app.staticTexts["Penurunan dari midline (%)"].exists)

        let detailsLink = element(Identifier.detailsLink, in: app)
        XCTAssertTrue(detailsLink.waitForExistence(timeout: 2))
        detailsLink.tap()

        XCTAssertTrue(app.navigationBars["Rincian perhitungan"].waitForExistence(timeout: 5))
        let detailsStatus = element(Identifier.detailsComparisonStatus, in: app)
        XCTAssertTrue(detailsStatus.waitForExistence(timeout: 2))
        XCTAssertEqual(detailsStatus.value as? String, "Di atas rentang pembanding")
        let detailsDifference = element(Identifier.detailsAboveRangeDifference, in: app)
        XCTAssertTrue(detailsDifference.waitForExistence(timeout: 2))
        XCTAssertEqual(
            detailsDifference.label,
            "Selisih dari batas atas rentang pembanding"
        )
        XCTAssertEqual(
            detailsDifference.value as? String,
            "kurang dari 0,01 mililiter per menit per 1,73 meter persegi di atas batas atas rentang pembanding"
        )
        XCTAssertFalse(element(Identifier.detailsBelowRangePercentage, in: app).exists)
        XCTAssertFalse(app.staticTexts["Penurunan dari baseline (%)"].exists)
        XCTAssertFalse(app.staticTexts["Penurunan dari midline (%)"].exists)
    }

    @MainActor
    func testTinyBelowRangeFixtureKeepsLessThanPercentageOnResultAndDetails() {
        let app = launchApplication(arguments: ["-sample-tiny-below-range"])
        let comparisonStatus = element(Identifier.comparisonStatus, in: app)
        let belowRangePercentage = element(Identifier.belowRangePercentage, in: app)

        XCTAssertTrue(comparisonStatus.waitForExistence(timeout: 5))
        XCTAssertEqual(comparisonStatus.label, "Status perbandingan e-LFG")
        XCTAssertEqual(comparisonStatus.value as? String, "Di bawah rentang pembanding")
        XCTAssertTrue(belowRangePercentage.waitForExistence(timeout: 2))
        XCTAssertEqual(
            belowRangePercentage.label,
            "Selisih dari batas bawah rentang pembanding"
        )
        XCTAssertEqual(
            belowRangePercentage.value as? String,
            "kurang dari 0,01 persen di bawah batas bawah rentang pembanding"
        )
        XCTAssertFalse(element(Identifier.aboveRangeDifference, in: app).exists)
        XCTAssertFalse(app.staticTexts["Penurunan dari baseline (%)"].exists)
        XCTAssertFalse(app.staticTexts["Penurunan dari midline (%)"].exists)

        let detailsLink = element(Identifier.detailsLink, in: app)
        XCTAssertTrue(detailsLink.waitForExistence(timeout: 2))
        detailsLink.tap()

        XCTAssertTrue(app.navigationBars["Rincian perhitungan"].waitForExistence(timeout: 5))
        let detailsStatus = element(Identifier.detailsComparisonStatus, in: app)
        XCTAssertTrue(detailsStatus.waitForExistence(timeout: 2))
        XCTAssertEqual(detailsStatus.value as? String, "Di bawah rentang pembanding")
        let detailsPercentage = element(Identifier.detailsBelowRangePercentage, in: app)
        XCTAssertTrue(detailsPercentage.waitForExistence(timeout: 2))
        XCTAssertEqual(
            detailsPercentage.value as? String,
            "kurang dari 0,01 persen di bawah batas bawah rentang pembanding"
        )
        XCTAssertFalse(element(Identifier.detailsAboveRangeDifference, in: app).exists)
        XCTAssertFalse(app.staticTexts["Penurunan dari baseline (%)"].exists)
        XCTAssertFalse(app.staticTexts["Penurunan dari midline (%)"].exists)
    }

    @MainActor
    func testInformationButtonPresentsInformationSheet() {
        let app = launchApplication()
        let infoButton = element(Identifier.infoButton, in: app)

        XCTAssertTrue(infoButton.waitForExistence(timeout: 5))
        infoButton.tap()

        XCTAssertTrue(app.navigationBars["Tentang kalkulator ini"].waitForExistence(timeout: 5))
        XCTAssertTrue(element(Identifier.methodNotice, in: app).exists)
        XCTAssertTrue(app.staticTexts["Keterbatasan"].exists)
    }

    @MainActor
    func testHeaderHidesWhileScrollingAndReturnsAtTop() {
        let app = launchApplication(arguments: ["-sample-calculation"])
        let infoButton = element(Identifier.infoButton, in: app)

        XCTAssertTrue(infoButton.waitForExistence(timeout: 5))

        app.swipeUp()
        XCTAssertFalse(infoButton.isHittable)

        app.swipeDown()
        XCTAssertTrue(infoButton.isHittable)
    }

    @MainActor
    func testSexRequiredStateWithholdsResultUntilSelection() {
        let app = launchApplication(arguments: ["-sample-sex-required"])
        let sexPicker = element(Identifier.sex, in: app)

        XCTAssertTrue(sexPicker.waitForExistence(timeout: 5))
        XCTAssertFalse(element(Identifier.result, in: app).exists)

        let femaleOption = app.buttons["Perempuan (P)"].firstMatch
        XCTAssertTrue(femaleOption.waitForExistence(timeout: 2))
        femaleOption.tap()

        XCTAssertTrue(element(Identifier.result, in: app).waitForExistence(timeout: 5))
    }

    @MainActor
    func testInvalidMeasurementShowsValidationAndHidesResult() {
        let app = launchApplication(arguments: ["-sample-calculation"])
        let heightField = app.textFields.matching(identifier: Identifier.height).firstMatch

        XCTAssertTrue(element(Identifier.result, in: app).waitForExistence(timeout: 5))
        XCTAssertTrue(heightField.waitForExistence(timeout: 2))

        heightField.tap()
        let clearButton = element(Identifier.heightClear, in: app)
        XCTAssertTrue(clearButton.waitForExistence(timeout: 2))
        clearButton.tap()
        heightField.typeText("0")

        XCTAssertEqual(heightField.value as? String, "0")
        XCTAssertFalse(element(Identifier.validation, in: app).exists)

        let doneButton = element(Identifier.inputDone, in: app)
        XCTAssertTrue(doneButton.waitForExistence(timeout: 2))
        doneButton.tap()

        XCTAssertTrue(element(Identifier.validation, in: app).waitForExistence(timeout: 5))
        XCTAssertFalse(element(Identifier.result, in: app).exists)
    }

    @MainActor
    func testTappingHeightShowsItsClearButton() {
        let app = launchApplication(arguments: ["-sample-calculation"])
        let heightField = app.textFields.matching(identifier: Identifier.height).firstMatch

        XCTAssertTrue(heightField.waitForExistence(timeout: 5))
        heightField.tap()

        XCTAssertTrue(element(Identifier.heightClear, in: app).waitForExistence(timeout: 2))
    }

    @MainActor
    func testKeyboardNavigationMovesBetweenHeightAndCreatinine() {
        let app = launchApplication(arguments: ["-sample-calculation"])
        let heightField = app.textFields.matching(identifier: Identifier.height).firstMatch

        XCTAssertTrue(heightField.waitForExistence(timeout: 5))
        heightField.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 2))
        XCTAssertTrue(element(Identifier.heightClear, in: app).waitForExistence(timeout: 2))

        let nextButton = element(Identifier.inputNext, in: app)
        XCTAssertTrue(nextButton.waitForExistence(timeout: 2))
        nextButton.tap()

        XCTAssertTrue(app.keyboards.firstMatch.exists)
        XCTAssertTrue(element(Identifier.creatinineClear, in: app).waitForExistence(timeout: 2))

        let previousButton = element(Identifier.inputPrevious, in: app)
        XCTAssertTrue(previousButton.waitForExistence(timeout: 2))
        previousButton.tap()

        XCTAssertTrue(app.keyboards.firstMatch.exists)
        XCTAssertTrue(element(Identifier.heightClear, in: app).waitForExistence(timeout: 2))
    }

    @MainActor
    func testKeyboardDoneDismissesNumericKeyboard() {
        let app = launchApplication(arguments: ["-sample-calculation"])
        let heightField = app.textFields.matching(identifier: Identifier.height).firstMatch

        XCTAssertTrue(heightField.waitForExistence(timeout: 5))
        heightField.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 2))

        let doneButton = element(Identifier.inputDone, in: app)
        XCTAssertTrue(doneButton.waitForExistence(timeout: 2))
        doneButton.tap()

        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 2))
    }

    @MainActor
    private func launchApplication(
        arguments: [String] = [],
        accessArgument: String = "-access-unlocked"
    ) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [accessArgument] + arguments
        app.launch()
        return app
    }

    @MainActor
    private func element(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

}
