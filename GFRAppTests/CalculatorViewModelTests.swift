#if !SWIFT_PACKAGE
import XCTest
@testable import GFRApp

@MainActor
final class CalculatorViewModelTests: XCTestCase {
    func testMissingPatientGroupProducesNoResultOrValidationError() {
        let viewModel = CalculatorViewModel()
        viewModel.patientGroup = nil

        setMeasurements(
            on: viewModel,
            age: "11",
            unit: .months,
            height: "68",
            creatinine: "0.35"
        )

        XCTAssertNil(viewModel.patientGroup)
        XCTAssertNil(viewModel.result)
        XCTAssertNil(viewModel.validationMessage)
    }

    func testPatientGroupDefaultsToPretermWithoutCalculatingIncompleteInput() {
        let viewModel = CalculatorViewModel()

        XCTAssertEqual(viewModel.patientGroup, .pretermNeonate)
        XCTAssertNil(viewModel.result)
        XCTAssertNil(viewModel.validationMessage)
    }

    func testMissingRequiredSexProducesNoResultOrValidationError() {
        let viewModel = CalculatorViewModel()
        viewModel.patientGroup = .childOrAdolescent
        setMeasurements(
            on: viewModel,
            age: "13",
            unit: .years,
            height: "150",
            creatinine: "1.00"
        )

        XCTAssertTrue(viewModel.needsSex)
        XCTAssertNil(viewModel.sex)
        XCTAssertNil(viewModel.result)
        XCTAssertNil(viewModel.validationMessage)

        viewModel.sex = .female

        XCTAssertNotNil(viewModel.result)
        XCTAssertNil(viewModel.validationMessage)
    }

    func testInvalidMeasurementIsReportedBeforeRequiredSexIsSelected() {
        let viewModel = CalculatorViewModel()
        viewModel.patientGroup = .childOrAdolescent
        setMeasurements(
            on: viewModel,
            age: "13",
            unit: .years,
            height: "0",
            creatinine: "1.00"
        )

        XCTAssertTrue(viewModel.needsSex)
        XCTAssertNil(viewModel.sex)
        XCTAssertNil(viewModel.result)
        XCTAssertEqual(viewModel.validationField, .height)
        XCTAssertEqual(
            viewModel.validationMessage,
            "Tinggi Badan (cm) harus berupa angka valid yang lebih besar dari nol."
        )
    }

    func testSexVisibilityIsScopedToChildOrAdolescentAgesThirteenThroughTwentyOneYears() {
        let viewModel = CalculatorViewModel()
        viewModel.ageUnit = .years
        viewModel.ageText = "13"

        for group in [PatientGroup.pretermNeonate, .termNeonate, .infant] {
            viewModel.patientGroup = group
            XCTAssertFalse(viewModel.needsSex)
        }

        viewModel.patientGroup = .childOrAdolescent
        XCTAssertTrue(viewModel.needsSex)

        viewModel.ageText = "12"
        XCTAssertFalse(viewModel.needsSex)

        viewModel.ageText = "21"
        XCTAssertTrue(viewModel.needsSex)

        viewModel.ageText = "22"
        XCTAssertFalse(viewModel.needsSex)

        viewModel.ageText = "13"
        viewModel.ageUnit = .months
        XCTAssertFalse(viewModel.needsSex)
    }

    func testSexSelectionClearsWhenGroupAgeOrUnitChanges() {
        let viewModel = CalculatorViewModel()
        viewModel.patientGroup = .childOrAdolescent
        viewModel.ageUnit = .years
        viewModel.ageText = "13"

        viewModel.sex = .male
        viewModel.ageText = "14"
        XCTAssertNil(viewModel.sex)

        viewModel.sex = .female
        viewModel.ageUnit = .months
        XCTAssertNil(viewModel.sex)

        viewModel.ageUnit = .years
        viewModel.ageText = "13"
        viewModel.sex = .male
        viewModel.patientGroup = .infant
        XCTAssertNil(viewModel.sex)
    }

    func testChildOrAdolescentMonthsShowsValidationWithoutRequestingSex() {
        let viewModel = CalculatorViewModel()
        viewModel.patientGroup = .childOrAdolescent
        setMeasurements(
            on: viewModel,
            age: "12",
            unit: .months,
            height: "100",
            creatinine: "1.00"
        )

        XCTAssertFalse(viewModel.needsSex)
        XCTAssertNil(viewModel.result)
        XCTAssertNotNil(viewModel.validationMessage)
        XCTAssertEqual(viewModel.validationField, .age)
    }

    func testNonFiniteMeasurementsAreRejectedBeforeCalculation() {
        let viewModel = CalculatorViewModel()
        viewModel.patientGroup = .infant
        setMeasurements(
            on: viewModel,
            age: "11",
            unit: .months,
            height: "inf",
            creatinine: "1.00"
        )

        XCTAssertNil(viewModel.result)
        XCTAssertEqual(
            viewModel.validationMessage,
            "Tinggi Badan (cm) harus berupa angka valid yang lebih besar dari nol."
        )
        XCTAssertEqual(viewModel.validationField, .height)

        viewModel.heightText = "100"
        viewModel.creatinineText = "nan"

        XCTAssertNil(viewModel.result)
        XCTAssertEqual(
            viewModel.validationMessage,
            "Serum Kreatinin (mg/dL) harus berupa angka valid yang lebih besar dari nol."
        )
        XCTAssertEqual(viewModel.validationField, .creatinine)
    }

    func testPresentedResultUsesIndonesianLabelsAndTwoDecimalPlaces() throws {
        let viewModel = CalculatorViewModel()
        viewModel.patientGroup = .infant
        setMeasurements(
            on: viewModel,
            age: "11",
            unit: .months,
            height: "68",
            creatinine: "0.35"
        )

        let result = try XCTUnwrap(viewModel.result)
        XCTAssertEqual(result.formattedEGFR, "87,43")
        XCTAssertEqual(result.ageBandLabel, "7–12 bulan")
        XCTAssertEqual(
            result.formattedReferenceRange,
            "84,00–108,40 mL/menit/1,73 m²"
        )
        XCTAssertEqual(result.formattedReferenceRangeValue, "84,00–108,40")
        XCTAssertEqual(
            result.accessibleReferenceRange,
            "84,00 hingga 108,40 mililiter per menit per 1,73 meter persegi"
        )
        XCTAssertEqual(result.patientGroupLabel, "(I)nfant")
        XCTAssertEqual(result.formattedConstant, "0,45")
        XCTAssertEqual(result.formattedUpper, "108,40 mL/menit/1,73 m²")
        XCTAssertEqual(result.formattedLower, "84,00 mL/menit/1,73 m²")
        XCTAssertEqual(result.formattedMedian, "96,20 mL/menit/1,73 m²")
        XCTAssertEqual(result.formattedSD, "12,20 mL/menit/1,73 m²")
        XCTAssertEqual(result.comparisonStatusLabel, "Dalam rentang pembanding")
        XCTAssertEqual(result.accessibleComparisonStatus, "Dalam rentang pembanding")
        XCTAssertNil(result.formattedBelowRangeDifference)
        XCTAssertNil(result.accessibleBelowRangeDifference)
        XCTAssertNil(result.formattedAboveRangeDifference)
        XCTAssertNil(result.accessibleAboveRangeDifference)
    }

    func testCommaDecimalInputsKeepTrailingZerosInDisplayedResults() throws {
        let viewModel = CalculatorViewModel()
        viewModel.patientGroup = .childOrAdolescent
        setMeasurements(
            on: viewModel,
            age: "9",
            unit: .years,
            height: "110,0",
            creatinine: "0,55"
        )

        let result = try XCTUnwrap(viewModel.result)
        XCTAssertEqual(result.formattedEGFR, "110,00")
        XCTAssertEqual(result.comparisonStatusLabel, "Dalam rentang pembanding")
        XCTAssertNil(result.formattedBelowRangeDifference)
        XCTAssertNil(result.formattedAboveRangeDifference)
    }

    func testTinyBelowRangeDeficitUsesLessThanPresentation() throws {
        let viewModel = CalculatorViewModel()
        viewModel.patientGroup = .infant
        setMeasurements(
            on: viewModel,
            age: "11",
            unit: .months,
            height: "112",
            creatinine: "0,60001"
        )

        let result = try XCTUnwrap(viewModel.result)
        XCTAssertEqual(result.formattedEGFR, "84,00")
        XCTAssertEqual(result.comparisonStatusLabel, "Di bawah rentang pembanding")
        XCTAssertEqual(
            result.formattedBelowRangeDifference,
            "<0,01% di bawah batas bawah"
        )
        XCTAssertEqual(
            result.accessibleBelowRangeDifference,
            "kurang dari 0,01 persen di bawah batas bawah rentang pembanding"
        )
        XCTAssertNil(result.formattedAboveRangeDifference)
        XCTAssertNil(result.accessibleAboveRangeDifference)
    }

    func testAllysiaKeepsOrdinaryPercentageBelowLowerBoundary() throws {
        let viewModel = CalculatorViewModel()
        viewModel.patientGroup = .infant
        setMeasurements(
            on: viewModel,
            age: "5",
            unit: .months,
            height: "48",
            creatinine: "1,24"
        )

        let result = try XCTUnwrap(viewModel.result)
        XCTAssertEqual(result.formattedEGFR, "17,42")
        XCTAssertEqual(result.comparisonStatusLabel, "Di bawah rentang pembanding")
        XCTAssertEqual(result.accessibleComparisonStatus, "Di bawah rentang pembanding")
        XCTAssertEqual(
            result.formattedBelowRangeDifference,
            "73,24% di bawah batas bawah"
        )
        XCTAssertEqual(
            result.accessibleBelowRangeDifference,
            "73,24 persen di bawah batas bawah rentang pembanding"
        )
    }

    func testAstanaWithinRangeHidesPercentage() throws {
        let viewModel = CalculatorViewModel()
        viewModel.patientGroup = .childOrAdolescent
        setMeasurements(
            on: viewModel,
            age: "9",
            unit: .years,
            height: "125",
            creatinine: "0,6"
        )

        let result = try XCTUnwrap(viewModel.result)
        XCTAssertEqual(result.formattedEGFR, "114,58")
        XCTAssertEqual(result.comparisonStatusLabel, "Dalam rentang pembanding")
        XCTAssertNil(result.formattedBelowRangeDifference)
        XCTAssertNil(result.accessibleBelowRangeDifference)
        XCTAssertNil(result.formattedAboveRangeDifference)
        XCTAssertNil(result.accessibleAboveRangeDifference)
    }

    func testTinyAboveRangeHiddenByTwoDecimalFormattingUsesDifferenceQualifier() throws {
        let viewModel = CalculatorViewModel()
        viewModel.patientGroup = .childOrAdolescent
        setMeasurements(
            on: viewModel,
            age: "9",
            unit: .years,
            height: "165,1",
            creatinine: "0,69"
        )

        let result = try XCTUnwrap(viewModel.result)
        XCTAssertEqual(result.formattedEGFR, "131,60")
        XCTAssertEqual(result.formattedUpper, "131,60 mL/menit/1,73 m²")
        XCTAssertEqual(result.comparisonStatusLabel, "Di atas rentang pembanding")
        XCTAssertEqual(result.accessibleComparisonStatus, "Di atas rentang pembanding")
        XCTAssertEqual(result.formattedAboveRangeDifference, "<0,01 di atas batas atas")
        XCTAssertEqual(
            result.accessibleAboveRangeDifference,
            "kurang dari 0,01 mililiter per menit per 1,73 meter persegi di atas batas atas rentang pembanding"
        )
        XCTAssertNil(result.formattedBelowRangeDifference)
        XCTAssertNil(result.accessibleBelowRangeDifference)
    }

    func testOrdinaryAboveRangeShowsStatusWithoutQualifierOrPercentage() throws {
        let viewModel = CalculatorViewModel()
        viewModel.patientGroup = .infant
        setMeasurements(
            on: viewModel,
            age: "11",
            unit: .months,
            height: "100",
            creatinine: "0,35"
        )

        let result = try XCTUnwrap(viewModel.result)
        XCTAssertEqual(result.comparisonStatusLabel, "Di atas rentang pembanding")
        XCTAssertEqual(result.accessibleComparisonStatus, "Di atas rentang pembanding")
        XCTAssertNil(result.formattedBelowRangeDifference)
        XCTAssertNil(result.accessibleBelowRangeDifference)
        XCTAssertNil(result.formattedAboveRangeDifference)
        XCTAssertNil(result.accessibleAboveRangeDifference)
    }

    func testPickerDisplayNamesFollowWorkbookTermsAndCodes() {
        XCTAssertEqual(CalculatorViewModel.DisplayAgeUnit.months.displayName, "Bulan")
        XCTAssertEqual(CalculatorViewModel.DisplayAgeUnit.years.displayName, "Tahun")
        XCTAssertEqual(CalculatorViewModel.DisplaySex.female.displayName, "Perempuan (P)")
        XCTAssertEqual(CalculatorViewModel.DisplaySex.male.displayName, "Laki-laki (L)")
        XCTAssertEqual(PatientGroup.pretermNeonate.calculatorDisplayName, "(P)reterm")
        XCTAssertEqual(PatientGroup.termNeonate.calculatorDisplayName, "(T)erm")
        XCTAssertEqual(PatientGroup.infant.calculatorDisplayName, "(I)nfant")
        XCTAssertEqual(PatientGroup.childOrAdolescent.calculatorDisplayName, "(A)nak")
    }

    private func setMeasurements(
        on viewModel: CalculatorViewModel,
        age: String,
        unit: CalculatorViewModel.DisplayAgeUnit,
        height: String,
        creatinine: String
    ) {
        viewModel.ageUnit = unit
        viewModel.ageText = age
        viewModel.heightText = height
        viewModel.creatinineText = creatinine
    }
}
#endif
