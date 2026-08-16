import Accessibility
import SwiftUI

private enum CalculatorInputField: Hashable {
    case age
    case height
    case creatinine

    var previous: Self? {
        switch self {
        case .age: nil
        case .height: .age
        case .creatinine: .height
        }
    }

    var next: Self? {
        switch self {
        case .age: .height
        case .height: .creatinine
        case .creatinine: nil
        }
    }
}

struct CalculatorView: View {
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @Environment(\.accessibilityReduceTransparency) private var accessibilityReduceTransparency
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .largeTitle) private var resultFontSize = 64
    @StateObject private var viewModel = CalculatorViewModel()
    @FocusState private var focusedField: CalculatorInputField?
    @State private var isShowingInformation = false
    @State private var blurredFields: Set<CalculatorInputField> = []
    private let trialExpiresAt: Date?
    private let unlockLifetimeAction: (() -> Void)?

    init(
        trialExpiresAt: Date? = nil,
        unlockLifetimeAction: (() -> Void)? = nil
    ) {
        self.trialExpiresAt = trialExpiresAt
        self.unlockLifetimeAction = unlockLifetimeAction
    }

    var body: some View {
        let reduceTransparency = accessibilityReduceTransparency

        NavigationStack {
            ZStack {
                AppColor.canvas
                    .ignoresSafeArea()

                ScrollViewReader { scrollProxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 0) {
                            screenHeader
                                .padding(.top, 8)
                                .padding(.bottom, trialExpiresAt == nil ? 24 : 16)
                                .scrollTransition(
                                    topLeading: .interactive.threshold(.visible(0.9)),
                                    bottomTrailing: .identity,
                                    axis: .vertical
                                ) { content, phase in
                                    content.opacity(
                                        reduceTransparency || phase.isIdentity ? 1 : 0
                                    )
                                }

                            if let trialExpiresAt, let unlockLifetimeAction {
                                TrialStatusBanner(
                                    expiresAt: trialExpiresAt,
                                    unlockAction: unlockLifetimeAction
                                )
                                .padding(.bottom, 24)
                            }

                            Text("Data pasien")
                                .font(.system(.title, design: .serif, weight: .semibold))
                                .foregroundStyle(AppColor.textPrimary)
                                .accessibilityAddTraits(.isHeader)
                                .padding(.bottom, 12)

                            patientDataCard
                                .padding(.bottom, 16)

                            resultSection
                        }
                        .frame(maxWidth: 640, alignment: .leading)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 32)
                        .frame(maxWidth: .infinity)
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .onChange(of: focusedField) { _, nextField in
                        guard let nextField else { return }

                        Task { @MainActor in
                            try? await Task.sleep(for: .milliseconds(120))
                            if accessibilityReduceMotion {
                                scrollProxy.scrollTo(nextField, anchor: .center)
                            } else {
                                withAnimation(.easeOut(duration: 0.2)) {
                                    scrollProxy.scrollTo(nextField, anchor: .center)
                                }
                            }
                        }
                    }
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if focusedField != nil {
                    keyboardInputBar
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $isShowingInformation) {
                CalculationInformationView()
                    .presentationBackground(AppColor.canvas)
            }
            .onChange(of: focusedField) { previousField, nextField in
                guard let previousField, previousField != nextField else { return }
                blurredFields.insert(previousField)
            }
            .onChange(of: visibleValidationMessage) { previousMessage, nextMessage in
                guard let nextMessage, nextMessage != previousMessage else { return }
                AccessibilityNotification.Announcement("Input tidak valid. \(nextMessage)").post()
            }
        }
    }

    private var screenHeader: some View {
        HStack(alignment: .center, spacing: 12) {
            Text("e-LFG Pediatrik")
                .font(.system(.largeTitle, design: .serif, weight: .semibold))
                .foregroundStyle(AppColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .layoutPriority(1)
                .accessibilityAddTraits(.isHeader)

            Spacer(minLength: 0)

            Button {
                focusedField = nil
                isShowingInformation = true
            } label: {
                Image(systemName: "info.circle")
                    .font(.title2)
                    .frame(width: 44, height: 44)
                    .background(AppColor.surface, in: Circle())
                    .overlay {
                        Circle()
                            .stroke(AppColor.separator, lineWidth: 1)
                    }
            }
            .buttonStyle(.plain)
            .foregroundStyle(AppColor.accent)
            .accessibilityLabel("Informasi")
            .accessibilityHint("Menampilkan rumus, catatan sumber, dan keterbatasan")
            .accessibilityIdentifier("calculator.infoButton")
        }
    }

    private var keyboardInputBar: some View {
        HStack(spacing: 4) {
            KeyboardNavigationButton(
                title: "Sebelumnya",
                systemImage: "chevron.up",
                accessibilityIdentifier: "calculator.inputPrevious",
                isDisabled: focusedField?.previous == nil,
                showsTitle: !dynamicTypeSize.isAccessibilitySize
            ) {
                focusedField = focusedField?.previous
            }

            KeyboardNavigationButton(
                title: "Berikutnya",
                systemImage: "chevron.down",
                accessibilityIdentifier: "calculator.inputNext",
                isDisabled: focusedField?.next == nil,
                showsTitle: !dynamicTypeSize.isAccessibilitySize
            ) {
                focusedField = focusedField?.next
            }

            Spacer(minLength: 8)

            Button("Selesai") {
                focusedField = nil
            }
            .font(.body.weight(.semibold))
            .foregroundStyle(AppColor.accent)
            .frame(minHeight: 44)
            .accessibilityHint("Menutup papan ketik dan memeriksa input")
            .accessibilityIdentifier("calculator.inputDone")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 2)
        .background(AppColor.surface)
        .overlay(alignment: .top) {
            CardDivider()
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    @ViewBuilder
    private var ageInputControls: some View {
        if dynamicTypeSize.isAccessibilitySize {
            stackedAgeInputControls
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    ageValueField

                    ageUnitPicker
                        .frame(width: 154)
                }

                stackedAgeInputControls
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }

    private var stackedAgeInputControls: some View {
        VStack(alignment: .trailing, spacing: 10) {
            ageValueField
                .frame(maxWidth: .infinity)

            ageUnitPicker
                .frame(maxWidth: .infinity)
        }
    }

    private var ageValueField: some View {
        NumericInputField(
            placeholder: "0",
            text: $viewModel.ageText,
            inputKind: .integer,
            field: .age,
            focusedField: $focusedField,
            regularWidth: 86,
            accessibilityLabel: "Nilai usia",
            accessibilityIdentifier: "calculator.age",
            clearAccessibilityLabel: "Hapus nilai usia",
            clearAccessibilityIdentifier: "calculator.age.clear"
        )
        .submitLabel(.next)
        .onSubmit {
            focusedField = .height
        }
    }

    private var ageUnitPicker: some View {
        Picker("Satuan usia", selection: $viewModel.ageUnit) {
            ForEach(CalculatorViewModel.DisplayAgeUnit.allCases) { unit in
                Text(unit.displayName).tag(unit)
            }
        }
        .pickerStyle(.segmented)
        .frame(minHeight: 44)
        .accessibilityIdentifier("calculator.ageUnit")
    }

    private var visibleValidationMessage: String? {
        guard
            let message = viewModel.validationMessage,
            let validationField = viewModel.validationField
        else {
            return nil
        }

        let inputField: CalculatorInputField?
        switch validationField {
        case .age:
            inputField = .age
        case .height:
            inputField = .height
        case .creatinine:
            inputField = .creatinine
        case .general:
            inputField = nil
        }

        guard let inputField else {
            return focusedField == nil ? message : nil
        }

        return blurredFields.contains(inputField) && focusedField != inputField ? message : nil
    }

    private func visibleValidationMessage(
        for field: CalculatorViewModel.ValidationField
    ) -> String? {
        guard viewModel.validationField == field else { return nil }
        return visibleValidationMessage
    }

    private var patientDataCard: some View {
        CalculatorCard {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Kelompok pasien")
                        .font(.title3)
                        .foregroundStyle(AppColor.textSecondary)

                    Picker("Kelompok pasien", selection: $viewModel.patientGroup) {
                        ForEach(PatientGroup.allCases) { group in
                            Text(group.calculatorShortCode)
                                .tag(group as PatientGroup?)
                                .accessibilityLabel(group.calculatorDisplayName)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(minHeight: 44)
                    .accessibilityHint("Wajib. Menentukan Konstanta dari lembar kerja")
                    .accessibilityIdentifier("calculator.patientGroup")

                    if let patientGroup = viewModel.patientGroup {
                        Text(patientGroup.calculatorDisplayName)
                            .font(.subheadline)
                            .foregroundStyle(AppColor.textSecondary)
                            .transition(.opacity)
                    }
                }
                .padding(.bottom, 16)

                CardDivider()

                AdaptiveInputRow(title: "Usia") {
                    ageInputControls
                }
                .id(CalculatorInputField.age)

                if let validationMessage = visibleValidationMessage(for: .age) {
                    InlineValidationMessage(message: validationMessage)
                        .padding(.bottom, 10)
                }

                CardDivider()

                AdaptiveInputRow(title: "Tinggi badan") {
                    HStack(spacing: 10) {
                        NumericInputField(
                            placeholder: "0",
                            text: $viewModel.heightText,
                            inputKind: .decimal,
                            field: .height,
                            focusedField: $focusedField,
                            regularWidth: 116,
                            accessibilityLabel: "Tinggi badan dalam sentimeter",
                            accessibilityIdentifier: "calculator.height",
                            clearAccessibilityLabel: "Hapus nilai tinggi badan",
                            clearAccessibilityIdentifier: "calculator.height.clear"
                        )
                        .submitLabel(.next)
                        .onSubmit {
                            focusedField = .creatinine
                        }

                        Text("cm")
                            .font(.body)
                            .foregroundStyle(AppColor.textSecondary)
                            .fixedSize(horizontal: true, vertical: false)
                            .accessibilityHidden(true)
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    focusedField = .height
                }
                .id(CalculatorInputField.height)

                if let validationMessage = visibleValidationMessage(for: .height) {
                    InlineValidationMessage(message: validationMessage)
                        .padding(.bottom, 10)
                }

                CardDivider()

                AdaptiveInputRow(title: "Serum kreatinin") {
                    HStack(spacing: 10) {
                        NumericInputField(
                            placeholder: "0,00",
                            text: $viewModel.creatinineText,
                            inputKind: .decimal,
                            field: .creatinine,
                            focusedField: $focusedField,
                            regularWidth: 116,
                            accessibilityLabel: "Serum kreatinin dalam miligram per desiliter",
                            accessibilityIdentifier: "calculator.creatinine",
                            clearAccessibilityLabel: "Hapus nilai serum kreatinin",
                            clearAccessibilityIdentifier: "calculator.creatinine.clear"
                        )
                        .submitLabel(.done)
                        .onSubmit {
                            focusedField = nil
                        }

                        Text("mg/dL")
                            .font(.body)
                            .foregroundStyle(AppColor.textSecondary)
                            .fixedSize(horizontal: true, vertical: false)
                            .accessibilityHidden(true)
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    focusedField = .creatinine
                }
                .id(CalculatorInputField.creatinine)

                if let validationMessage = visibleValidationMessage(for: .creatinine) {
                    InlineValidationMessage(message: validationMessage)
                        .padding(.bottom, 10)
                }

                if viewModel.needsSex {
                    CardDivider()

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Jenis kelamin")
                            .font(.body)
                            .foregroundStyle(AppColor.textPrimary)

                        Picker("Jenis kelamin", selection: $viewModel.sex) {
                            ForEach(CalculatorViewModel.DisplaySex.allCases) { sex in
                                Text(sex.displayName)
                                    .tag(sex as CalculatorViewModel.DisplaySex?)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(minHeight: 44)
                        .accessibilityHint("Wajib untuk Anak usia 13 sampai 21 tahun. Digunakan untuk menentukan Konstanta")
                        .accessibilityIdentifier("calculator.sex")
                    }
                    .padding(.vertical, 16)
                    .transition(accessibilityReduceMotion ? .opacity : .opacity.combined(with: .move(edge: .top)))
                }

                if let validationMessage = visibleValidationMessage(for: .general) {
                    CardDivider()

                    InlineValidationMessage(message: validationMessage)
                        .padding(.top, 16)
                }
            }
        }
        .animation(accessibilityReduceMotion ? nil : .easeInOut(duration: 0.22), value: viewModel.needsSex)
    }

    @ViewBuilder
    private var resultSection: some View {
        if let result = viewModel.result {
            CalculatorCard {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Estimasi e-LFG")
                            .font(.title3)
                            .foregroundStyle(AppColor.textSecondary)

                        Text(result.formattedEGFR)
                            .font(.system(size: resultFontSize, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(AppColor.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                            .contentTransition(.numericText())
                            .accessibilityLabel("e-LFG, estimasi laju filtrasi glomerulus")
                            .accessibilityValue("\(result.formattedEGFR) mililiter per menit per 1,73 meter persegi")
                            .accessibilityIdentifier("calculator.resultValue")

                        Text("mL/menit/1,73 m²")
                            .font(.body)
                            .foregroundStyle(AppColor.textSecondary)
                            .accessibilityHidden(true)
                    }
                    .padding(.bottom, 20)

                    CardDivider()

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Rentang pembanding usia \(result.ageBandLabel)")
                            .font(.subheadline)
                            .foregroundStyle(AppColor.textSecondary)

                        Text(result.formattedReferenceRangeValue)
                            .font(.title2.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(AppColor.textPrimary)
                            .accessibilityLabel("Rentang pembanding")
                            .accessibilityValue(result.accessibleReferenceRange)
                            .accessibilityIdentifier("calculator.referenceRange")

                        Text("mL/menit/1,73 m²")
                            .font(.subheadline)
                            .foregroundStyle(AppColor.textSecondary)
                            .accessibilityHidden(true)

                        Text(result.comparisonStatusLabel)
                            .font(.headline)
                            .foregroundStyle(AppColor.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 10)
                            .accessibilityLabel("Status perbandingan e-LFG")
                            .accessibilityValue(result.accessibleComparisonStatus)
                            .accessibilityIdentifier("calculator.comparisonStatus")

                        if
                            let formattedDifference = result.formattedBelowRangeDifference,
                            let accessibleDifference = result.accessibleBelowRangeDifference
                        {
                            Text(formattedDifference)
                                .font(.subheadline)
                                .monospacedDigit()
                                .foregroundStyle(AppColor.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                                .accessibilityLabel("Selisih dari batas bawah rentang pembanding")
                                .accessibilityValue(accessibleDifference)
                                .accessibilityIdentifier("calculator.belowRangePercentage")
                        }

                        if
                            let formattedDifference = result.formattedAboveRangeDifference,
                            let accessibleDifference = result.accessibleAboveRangeDifference
                        {
                            Text(formattedDifference)
                                .font(.subheadline)
                                .monospacedDigit()
                                .foregroundStyle(AppColor.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                                .accessibilityLabel("Selisih dari batas atas rentang pembanding")
                                .accessibilityValue(accessibleDifference)
                                .accessibilityIdentifier("calculator.aboveRangeDifference")
                        }
                    }
                    .padding(.vertical, 20)

                    CardDivider()

                    NavigationLink {
                        CalculationDetailsView(result: result)
                    } label: {
                        HStack(spacing: 12) {
                            Text("Rincian perhitungan")
                                .font(.headline)

                            Spacer(minLength: 12)

                            Image(systemName: "chevron.right")
                                .font(.body.weight(.semibold))
                                .accessibilityHidden(true)
                        }
                        .foregroundStyle(AppColor.accent)
                        .frame(minHeight: 48)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Membuka rincian nilai yang digunakan dalam perhitungan")
                    .accessibilityIdentifier("calculator.detailsLink")
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("calculator.result")
            .animation(accessibilityReduceMotion ? nil : .easeInOut(duration: 0.18), value: result.formattedEGFR)
        } else if viewModel.validationMessage == nil {
            CalculatorCard {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Siap menghitung", systemImage: "function")
                        .font(.headline)
                        .foregroundStyle(AppColor.textPrimary)

                    Text("Lengkapi data pasien untuk melihat estimasi e-LFG.")
                        .font(.subheadline)
                        .foregroundStyle(AppColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

private struct AdaptiveInputRow<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 10) {
                    titleLabel
                    content
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                HStack(alignment: .center, spacing: 8) {
                    titleLabel
                    Spacer(minLength: 4)
                    content
                }
            }
        }
        .padding(.vertical, 10)
        .frame(minHeight: 64)
    }

    private var titleLabel: some View {
        Text(title)
            .font(.body)
            .foregroundStyle(AppColor.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

private struct NumericInputField: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    enum InputKind {
        case integer
        case decimal
    }

    let placeholder: String
    @Binding var text: String
    let inputKind: InputKind
    let field: CalculatorInputField
    let focusedField: FocusState<CalculatorInputField?>.Binding
    let regularWidth: CGFloat
    let accessibilityLabel: String
    let accessibilityIdentifier: String
    let clearAccessibilityLabel: String
    let clearAccessibilityIdentifier: String

    private var isFocused: Bool {
        focusedField.wrappedValue == field
    }

    private var showsClearButton: Bool {
        isFocused && !text.isEmpty
    }

    var body: some View {
        HStack(spacing: 0) {
            TextField(placeholder, text: $text)
                .keyboardType(inputKind == .decimal ? .decimalPad : .numberPad)
                .multilineTextAlignment(showsClearButton ? .trailing : .center)
                .font(.title2.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(AppColor.textPrimary)
                .focused(focusedField, equals: field)
                .padding(.leading, 10)
                .padding(.trailing, showsClearButton ? 0 : 10)
                .frame(minWidth: 34, maxWidth: .infinity, minHeight: 44)
                .accessibilityLabel(accessibilityLabel)
                .accessibilityIdentifier(accessibilityIdentifier)

            if showsClearButton {
                Button {
                    text = ""
                    focusedField.wrappedValue = field
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(AppColor.textSecondary)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(clearAccessibilityLabel)
                .accessibilityHint("Mengosongkan kolom dan mempertahankan papan ketik")
                .accessibilityIdentifier(clearAccessibilityIdentifier)
            }
        }
        .frame(maxWidth: dynamicTypeSize.isAccessibilitySize ? .infinity : nil)
        .frame(width: dynamicTypeSize.isAccessibilitySize ? nil : regularWidth)
        .frame(minHeight: 44)
        .background {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(AppColor.controlSurface)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(
                    isFocused ? AppColor.accent : AppColor.separator,
                    lineWidth: isFocused ? 2 : 1
                )
        }
        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

private struct KeyboardNavigationButton: View {
    let title: String
    let systemImage: String
    let accessibilityIdentifier: String
    let isDisabled: Bool
    let showsTitle: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            if showsTitle {
                Label(title, systemImage: systemImage)
                    .font(.subheadline.weight(.medium))
                    .frame(minHeight: 44)
                    .padding(.horizontal, 6)
            } else {
                Image(systemName: systemImage)
                    .frame(width: 44, height: 44)
            }
        }
        .buttonStyle(.plain)
        .foregroundStyle(isDisabled ? AppColor.textSecondary.opacity(0.45) : AppColor.accent)
        .disabled(isDisabled)
        .accessibilityLabel(title)
        .accessibilityIdentifier(accessibilityIdentifier)
    }
}

private struct InlineValidationMessage: View {
    let message: String

    var body: some View {
        Label(message, systemImage: "exclamationmark.circle")
            .font(.footnote)
            .foregroundStyle(AppColor.error)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel("Input tidak valid: \(message)")
            .accessibilityIdentifier("calculator.validation")
    }
}

private struct CalculatorCard<Content: View>: View {
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast

    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(20)
            .background {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(AppColor.surface)
            }
            .overlay {
                if colorSchemeContrast == .increased {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(AppColor.separator, lineWidth: 2)
                }
            }
    }
}

private struct CardDivider: View {
    var body: some View {
        Rectangle()
            .fill(AppColor.separator)
            .frame(height: 1)
            .accessibilityHidden(true)
    }
}

private struct CalculationDetailsView: View {
    let result: CalculatorViewModel.PresentedResult

    var body: some View {
        ZStack {
            AppColor.canvas
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    CalculatorCard {
                        VStack(spacing: 0) {
                            DetailRow(
                                label: "(P)reterm / (T)erm / (I)nfant / (A)nak",
                                value: result.patientGroupLabel,
                                alwaysStacked: true
                            )
                            CardDivider()
                            DetailRow(label: "Konstanta", value: result.formattedConstant)
                            CardDivider()
                            DetailRow(label: "Rerata atas", value: result.formattedUpper)
                            CardDivider()
                            DetailRow(label: "Rerata bawah", value: result.formattedLower)
                            CardDivider()
                            DetailRow(label: "Median", value: result.formattedMedian)
                            CardDivider()
                            DetailRow(label: "SD", value: result.formattedSD)
                            CardDivider()
                            DetailRow(
                                label: "Status perbandingan e-LFG",
                                value: result.comparisonStatusLabel,
                                alwaysStacked: true
                            )
                            .accessibilityLabel("Status perbandingan e-LFG")
                            .accessibilityValue(result.accessibleComparisonStatus)
                            .accessibilityIdentifier("calculator.detailsComparisonStatus")

                            if
                                let formattedDifference = result.formattedBelowRangeDifference,
                                let accessibleDifference = result.accessibleBelowRangeDifference
                            {
                                CardDivider()
                                DetailRow(
                                    label: "Perbandingan dengan batas bawah",
                                    value: formattedDifference,
                                    alwaysStacked: true
                                )
                                .accessibilityLabel("Selisih dari batas bawah rentang pembanding")
                                .accessibilityValue(accessibleDifference)
                                .accessibilityIdentifier("calculator.detailsBelowRangePercentage")
                            }

                            if
                                let formattedDifference = result.formattedAboveRangeDifference,
                                let accessibleDifference = result.accessibleAboveRangeDifference
                            {
                                CardDivider()
                                DetailRow(
                                    label: "Perbandingan dengan batas atas",
                                    value: formattedDifference,
                                    alwaysStacked: true
                                )
                                .accessibilityLabel("Selisih dari batas atas rentang pembanding")
                                .accessibilityValue(accessibleDifference)
                                .accessibilityIdentifier("calculator.detailsAboveRangeDifference")
                            }
                        }
                    }

                    CalculatorCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Catatan istilah")
                                .font(.system(.title3, design: .serif, weight: .semibold))
                                .foregroundStyle(AppColor.textPrimary)
                                .accessibilityAddTraits(.isHeader)

                            Text("Catatan istilah Excel: “Median” pada lembar kerja berisi nilai rerata dari tabel sumber. Status membandingkan e-LFG dengan rentang Rerata bawah hingga Rerata atas secara inklusif. Persentase hanya ditampilkan ketika e-LFG berada di bawah rentang dan dihitung terhadap Rerata bawah. Nilai rerata bukan ambang penilaian pasien.")
                                .font(.footnote)
                                .foregroundStyle(AppColor.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .frame(maxWidth: 640, alignment: .leading)
                .padding(16)
                .frame(maxWidth: .infinity)
            }
        }
        .navigationTitle("Rincian perhitungan")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .toolbarBackground(AppColor.canvas, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
    }
}

private struct DetailRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let label: String
    let value: String
    var alwaysStacked = false

    var body: some View {
        Group {
            if alwaysStacked || dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 6) {
                    labelText
                    valueText
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    labelText
                    Spacer(minLength: 12)
                    valueText
                        .multilineTextAlignment(.trailing)
                }
            }
        }
        .padding(.vertical, 14)
    }

    private var labelText: some View {
        Text(label)
            .font(.body)
            .foregroundStyle(AppColor.textSecondary)
    }

    private var valueText: some View {
        Text(value)
            .font(.body.weight(.medium))
            .monospacedDigit()
            .foregroundStyle(AppColor.textPrimary)
    }
}

struct CalculationInformationView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                AppColor.canvas
                    .ignoresSafeArea()

                ScrollView {
                    CalculatorCard {
                        VStack(alignment: .leading, spacing: 0) {
                            informationSection(
                                title: "Catatan metode",
                                text: "Metode lama dari lembar kerja—belum divalidasi secara klinis"
                            )
                            .accessibilityIdentifier("calculator.methodNotice")

                            CardDivider()

                            informationSection(
                                title: "Rumus",
                                text: "Versi ini mereproduksi persamaan lama dari lembar kerja yang disediakan: e-LFG = Konstanta × Tinggi Badan (cm) ÷ Serum Kreatinin (mg/dL). Persamaan ini bukan persamaan bedside CKiD 2009."
                            )

                            CardDivider()

                            informationSection(
                                title: "Tentang hasil",
                                text: "Lembar kerja menamai output pembanding Rerata atas, Rerata bawah, Median, dan SD. Rentang yang ditampilkan adalah Rerata bawah hingga Rerata atas; rentang ini bukan interval rujukan diagnostik. Status perbandingan menggunakan batas bawah dan atas secara inklusif. Persentase hanya ditampilkan ketika e-LFG berada di bawah rentang dan menggambarkan selisih terhadap batas bawah; nilai rerata bukan ambang penilaian pasien."
                            )

                            CardDivider()

                            informationSection(
                                title: "Keterbatasan",
                                text: "Lembar kerja tidak mencantumkan sumber, versi, atau metode pemeriksaan kreatinin untuk konstanta K. Konfirmasikan protokol dan metode pemeriksaan yang dimaksud dengan tim nefrologi anak sebelum digunakan secara klinis. Estimasi ini bukan diagnosis dan tidak boleh menjadi satu-satunya dasar keputusan terapi."
                            )

                            CardDivider()

                            informationSection(
                                title: "Privasi",
                                text: "Perhitungan dilakukan di perangkat ini. Versi ini tidak menyimpan informasi pasien."
                            )
                        }
                    }
                    .frame(maxWidth: 640, alignment: .leading)
                    .padding(16)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("Tentang kalkulator ini")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(AppColor.canvas, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Selesai") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func informationSection(title: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(.title3, design: .serif, weight: .semibold))
                .foregroundStyle(AppColor.textPrimary)
                .accessibilityAddTraits(.isHeader)

            Text(text)
                .font(.body)
                .foregroundStyle(AppColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 16)
    }
}

private extension PatientGroup {
    var calculatorShortCode: String {
        switch self {
        case .pretermNeonate:
            "P"
        case .termNeonate:
            "T"
        case .infant:
            "I"
        case .childOrAdolescent:
            "A"
        }
    }
}

#Preview("Light") {
    CalculatorView()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    CalculatorView()
        .preferredColorScheme(.dark)
}
