import Combine
import Foundation

@MainActor
final class CalculatorViewModel: ObservableObject {
    enum ValidationField: Equatable {
        case age
        case height
        case creatinine
        case general
    }

    enum DisplayAgeUnit: String, CaseIterable, Identifiable {
        case months
        case years

        var id: Self { self }

        var displayName: String {
            switch self {
            case .months: "Bulan"
            case .years: "Tahun"
            }
        }

        fileprivate var domainValue: AgeUnit {
            switch self {
            case .months: .months
            case .years: .years
            }
        }
    }

    enum DisplaySex: String, CaseIterable, Identifiable {
        case female
        case male

        var id: Self { self }

        var displayName: String {
            switch self {
            case .female: "Perempuan (P)"
            case .male: "Laki-laki (L)"
            }
        }

        fileprivate var domainValue: Sex {
            switch self {
            case .female: .female
            case .male: .male
            }
        }
    }

    struct PresentedResult: Equatable {
        let formattedEGFR: String
        let ageBandLabel: String
        let formattedReferenceRange: String
        let formattedReferenceRangeValue: String
        let accessibleReferenceRange: String
        let patientGroupLabel: String
        let formattedConstant: String
        let formattedUpper: String
        let formattedLower: String
        let formattedMedian: String
        let formattedSD: String
        let comparisonStatusLabel: String
        let accessibleComparisonStatus: String
        let formattedBelowRangeDifference: String?
        let accessibleBelowRangeDifference: String?
        let formattedAboveRangeDifference: String?
        let accessibleAboveRangeDifference: String?
    }

    @Published var patientGroup: PatientGroup? = .pretermNeonate {
        didSet {
            if patientGroup != oldValue {
                clearSexSelection()
            }
            recalculate()
        }
    }

    @Published var ageText = "" {
        didSet {
            if ageText != oldValue {
                clearSexSelection()
            }
            recalculate()
        }
    }

    @Published var ageUnit: DisplayAgeUnit = .months {
        didSet {
            if ageUnit != oldValue {
                clearSexSelection()
            }
            recalculate()
        }
    }

    @Published var heightText = "" {
        didSet { recalculate() }
    }

    @Published var creatinineText = "" {
        didSet { recalculate() }
    }

    @Published var sex: DisplaySex? = nil {
        didSet { recalculate() }
    }

    @Published private(set) var result: PresentedResult?
    @Published private(set) var validationMessage: String?
    @Published private(set) var validationField: ValidationField?

    init() {
#if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("-sample-sex-required") {
            patientGroup = .childOrAdolescent
            ageUnit = .years
            ageText = "13"
            heightText = "150"
            creatinineText = "1,00"
            sex = nil
            recalculate()
        } else if arguments.contains("-sample-tiny-below-range") {
            patientGroup = .infant
            ageUnit = .months
            ageText = "11"
            heightText = "112"
            creatinineText = "0,60001"
            recalculate()
        } else if arguments.contains("-sample-below-range") {
            patientGroup = .infant
            ageText = "5"
            heightText = "48"
            creatinineText = "1,24"
            recalculate()
        } else if arguments.contains("-sample-tiny-above-range") {
            patientGroup = .childOrAdolescent
            ageUnit = .years
            ageText = "9"
            heightText = "165,1"
            creatinineText = "0,69"
            recalculate()
        } else if arguments.contains("-sample-above-range") {
            patientGroup = .infant
            ageText = "11"
            heightText = "100"
            creatinineText = "0,35"
            recalculate()
        } else if arguments.contains("-sample-calculation") {
            patientGroup = .infant
            ageText = "11"
            heightText = "68"
            creatinineText = "0,35"
            recalculate()
        }
#endif
    }

    var needsSex: Bool {
        inputRequirements?.needsSex ?? false
    }

    private var parsedAge: Int? {
        Int(ageText.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    private var inputRequirements: GFRInputRequirements? {
        guard let patientGroup, let age = parsedAge else { return nil }
        let patientAge = PatientAge(value: age, unit: ageUnit.domainValue)
        return try? GFRCalculator.inputRequirements(for: patientGroup, age: patientAge)
    }

    private func recalculate() {
        result = nil
        validationMessage = nil
        validationField = nil

        guard let patientGroup else {
            return
        }

        let trimmedAge = ageText.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedHeight = heightText.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedCreatinine = creatinineText.trimmingCharacters(in: .whitespacesAndNewlines)

        let age: Int?
        if trimmedAge.isEmpty {
            age = nil
        } else if let parsedAge = Int(trimmedAge), parsedAge >= 0 {
            age = parsedAge
        } else {
            setValidation("Masukkan usia sebagai bilangan bulat dalam bulan atau tahun.", field: .age)
            return
        }

        let height: Double?
        if trimmedHeight.isEmpty {
            height = nil
        } else if let parsedHeight = Self.parseDecimal(trimmedHeight), parsedHeight.isFinite, parsedHeight > 0 {
            height = parsedHeight
        } else {
            setValidation(
                "Tinggi Badan (cm) harus berupa angka valid yang lebih besar dari nol.",
                field: .height
            )
            return
        }

        let creatinine: Double?
        if trimmedCreatinine.isEmpty {
            creatinine = nil
        } else if let parsedCreatinine = Self.parseDecimal(trimmedCreatinine),
                  parsedCreatinine.isFinite,
                  parsedCreatinine > 0 {
            creatinine = parsedCreatinine
        } else {
            setValidation(
                "Serum Kreatinin (mg/dL) harus berupa angka valid yang lebih besar dari nol.",
                field: .creatinine
            )
            return
        }

        guard let age, let height, let creatinine else {
            return
        }

        let patientAge = PatientAge(value: age, unit: ageUnit.domainValue)
        let formulaSex: Sex?
        if (try? GFRCalculator.inputRequirements(for: patientGroup, age: patientAge))?.needsSex == true {
            guard let sex else {
                return
            }
            formulaSex = sex.domainValue
        } else {
            formulaSex = nil
        }

        let input = GFRInput(
            patientGroup: patientGroup,
            age: patientAge,
            heightCM: height,
            creatinineMgDL: creatinine,
            sex: formulaSex
        )

        do {
            let calculation = try GFRCalculator.calculate(input)
            result = PresentedResult(calculation)
        } catch {
            setValidation(error.localizedDescription, field: Self.validationField(for: error))
        }
    }

    private func setValidation(_ message: String, field: ValidationField) {
        validationMessage = message
        validationField = field
    }

    private static func validationField(for error: Error) -> ValidationField {
        guard let calculationError = error as? GFRCalculationError else {
            return .general
        }

        switch calculationError {
        case .invalidHeight:
            return .height
        case .invalidCreatinine:
            return .creatinine
        case .unsupportedAge, .referenceRangeUnavailable:
            return .age
        case .sexRequired, .calculationOverflow:
            return .general
        }
    }

    private static func parseDecimal(_ text: String) -> Double? {
        let normalized = text.replacingOccurrences(of: ",", with: ".")
        return Double(normalized)
    }

    private func clearSexSelection() {
        if sex != nil {
            sex = nil
        }
    }
}

private extension CalculatorViewModel.PresentedResult {
    init(_ result: GFRResult) {
        let range = result.referenceRange
        let formattedEstimatedGFR = Self.twoDecimals(result.estimatedGFR)
        let formattedUpperBoundary = Self.twoDecimals(range.upperGFR)
        let referenceRangeValue = "\(Self.twoDecimals(range.lowerGFR))–\(Self.twoDecimals(range.upperGFR))"

        formattedEGFR = formattedEstimatedGFR
        ageBandLabel = Self.formatAgeBand(range)
        formattedReferenceRange = "\(referenceRangeValue) mL/menit/1,73 m²"
        formattedReferenceRangeValue = referenceRangeValue
        accessibleReferenceRange = "\(Self.twoDecimals(range.lowerGFR)) hingga \(Self.twoDecimals(range.upperGFR)) mililiter per menit per 1,73 meter persegi"
        patientGroupLabel = result.patientGroup.calculatorDisplayName
        formattedConstant = Self.twoDecimals(result.kConstant)
        formattedUpper = "\(formattedUpperBoundary) mL/menit/1,73 m²"
        formattedLower = "\(Self.twoDecimals(range.lowerGFR)) mL/menit/1,73 m²"
        formattedMedian = "\(Self.twoDecimals(range.meanGFR)) mL/menit/1,73 m²"
        formattedSD = "\(Self.twoDecimals(range.standardDeviation)) mL/menit/1,73 m²"
        comparisonStatusLabel = Self.comparisonStatusLabel(result.comparisonStatus)
        accessibleComparisonStatus = comparisonStatusLabel

        if let percentBelowLowerBoundary = result.percentBelowLowerBoundary {
            if percentBelowLowerBoundary > 0, percentBelowLowerBoundary < 0.01 {
                formattedBelowRangeDifference = "<0,01% di bawah batas bawah"
                accessibleBelowRangeDifference =
                    "kurang dari 0,01 persen di bawah batas bawah rentang pembanding"
            } else {
                formattedBelowRangeDifference =
                    "\(Self.unsignedPercent(percentBelowLowerBoundary)) di bawah batas bawah"
                accessibleBelowRangeDifference =
                    "\(Self.twoDecimals(percentBelowLowerBoundary)) persen di bawah batas bawah rentang pembanding"
            }
        } else {
            formattedBelowRangeDifference = nil
            accessibleBelowRangeDifference = nil
        }

        let aboveRangeDifference = result.estimatedGFR - range.upperGFR
        if result.comparisonStatus == .above,
           result.estimatedGFR > range.upperGFR,
           formattedEstimatedGFR == formattedUpperBoundary,
           aboveRangeDifference > 0,
           aboveRangeDifference < 0.01 {
            formattedAboveRangeDifference = "<0,01 di atas batas atas"
            accessibleAboveRangeDifference =
                "kurang dari 0,01 mililiter per menit per 1,73 meter persegi di atas batas atas rentang pembanding"
        } else {
            formattedAboveRangeDifference = nil
            accessibleAboveRangeDifference = nil
        }
    }

    static func formatAgeBand(_ range: ReferenceRange) -> String {
        let unit: String
        switch range.ageUnit {
        case .months:
            unit = "bulan"
        case .years:
            unit = "tahun"
        }

        return "\(range.lowerAge)–\(range.upperAge) \(unit)"
    }

    static func twoDecimals(_ value: Double) -> String {
        value.formatted(
            .number
                .locale(Locale(identifier: "id_ID"))
                .precision(.fractionLength(2))
        )
    }

    static func unsignedPercent(_ value: Double) -> String {
        value.formatted(
            .percent
                .locale(Locale(identifier: "id_ID"))
                .scale(1)
                .precision(.fractionLength(2))
        )
    }

    static func comparisonStatusLabel(_ status: GFRComparisonStatus) -> String {
        switch status {
        case .below:
            "Di bawah rentang pembanding"
        case .within:
            "Dalam rentang pembanding"
        case .above:
            "Di atas rentang pembanding"
        }
    }
}

extension PatientGroup {
    var calculatorDisplayName: String {
        switch self {
        case .pretermNeonate:
            "(P)reterm"
        case .termNeonate:
            "(T)erm"
        case .infant:
            "(I)nfant"
        case .childOrAdolescent:
            "(A)nak"
        }
    }
}
