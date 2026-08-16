import XCTest
#if SWIFT_PACKAGE
@testable import GFRCore
#else
@testable import GFRApp
#endif

final class GFRCalculatorTests: XCTestCase {
    func testOliviaWulanMatchesWorkbookAtFullPrecision() throws {
        let result = try GFRCalculator.calculate(
            GFRInput(
                patientGroup: .infant,
                age: PatientAge(value: 11, unit: .months),
                heightCM: 68,
                creatinineMgDL: 0.35
            )
        )

        XCTAssertEqual(result.patientGroup, .infant)
        XCTAssertEqual(result.kConstant, 0.45)
        XCTAssertEqual(result.estimatedGFR, 87.42857142857143, accuracy: 1e-12)
        XCTAssertEqual(result.referenceRange.lowerGFR, 84.0)
        XCTAssertEqual(result.referenceRange.upperGFR, 108.4)
        XCTAssertEqual(result.referenceRange.meanGFR, 96.2)
        XCTAssertEqual(result.referenceRange.standardDeviation, 12.2)
        XCTAssertEqual(result.percentDifferenceFromLower, 4.081632653061224, accuracy: 1e-12)
        XCTAssertEqual(result.percentDifferenceFromMean, -9.11790911790911, accuracy: 1e-12)
        XCTAssertEqual(result.comparisonStatus, .within)
        XCTAssertNil(result.percentBelowLowerBoundary)
    }

    func testComparisonStatusUsesInclusiveBoundariesWithFourULPTolerance() {
        let referenceRange = range(.years, 9, 10, 88.4, 131.6, 110.0, 21.6)

        XCTAssertEqual(
            GFRComparisonStatus(
                estimatedGFR: referenceRange.lowerGFR,
                referenceRange: referenceRange
            ),
            .within
        )
        XCTAssertEqual(
            GFRComparisonStatus(
                estimatedGFR: referenceRange.upperGFR,
                referenceRange: referenceRange
            ),
            .within
        )

        var valueBelowLowerBoundary = referenceRange.lowerGFR
        var valueAboveUpperBoundary = referenceRange.upperGFR

        for ulpCount in 1...4 {
            valueBelowLowerBoundary = valueBelowLowerBoundary.nextDown
            valueAboveUpperBoundary = valueAboveUpperBoundary.nextUp

            XCTAssertEqual(
                GFRComparisonStatus(
                    estimatedGFR: valueBelowLowerBoundary,
                    referenceRange: referenceRange
                ),
                .within,
                "Expected \(ulpCount) ULP(s) below the lower boundary to be within"
            )
            XCTAssertEqual(
                GFRComparisonStatus(
                    estimatedGFR: valueAboveUpperBoundary,
                    referenceRange: referenceRange
                ),
                .within,
                "Expected \(ulpCount) ULP(s) above the upper boundary to be within"
            )
        }

        XCTAssertEqual(
            GFRComparisonStatus(
                estimatedGFR: valueBelowLowerBoundary.nextDown,
                referenceRange: referenceRange
            ),
            .below
        )
        XCTAssertEqual(
            GFRComparisonStatus(
                estimatedGFR: valueAboveUpperBoundary.nextUp,
                referenceRange: referenceRange
            ),
            .above
        )
    }

    func testPowerOfTwoBoundaryUsesExactlyFourDirectionalRepresentableSteps() {
        let lowerBoundaryRange = range(.years, 9, 10, 128.0, 256.0, 192.0, 64.0)
        let upperBoundaryRange = range(.years, 9, 10, 64.0, 128.0, 96.0, 32.0)

        XCTAssertEqual(
            GFRComparisonStatus(estimatedGFR: 128.0, referenceRange: lowerBoundaryRange),
            .within
        )
        XCTAssertEqual(
            GFRComparisonStatus(estimatedGFR: 128.0, referenceRange: upperBoundaryRange),
            .within
        )

        var valueBelowLowerBoundary = 128.0
        var valueAboveUpperBoundary = 128.0

        for step in 1...4 {
            valueBelowLowerBoundary = valueBelowLowerBoundary.nextDown
            valueAboveUpperBoundary = valueAboveUpperBoundary.nextUp

            XCTAssertEqual(
                GFRComparisonStatus(
                    estimatedGFR: valueBelowLowerBoundary,
                    referenceRange: lowerBoundaryRange
                ),
                .within,
                "Expected representable step \(step) below 128.0 to be within"
            )
            XCTAssertEqual(
                GFRComparisonStatus(
                    estimatedGFR: valueAboveUpperBoundary,
                    referenceRange: upperBoundaryRange
                ),
                .within,
                "Expected representable step \(step) above 128.0 to be within"
            )
        }

        XCTAssertEqual(
            GFRComparisonStatus(
                estimatedGFR: valueBelowLowerBoundary.nextDown,
                referenceRange: lowerBoundaryRange
            ),
            .below
        )
        XCTAssertEqual(
            GFRComparisonStatus(
                estimatedGFR: valueAboveUpperBoundary.nextUp,
                referenceRange: upperBoundaryRange
            ),
            .above
        )
    }

    func testCalculatedMathematicalLowerBoundaryIsWithinRangeWithoutPercentage() throws {
        let result = try GFRCalculator.calculate(
            GFRInput(
                patientGroup: .infant,
                age: PatientAge(value: 11, unit: .months),
                heightCM: 72.8,
                creatinineMgDL: 0.39
            )
        )

        XCTAssertEqual(result.estimatedGFR, 84.0.nextDown)
        XCTAssertEqual(result.comparisonStatus, .within)
        XCTAssertNil(result.percentBelowLowerBoundary)
    }

    func testAboveRangeResultHasNoBelowBoundaryPercentage() throws {
        let result = try GFRCalculator.calculate(
            GFRInput(
                patientGroup: .infant,
                age: PatientAge(value: 11, unit: .months),
                heightCM: 100,
                creatinineMgDL: 0.35
            )
        )

        XCTAssertEqual(result.comparisonStatus, .above)
        XCTAssertNil(result.percentBelowLowerBoundary)
    }

    func testPretermGroupProducesWorkbookConstant() throws {
        let result = try calculate(
            patientGroup: .pretermNeonate,
            age: PatientAge(value: 9, unit: .years)
        )

        XCTAssertEqual(result.patientGroup, .pretermNeonate)
        XCTAssertEqual(result.kConstant, 0.27)
    }

    func testTermGroupProducesWorkbookConstant() throws {
        let result = try calculate(
            patientGroup: .termNeonate,
            age: PatientAge(value: 9, unit: .years)
        )

        XCTAssertEqual(result.patientGroup, .termNeonate)
        XCTAssertEqual(result.kConstant, 0.33)
    }

    func testInfantGroupProducesWorkbookConstant() throws {
        let result = try calculate(
            patientGroup: .infant,
            age: PatientAge(value: 9, unit: .years)
        )

        XCTAssertEqual(result.patientGroup, .infant)
        XCTAssertEqual(result.kConstant, 0.45)
    }

    func testPatientGroupRatherThanAgeControlsFormulaBranch() throws {
        let age = PatientAge(value: 9, unit: .years)
        let expectedConstants: [(PatientGroup, Double)] = [
            (.pretermNeonate, 0.27),
            (.termNeonate, 0.33),
            (.infant, 0.45),
            (.childOrAdolescent, 0.55)
        ]

        for (patientGroup, expectedConstant) in expectedConstants {
            let result = try calculate(patientGroup: patientGroup, age: age)
            XCTAssertEqual(result.patientGroup, patientGroup)
            XCTAssertEqual(result.kConstant, expectedConstant)
        }
    }

    func testPretermTermAndInfantHaveNoInventedAgeRestrictions() throws {
        let patientGroups: [PatientGroup] = [.pretermNeonate, .termNeonate, .infant]
        let referenceSupportedAges = [
            PatientAge(value: 0, unit: .months),
            PatientAge(value: 12, unit: .months),
            PatientAge(value: 1, unit: .years),
            PatientAge(value: 34, unit: .years)
        ]

        for patientGroup in patientGroups {
            for age in referenceSupportedAges {
                XCTAssertEqual(
                    try GFRCalculator.inputRequirements(for: patientGroup, age: age),
                    GFRInputRequirements(needsSex: false)
                )
                let result = try calculate(patientGroup: patientGroup, age: age)
                XCTAssertEqual(result.patientGroup, patientGroup)
            }
        }
    }

    func testChildInclusiveAgesTwoAndTwelveUseConstantWithoutSex() throws {
        for ageValue in [2, 12] {
            let age = PatientAge(value: ageValue, unit: .years)
            XCTAssertEqual(
                try GFRCalculator.inputRequirements(for: .childOrAdolescent, age: age),
                GFRInputRequirements(needsSex: false)
            )
            XCTAssertEqual(
                try calculate(patientGroup: .childOrAdolescent, age: age).kConstant,
                0.55
            )
        }
    }

    func testChildOrAdolescentRejectsMonths() {
        for ageValue in [0, 2, 12] {
            let age = PatientAge(value: ageValue, unit: .months)
            assertUnsupported(patientGroup: .childOrAdolescent, age: age)
        }
    }

    func testAgesThirteenAndTwentyOneRequireSex() throws {
        for ageValue in [13, 21] {
            let age = PatientAge(value: ageValue, unit: .years)
            XCTAssertEqual(
                try GFRCalculator.inputRequirements(for: .childOrAdolescent, age: age),
                GFRInputRequirements(needsSex: true)
            )
            XCTAssertThrowsError(
                try calculate(patientGroup: .childOrAdolescent, age: age)
            ) { error in
                XCTAssertEqual(error as? GFRCalculationError, .sexRequired)
            }
        }
    }

    func testAgeThirteenUsesSexSpecificConstants() throws {
        let age = PatientAge(value: 13, unit: .years)

        XCTAssertEqual(
            try calculate(patientGroup: .childOrAdolescent, age: age, sex: .female).kConstant,
            0.55
        )
        XCTAssertEqual(
            try calculate(patientGroup: .childOrAdolescent, age: age, sex: .male).kConstant,
            0.70
        )
    }

    func testChildOrAdolescentRejectsAgesOutsideTwoThroughTwentyOne() {
        for ageValue in [1, 22, 34] {
            assertUnsupported(
                patientGroup: .childOrAdolescent,
                age: PatientAge(value: ageValue, unit: .years)
            )
        }
    }

    func testMonthReferenceBoundaries() {
        assertReference(age: PatientAge(value: 0, unit: .months), lowerAge: 0, upperAge: 3)
        assertReference(age: PatientAge(value: 3, unit: .months), lowerAge: 0, upperAge: 3)
        assertReference(age: PatientAge(value: 4, unit: .months), lowerAge: 4, upperAge: 6)
        assertReference(age: PatientAge(value: 6, unit: .months), lowerAge: 4, upperAge: 6)
        assertReference(age: PatientAge(value: 7, unit: .months), lowerAge: 7, upperAge: 12)
        assertReference(age: PatientAge(value: 12, unit: .months), lowerAge: 7, upperAge: 12)
    }

    func testYearReferenceBoundaries() {
        let expectedBands = [
            (1, 1, 2), (2, 1, 2),
            (3, 3, 4), (4, 3, 4),
            (5, 5, 6), (6, 5, 6),
            (7, 7, 8), (8, 7, 8),
            (9, 9, 10), (10, 9, 10),
            (11, 11, 12), (12, 11, 12),
            (13, 13, 15), (15, 13, 15),
            (16, 16, 34), (34, 16, 34)
        ]

        for (age, lowerAge, upperAge) in expectedBands {
            assertReference(
                age: PatientAge(value: age, unit: .years),
                lowerAge: lowerAge,
                upperAge: upperAge
            )
        }
    }

    func testReferenceSelectionPreservesSelectedUnit() {
        let twelveMonths = ReferenceTables.referenceRange(
            for: PatientAge(value: 12, unit: .months)
        )
        let twelveYears = ReferenceTables.referenceRange(
            for: PatientAge(value: 12, unit: .years)
        )

        XCTAssertEqual(twelveMonths?.lowerAge, 7)
        XCTAssertEqual(twelveMonths?.upperAge, 12)
        XCTAssertEqual(twelveMonths?.meanGFR, 96.2)
        XCTAssertEqual(twelveYears?.lowerAge, 11)
        XCTAssertEqual(twelveYears?.upperAge, 12)
        XCTAssertEqual(twelveYears?.meanGFR, 116.4)
    }

    func testAllWorkbookReferenceValuesArePreserved() {
        XCTAssertEqual(ReferenceTables.monthRanges.count, 3)
        XCTAssertEqual(ReferenceTables.yearRanges.count, 8)

        XCTAssertEqual(
            ReferenceTables.monthRanges,
            [
                range(.months, 0, 3, 43.0, 77.8, 60.4, 17.4),
                range(.months, 4, 6, 65.1, 109.7, 87.4, 22.3),
                range(.months, 7, 12, 84.0, 108.4, 96.2, 12.2)
            ]
        )
        XCTAssertEqual(
            ReferenceTables.yearRanges,
            [
                range(.years, 1, 2, 87.9, 122.5, 105.2, 17.3),
                range(.years, 3, 4, 92.7, 129.7, 111.2, 18.5),
                range(.years, 5, 6, 95.5, 132.7, 114.1, 18.6),
                range(.years, 7, 8, 93.0, 129.6, 111.3, 18.3),
                range(.years, 9, 10, 88.4, 131.6, 110.0, 21.6),
                range(.years, 11, 12, 97.5, 135.3, 116.4, 18.9),
                range(.years, 13, 15, 101.1, 133.3, 117.2, 16.1),
                range(.years, 16, 34, 99.0, 125.0, 112.0, 13.0)
            ]
        )

        for range in ReferenceTables.monthRanges + ReferenceTables.yearRanges {
            XCTAssertEqual(
                range.lowerGFR,
                range.meanGFR - range.standardDeviation,
                accuracy: 1e-12
            )
            XCTAssertEqual(
                range.upperGFR,
                range.meanGFR + range.standardDeviation,
                accuracy: 1e-12
            )
        }
    }

    func testUnsupportedReferenceAgesAreRejectedForEveryPatientGroup() {
        let unsupportedAges = [
            PatientAge(value: -1, unit: .months),
            PatientAge(value: 13, unit: .months),
            PatientAge(value: 0, unit: .years),
            PatientAge(value: 35, unit: .years)
        ]

        for patientGroup in PatientGroup.allCases {
            for age in unsupportedAges {
                assertUnsupported(patientGroup: patientGroup, age: age)
            }
        }

        for age in unsupportedAges {
            XCTAssertNil(ReferenceTables.referenceRange(for: age))
        }
    }

    func testZiviliyaAndGheaCalculateAtCorrectedTwelveYearBoundary() throws {
        let ziviliya = try GFRCalculator.calculate(
            GFRInput(
                patientGroup: .childOrAdolescent,
                age: PatientAge(value: 12, unit: .years),
                heightCM: 150,
                creatinineMgDL: 4.4
            )
        )
        XCTAssertEqual(ziviliya.patientGroup, .childOrAdolescent)
        XCTAssertEqual(ziviliya.kConstant, 0.55)
        XCTAssertEqual(ziviliya.estimatedGFR, 18.75, accuracy: 1e-12)
        XCTAssertEqual(ziviliya.referenceRange.meanGFR, 116.4)

        let ghea = try GFRCalculator.calculate(
            GFRInput(
                patientGroup: .childOrAdolescent,
                age: PatientAge(value: 12, unit: .years),
                heightCM: 130,
                creatinineMgDL: 1.68
            )
        )
        XCTAssertEqual(ghea.patientGroup, .childOrAdolescent)
        XCTAssertEqual(ghea.kConstant, 0.55)
        XCTAssertEqual(ghea.estimatedGFR, 42.55952380952381, accuracy: 1e-12)
        XCTAssertEqual(ghea.referenceRange.meanGFR, 116.4)
    }

    func testAllysiaAndAstanaMatchWorkbookAtFullPrecision() throws {
        let allysia = try GFRCalculator.calculate(
            GFRInput(
                patientGroup: .infant,
                age: PatientAge(value: 5, unit: .months),
                heightCM: 48,
                creatinineMgDL: 1.24
            )
        )
        XCTAssertEqual(allysia.patientGroup, .infant)
        XCTAssertEqual(allysia.kConstant, 0.45)
        XCTAssertEqual(allysia.estimatedGFR, 17.41935483870968, accuracy: 1e-12)
        XCTAssertEqual(allysia.referenceRange.lowerGFR, 65.1)
        XCTAssertEqual(allysia.referenceRange.upperGFR, 109.7)
        XCTAssertEqual(allysia.referenceRange.meanGFR, 87.4)
        XCTAssertEqual(allysia.referenceRange.standardDeviation, 22.3)
        XCTAssertEqual(allysia.percentDifferenceFromLower, -73.24215846588375, accuracy: 1e-12)
        XCTAssertEqual(allysia.percentDifferenceFromMean, -80.06938805639625, accuracy: 1e-12)
        XCTAssertEqual(allysia.comparisonStatus, .below)
        XCTAssertEqual(
            try XCTUnwrap(allysia.percentBelowLowerBoundary),
            73.24215846588375,
            accuracy: 1e-12
        )

        let astana = try GFRCalculator.calculate(
            GFRInput(
                patientGroup: .childOrAdolescent,
                age: PatientAge(value: 9, unit: .years),
                heightCM: 125,
                creatinineMgDL: 0.6
            )
        )
        XCTAssertEqual(astana.patientGroup, .childOrAdolescent)
        XCTAssertEqual(astana.kConstant, 0.55)
        XCTAssertEqual(astana.estimatedGFR, 114.58333333333334, accuracy: 1e-12)
        XCTAssertEqual(astana.referenceRange.lowerGFR, 88.4)
        XCTAssertEqual(astana.referenceRange.upperGFR, 131.6)
        XCTAssertEqual(astana.referenceRange.meanGFR, 110.0)
        XCTAssertEqual(astana.referenceRange.standardDeviation, 21.6)
        XCTAssertEqual(astana.percentDifferenceFromLower, 29.61915535444947, accuracy: 1e-12)
        XCTAssertEqual(astana.percentDifferenceFromMean, 4.166666666666674, accuracy: 1e-12)
        XCTAssertEqual(astana.comparisonStatus, .within)
        XCTAssertNil(astana.percentBelowLowerBoundary)
    }

    func testHeightMustBeFiniteAndPositive() {
        let invalidHeights: [Double] = [0, -1, .infinity, -.infinity, .nan]
        for height in invalidHeights {
            let input = GFRInput(
                patientGroup: .infant,
                age: PatientAge(value: 11, unit: .months),
                heightCM: height,
                creatinineMgDL: 0.35
            )
            XCTAssertThrowsError(try GFRCalculator.calculate(input)) { error in
                XCTAssertEqual(error as? GFRCalculationError, .invalidHeight)
            }
        }
    }

    func testCreatinineMustBeFiniteAndPositive() {
        let invalidCreatinineValues: [Double] = [0, -1, .infinity, -.infinity, .nan]
        for creatinine in invalidCreatinineValues {
            let input = GFRInput(
                patientGroup: .infant,
                age: PatientAge(value: 11, unit: .months),
                heightCM: 68,
                creatinineMgDL: creatinine
            )
            XCTAssertThrowsError(try GFRCalculator.calculate(input)) { error in
                XCTAssertEqual(error as? GFRCalculationError, .invalidCreatinine)
            }
        }
    }

    func testEstimatedGFROverflowIsRejected() {
        let input = GFRInput(
            patientGroup: .infant,
            age: PatientAge(value: 11, unit: .months),
            heightCM: .greatestFiniteMagnitude,
            creatinineMgDL: .leastNonzeroMagnitude
        )

        XCTAssertThrowsError(try GFRCalculator.calculate(input)) { error in
            XCTAssertEqual(error as? GFRCalculationError, .calculationOverflow)
        }
    }

    func testSubnormalOperandsPreserveARepresentableRatio() throws {
        let result = try GFRCalculator.calculate(
            GFRInput(
                patientGroup: .infant,
                age: PatientAge(value: 11, unit: .months),
                heightCM: .leastNonzeroMagnitude,
                creatinineMgDL: .leastNonzeroMagnitude
            )
        )

        XCTAssertEqual(result.estimatedGFR, 0.45, accuracy: 1e-12)
    }

    func testRepresentableSubnormalResultDoesNotDoubleRoundToZero() throws {
        let result = try GFRCalculator.calculate(
            GFRInput(
                patientGroup: .infant,
                age: PatientAge(value: 11, unit: .months),
                heightCM: 6 * Double.leastNonzeroMagnitude,
                creatinineMgDL: 5
            )
        )

        XCTAssertEqual(result.estimatedGFR, Double.leastNonzeroMagnitude)
    }

    func testEstimatedGFRUnderflowIsRejected() {
        let input = GFRInput(
            patientGroup: .infant,
            age: PatientAge(value: 11, unit: .months),
            heightCM: .leastNonzeroMagnitude,
            creatinineMgDL: 1
        )

        XCTAssertThrowsError(try GFRCalculator.calculate(input)) { error in
            XCTAssertEqual(error as? GFRCalculationError, .calculationOverflow)
        }
    }

    func testDerivedPercentageOverflowIsRejected() {
        let finiteEstimate = 0.45 * Double.greatestFiniteMagnitude
        XCTAssertTrue(finiteEstimate.isFinite)
        XCTAssertFalse(((finiteEstimate - 43.0) / 43.0 * 100).isFinite)

        let input = GFRInput(
            patientGroup: .infant,
            age: PatientAge(value: 0, unit: .months),
            heightCM: .greatestFiniteMagnitude,
            creatinineMgDL: 1
        )

        XCTAssertThrowsError(try GFRCalculator.calculate(input)) { error in
            XCTAssertEqual(error as? GFRCalculationError, .calculationOverflow)
        }
    }

    func testCalculationErrorsUseIndonesianDescriptions() {
        let unsupportedAge = PatientAge(value: 22, unit: .years)

        XCTAssertEqual(
            GFRCalculationError.invalidHeight.errorDescription,
            "Tinggi Badan (cm) harus berupa angka valid yang lebih besar dari nol."
        )
        XCTAssertEqual(
            GFRCalculationError.invalidCreatinine.errorDescription,
            "Serum Kreatinin (mg/dL) harus berupa angka valid yang lebih besar dari nol."
        )
        XCTAssertEqual(
            GFRCalculationError.unsupportedAge(unsupportedAge).errorDescription,
            "Usia 22 tahun berada di luar rentang yang didukung."
        )
        XCTAssertEqual(
            GFRCalculationError.sexRequired.errorDescription,
            "Jenis Kelamin diperlukan untuk usia 13 sampai 21 tahun."
        )
        XCTAssertEqual(
            GFRCalculationError.referenceRangeUnavailable(unsupportedAge).errorDescription,
            "Tidak tersedia rentang pembanding untuk usia 22 tahun."
        )
        XCTAssertEqual(
            GFRCalculationError.calculationOverflow.errorDescription,
            "Input menghasilkan e-LFG di luar rentang numerik yang didukung."
        )
    }

    private func calculate(
        patientGroup: PatientGroup,
        age: PatientAge,
        heightCM: Double = 100,
        creatinineMgDL: Double = 1,
        sex: Sex? = nil
    ) throws -> GFRResult {
        try GFRCalculator.calculate(
            GFRInput(
                patientGroup: patientGroup,
                age: age,
                heightCM: heightCM,
                creatinineMgDL: creatinineMgDL,
                sex: sex
            )
        )
    }

    private func assertUnsupported(
        patientGroup: PatientGroup,
        age: PatientAge,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertThrowsError(
            try GFRCalculator.inputRequirements(for: patientGroup, age: age),
            file: file,
            line: line
        ) { error in
            XCTAssertEqual(
                error as? GFRCalculationError,
                .unsupportedAge(age),
                file: file,
                line: line
            )
        }
        XCTAssertThrowsError(
            try calculate(patientGroup: patientGroup, age: age),
            file: file,
            line: line
        ) { error in
            XCTAssertEqual(
                error as? GFRCalculationError,
                .unsupportedAge(age),
                file: file,
                line: line
            )
        }
    }

    private func assertReference(
        age: PatientAge,
        lowerAge: Int,
        upperAge: Int,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let result = ReferenceTables.referenceRange(for: age)
        XCTAssertEqual(result?.lowerAge, lowerAge, file: file, line: line)
        XCTAssertEqual(result?.upperAge, upperAge, file: file, line: line)
    }

    private func range(
        _ unit: AgeUnit,
        _ lowerAge: Int,
        _ upperAge: Int,
        _ lowerGFR: Double,
        _ upperGFR: Double,
        _ meanGFR: Double,
        _ standardDeviation: Double
    ) -> ReferenceRange {
        ReferenceRange(
            ageUnit: unit,
            lowerAge: lowerAge,
            upperAge: upperAge,
            lowerGFR: lowerGFR,
            upperGFR: upperGFR,
            meanGFR: meanGFR,
            standardDeviation: standardDeviation
        )
    }
}
