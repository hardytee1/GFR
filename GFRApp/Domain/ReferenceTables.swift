import Foundation

public enum ReferenceTables {
    public static let monthRanges: [ReferenceRange] = [
        ReferenceRange(
            ageUnit: .months,
            lowerAge: 0,
            upperAge: 3,
            lowerGFR: 43.0,
            upperGFR: 77.8,
            meanGFR: 60.4,
            standardDeviation: 17.4
        ),
        ReferenceRange(
            ageUnit: .months,
            lowerAge: 4,
            upperAge: 6,
            lowerGFR: 65.1,
            upperGFR: 109.7,
            meanGFR: 87.4,
            standardDeviation: 22.3
        ),
        ReferenceRange(
            ageUnit: .months,
            lowerAge: 7,
            upperAge: 12,
            lowerGFR: 84.0,
            upperGFR: 108.4,
            meanGFR: 96.2,
            standardDeviation: 12.2
        )
    ]

    public static let yearRanges: [ReferenceRange] = [
        ReferenceRange(
            ageUnit: .years,
            lowerAge: 1,
            upperAge: 2,
            lowerGFR: 87.9,
            upperGFR: 122.5,
            meanGFR: 105.2,
            standardDeviation: 17.3
        ),
        ReferenceRange(
            ageUnit: .years,
            lowerAge: 3,
            upperAge: 4,
            lowerGFR: 92.7,
            upperGFR: 129.7,
            meanGFR: 111.2,
            standardDeviation: 18.5
        ),
        ReferenceRange(
            ageUnit: .years,
            lowerAge: 5,
            upperAge: 6,
            lowerGFR: 95.5,
            upperGFR: 132.7,
            meanGFR: 114.1,
            standardDeviation: 18.6
        ),
        ReferenceRange(
            ageUnit: .years,
            lowerAge: 7,
            upperAge: 8,
            lowerGFR: 93.0,
            upperGFR: 129.6,
            meanGFR: 111.3,
            standardDeviation: 18.3
        ),
        ReferenceRange(
            ageUnit: .years,
            lowerAge: 9,
            upperAge: 10,
            lowerGFR: 88.4,
            upperGFR: 131.6,
            meanGFR: 110.0,
            standardDeviation: 21.6
        ),
        ReferenceRange(
            ageUnit: .years,
            lowerAge: 11,
            upperAge: 12,
            lowerGFR: 97.5,
            upperGFR: 135.3,
            meanGFR: 116.4,
            standardDeviation: 18.9
        ),
        ReferenceRange(
            ageUnit: .years,
            lowerAge: 13,
            upperAge: 15,
            lowerGFR: 101.1,
            upperGFR: 133.3,
            meanGFR: 117.2,
            standardDeviation: 16.1
        ),
        ReferenceRange(
            ageUnit: .years,
            lowerAge: 16,
            upperAge: 34,
            lowerGFR: 99.0,
            upperGFR: 125.0,
            meanGFR: 112.0,
            standardDeviation: 13.0
        )
    ]

    public static func referenceRange(for age: PatientAge) -> ReferenceRange? {
        let ranges = switch age.unit {
        case .months: monthRanges
        case .years: yearRanges
        }

        return ranges.first { $0.contains(age) }
    }
}
