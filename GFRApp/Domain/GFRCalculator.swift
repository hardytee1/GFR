import Foundation

public enum GFRCalculator {
    public static func inputRequirements(
        for patientGroup: PatientGroup,
        age: PatientAge
    ) throws -> GFRInputRequirements {
        guard ReferenceTables.referenceRange(for: age) != nil else {
            throw GFRCalculationError.unsupportedAge(age)
        }

        switch patientGroup {
        case .pretermNeonate, .termNeonate, .infant:
            return GFRInputRequirements(needsSex: false)
        case .childOrAdolescent:
            guard age.unit == .years, (2...21).contains(age.value) else {
                throw GFRCalculationError.unsupportedAge(age)
            }
            return GFRInputRequirements(needsSex: age.value >= 13)
        }
    }

    public static func calculate(_ input: GFRInput) throws -> GFRResult {
        guard input.heightCM.isFinite, input.heightCM > 0 else {
            throw GFRCalculationError.invalidHeight
        }
        guard input.creatinineMgDL.isFinite, input.creatinineMgDL > 0 else {
            throw GFRCalculationError.invalidCreatinine
        }

        let formula = try formula(for: input)
        guard let referenceRange = ReferenceTables.referenceRange(for: input.age) else {
            throw GFRCalculationError.referenceRangeUnavailable(input.age)
        }

        let scaledHeight = formula.kConstant * input.heightCM
        let estimatedGFR = if scaledHeight < Double.leastNormalMagnitude {
            scaledEstimate(
                kConstant: formula.kConstant,
                heightCM: input.heightCM,
                creatinineMgDL: input.creatinineMgDL
            )
        } else {
            scaledHeight / input.creatinineMgDL
        }
        guard estimatedGFR.isFinite, estimatedGFR > 0 else {
            throw GFRCalculationError.calculationOverflow
        }

        let percentDifferenceFromLower =
            (estimatedGFR - referenceRange.lowerGFR) / referenceRange.lowerGFR * 100
        let percentDifferenceFromMean =
            (estimatedGFR - referenceRange.meanGFR) / referenceRange.meanGFR * 100
        guard percentDifferenceFromLower.isFinite, percentDifferenceFromMean.isFinite else {
            throw GFRCalculationError.calculationOverflow
        }

        return GFRResult(
            estimatedGFR: estimatedGFR,
            kConstant: formula.kConstant,
            patientGroup: input.patientGroup,
            referenceRange: referenceRange,
            percentDifferenceFromLower: percentDifferenceFromLower,
            percentDifferenceFromMean: percentDifferenceFromMean
        )
    }

    private static func formula(for input: GFRInput) throws -> Formula {
        let requirements = try inputRequirements(for: input.patientGroup, age: input.age)

        switch input.patientGroup {
        case .pretermNeonate:
            return Formula(kConstant: 0.27)
        case .termNeonate:
            return Formula(kConstant: 0.33)
        case .infant:
            return Formula(kConstant: 0.45)
        case .childOrAdolescent:
            guard requirements.needsSex else {
                return Formula(kConstant: 0.55)
            }
            guard let sex = input.sex else {
                throw GFRCalculationError.sexRequired
            }
            switch sex {
            case .female:
                return Formula(kConstant: 0.55)
            case .male:
                return Formula(kConstant: 0.70)
            }
        }
    }

    private static func scaledEstimate(
        kConstant: Double,
        heightCM: Double,
        creatinineMgDL: Double
    ) -> Double {
        var kExponent: Int32 = 0
        var heightExponent: Int32 = 0
        var creatinineExponent: Int32 = 0

        let kSignificand = frexp(kConstant, &kExponent)
        let heightSignificand = frexp(heightCM, &heightExponent)
        let creatinineSignificand = frexp(creatinineMgDL, &creatinineExponent)
        let significand = kSignificand * heightSignificand / creatinineSignificand
        let exponent = kExponent + heightExponent - creatinineExponent

        return scalbn(significand, exponent)
    }
}

private struct Formula {
    let kConstant: Double
}
