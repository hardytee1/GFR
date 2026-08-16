import Foundation

public enum AgeUnit: String, CaseIterable, Identifiable, Sendable {
    case months
    case years

    public var id: Self { self }
}

public struct PatientAge: Equatable, Sendable {
    public let value: Int
    public let unit: AgeUnit

    public init(value: Int, unit: AgeUnit) {
        self.value = value
        self.unit = unit
    }
}

public enum Sex: String, CaseIterable, Identifiable, Sendable {
    case female
    case male

    public var id: Self { self }
}

public enum PatientGroup: String, CaseIterable, Identifiable, Sendable {
    case pretermNeonate
    case termNeonate
    case infant
    case childOrAdolescent

    public var id: Self { self }
}

public struct GFRInput: Equatable, Sendable {
    public let patientGroup: PatientGroup
    public let age: PatientAge
    public let heightCM: Double
    public let creatinineMgDL: Double
    public let sex: Sex?

    public init(
        patientGroup: PatientGroup,
        age: PatientAge,
        heightCM: Double,
        creatinineMgDL: Double,
        sex: Sex? = nil
    ) {
        self.patientGroup = patientGroup
        self.age = age
        self.heightCM = heightCM
        self.creatinineMgDL = creatinineMgDL
        self.sex = sex
    }
}

public struct GFRInputRequirements: Equatable, Sendable {
    public let needsSex: Bool

    public init(needsSex: Bool) {
        self.needsSex = needsSex
    }
}

public struct ReferenceRange: Equatable, Sendable {
    public let ageUnit: AgeUnit
    public let lowerAge: Int
    public let upperAge: Int
    public let lowerGFR: Double
    public let upperGFR: Double
    public let meanGFR: Double
    public let standardDeviation: Double

    public init(
        ageUnit: AgeUnit,
        lowerAge: Int,
        upperAge: Int,
        lowerGFR: Double,
        upperGFR: Double,
        meanGFR: Double,
        standardDeviation: Double
    ) {
        self.ageUnit = ageUnit
        self.lowerAge = lowerAge
        self.upperAge = upperAge
        self.lowerGFR = lowerGFR
        self.upperGFR = upperGFR
        self.meanGFR = meanGFR
        self.standardDeviation = standardDeviation
    }

    public func contains(_ age: PatientAge) -> Bool {
        age.unit == ageUnit && (lowerAge...upperAge).contains(age.value)
    }
}

public enum GFRComparisonStatus: Equatable, Sendable {
    case below
    case within
    case above

    public init(estimatedGFR: Double, referenceRange: ReferenceRange) {
        if Self.isWithinBoundaryTolerance(estimatedGFR, referenceRange.lowerGFR)
            || Self.isWithinBoundaryTolerance(estimatedGFR, referenceRange.upperGFR)
        {
            self = .within
        } else if estimatedGFR < referenceRange.lowerGFR {
            self = .below
        } else if estimatedGFR > referenceRange.upperGFR {
            self = .above
        } else {
            self = .within
        }
    }

    /// Absorbs exactly four adjacent representable values on either side of a
    /// boundary; it is not a decimal epsilon.
    private static func isWithinBoundaryTolerance(_ value: Double, _ boundary: Double) -> Bool {
        var lowerEndpoint = boundary
        var upperEndpoint = boundary

        for _ in 0..<4 {
            lowerEndpoint = lowerEndpoint.nextDown
            upperEndpoint = upperEndpoint.nextUp
        }

        return value >= lowerEndpoint && value <= upperEndpoint
    }
}

public struct GFRResult: Equatable, Sendable {
    public let estimatedGFR: Double
    public let kConstant: Double
    public let patientGroup: PatientGroup
    public let referenceRange: ReferenceRange
    public let percentDifferenceFromLower: Double
    public let percentDifferenceFromMean: Double

    public init(
        estimatedGFR: Double,
        kConstant: Double,
        patientGroup: PatientGroup,
        referenceRange: ReferenceRange,
        percentDifferenceFromLower: Double,
        percentDifferenceFromMean: Double
    ) {
        self.estimatedGFR = estimatedGFR
        self.kConstant = kConstant
        self.patientGroup = patientGroup
        self.referenceRange = referenceRange
        self.percentDifferenceFromLower = percentDifferenceFromLower
        self.percentDifferenceFromMean = percentDifferenceFromMean
    }

    public var comparisonStatus: GFRComparisonStatus {
        GFRComparisonStatus(
            estimatedGFR: estimatedGFR,
            referenceRange: referenceRange
        )
    }

    public var percentBelowLowerBoundary: Double? {
        guard comparisonStatus == .below else { return nil }
        return (referenceRange.lowerGFR - estimatedGFR) / referenceRange.lowerGFR * 100
    }
}

public enum GFRCalculationError: Error, Equatable, Sendable {
    case invalidHeight
    case invalidCreatinine
    case unsupportedAge(PatientAge)
    case sexRequired
    case referenceRangeUnavailable(PatientAge)
    case calculationOverflow
}

extension GFRCalculationError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .invalidHeight:
            return "Tinggi Badan (cm) harus berupa angka valid yang lebih besar dari nol."
        case .invalidCreatinine:
            return "Serum Kreatinin (mg/dL) harus berupa angka valid yang lebih besar dari nol."
        case .unsupportedAge(let age):
            return "Usia \(age.indonesianDescription) berada di luar rentang yang didukung."
        case .sexRequired:
            return "Jenis Kelamin diperlukan untuk usia 13 sampai 21 tahun."
        case .referenceRangeUnavailable(let age):
            return "Tidak tersedia rentang pembanding untuk usia \(age.indonesianDescription)."
        case .calculationOverflow:
            return "Input menghasilkan e-LFG di luar rentang numerik yang didukung."
        }
    }
}

private extension PatientAge {
    var indonesianDescription: String {
        let unitDescription = switch unit {
        case .months: "bulan"
        case .years: "tahun"
        }

        return "\(value) \(unitDescription)"
    }
}
