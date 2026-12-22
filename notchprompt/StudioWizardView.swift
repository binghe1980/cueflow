//
//  StudioWizardView.swift
//  Cueflow (随读)
//
//  F9 AI Script Studio — 4-step wizard: pick template → fill fields →
//  streamed generation → preview/save. Talks to `StudioGenerating` only;
//  M1 uses the offline mock, M2 swaps in the Cloudflare gateway client.
//

import AppKit
import SwiftUI

private enum StudioStep: Int, Comparable {
    case pickTemplate = 1, fillFields, generating, preview
    static func < (lhs: StudioStep, rhs: StudioStep) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// Per-template step-2 draft so users never re-type between sessions.
private struct StudioDraft: Codable {
    var fields: [String: String]
    var durationSec: Int
    var tone: String
    var effort: String?
}

/// Cross-window launch requests into the studio (e.g. "AI polish this script"
/// from the editor). The wizard observes and consumes `rewrite`.
@MainActor
final class StudioLaunch: ObservableObject {
    static let shared = StudioLaunch()

    struct RewritePayload: Equatable {
        var title: String
        var content: String
    }

    @Published var rewrite: RewritePayload?
}

struct StudioWizardView: View {
    var dismiss: () -> Void

    @ObservedObject private var lm = LocalizationManager.shared
    @ObservedObject private var model = PrompterModel.shared
    @ObservedObject private var launch = StudioLaunch.shared

    @State private var generator: any StudioGenerating = MockStudioGenerator()
    @State private var catalog = TemplateCatalog.loadFromBundle()

    @State private var step: StudioStep = .pickTemplate
    @State private var selectedTemplateID: String?
    @State private var fieldValues: [String: String] = [:]
    @State private var durationSec: Int = 60
    @State private var tone: StudioTone = .energetic
    @State private var effort: String = "deep"
    @State private var lastTargetDuration: Int = 60
    @State private var genLocale: String = LocalizationManager.shared.language == .en ? "en" : "zh"
    @State private var validationMessage: String?

    @State private var generatedText: String = ""
    @State private var genTask: Task<Void, Never>?
    @State private var genError: StudioError?
    @State private var isStreaming = false

    @State private var resultTitle: String = ""
    @State private var isEditingResult = false
    @State private var savedItemID: UUID?
    @State private var gatewayHealthy = true
    @State private var showPrivacyNotice = false
    @State private var pendingRegenerate = false

    private static let privacyAckKey = "studioPrivacyAcknowledged"

    private var template: ScriptTemplate? {
        selectedTemplateID.flatMap { catalog.template($0) }
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            footer
        }
        .frame(minWidth: 760, minHeight: 540)
        .task {
            consumeLaunchRequest()
            await setupGenerator()
        }
        .onChange(of: launch.rewrite) { _, payload in
            if payload != nil { consumeLaunchRequest() }
        }
        .alert(lm.l(.stuPrivacyTitle), isPresented: $showPrivacyNotice) {
            Button(lm.l(.stuPrivacyOK)) {
                UserDefaults.standard.set(true, forKey: Self.privacyAckKey)
                Task { await generateTapped(regenerate: pendingRegenerate) }
            }
            Button(lm.l(.stuCancel), role: .cancel) {}
        } message: {
            Text(lm.l(.stuPrivacyMsg))
        }
    }

    /// "AI polish" from the editor: jump straight to step 2 of the hidden
    /// rewrite template with the original script preloaded.
    private func consumeLaunchRequest() {
        guard let payload = launch.rewrite else { return }
        launch.rewrite = nil
        guard let t = catalog.template("rewrite") else { return }
        selectedTemplateID = t.id
        loadDraftOrDefaults(for: t)
        let cap = t.field("original")?.maxLength ?? 8000
        fieldValues["original"] = String(payload.content.prefix(cap))
        generatedText = ""
        genError = nil
        savedItemID = nil
        isEditingResult = false
        let title = payload.title.trimmingCharacters(in: .whitespacesAndNewlines)
        resultTitle = title.isEmpty ? "" : "\(title) · \(lm.l(.stuRewriteSuffix))"
        step = .fillFields
    }

    /// Prefer the gateway when configured (M2); otherwise stay on the mock.
    /// An unreachable gateway disables generation instead of silently mocking.
    private func setupGenerator() async {
        guard let client = StudioClient.makeIfConfigured() else { return }
        generator = client
        gatewayHealthy = await client.checkHealth()
    }

    /// Re-probes a previously unreachable gateway before generating, so a
    /// recovered network doesn't require reopening the window.
    private func generateTapped(regenerate: Bool) async {
        // One-time notice before the first cloud generation (mock stays local).
        if generator is StudioClient, !UserDefaults.standard.bool(forKey: Self.privacyAckKey) {
            pendingRegenerate = regenerate
            showPrivacyNotice = true
            return
        }
        if let client = generator as? StudioClient, !gatewayHealthy {
            gatewayHealthy = await client.checkHealth()
            guard gatewayHealthy else {
                validationMessage = lm.l(.stuErrOffline)
                return
            }
        }
        startGeneration(regenerate: regenerate)
    }

    // MARK: Header (step indicator)

    private var header: some View {
        HStack(spacing: 10) {
            ForEach([StudioStep.pickTemplate, .fillFields, .generating, .preview], id: \.rawValue) { s in
                Button {
                    goBack(to: s)
                } label: {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(s == step ? Color.accentColor : Color.secondary.opacity(s < step ? 0.6 : 0.25))
                            .frame(width: 7, height: 7)
                        Text(stepTitle(s))
                            .font(.caption)
                            .fontWeight(s == step ? .semibold : .regular)
                            .foregroundStyle(s == step ? .primary : .secondary)
                    }
                }
                .buttonStyle(.plain)
                .disabled(!canGoBack(to: s))
                .help(canGoBack(to: s) ? lm.l(.stuBack) : "")
                if s != .preview {
                    Rectangle().fill(Color.secondary.opacity(0.2)).frame(width: 24, height: 1)
                }
            }
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    /// Earlier steps in the indicator double as back-navigation (a frequent
    /// ask: "how do I get back to the templates from the result page?").
    private func canGoBack(to s: StudioStep) -> Bool {
        guard !isStreaming else { return false }
        return s < step && s != .generating
    }

    private func goBack(to s: StudioStep) {
        guard canGoBack(to: s) else { return }
        genError = nil
        step = s
    }

    private func stepTitle(_ s: StudioStep) -> String {
        switch s {
        case .pickTemplate: return lm.l(.stuStep1Title)
        case .fillFields: return lm.l(.stuStep2Title)
        case .generating: return lm.l(.stuStep3Title)
        case .preview: return lm.l(.stuStep4Title)
        }
    }

    // MARK: Content

    @ViewBuilder
    private var content: some View {
        switch step {
        case .pickTemplate: templatePicker
        case .fillFields: fieldForm
        case .generating: generatingView
        case .preview: previewView
        }
    }

    // MARK: Step 1 — template cards

    private var templatePicker: some View {
        ScrollView {
            if catalog.templates.isEmpty {
                Text(lm.l(.stuCatalogMissing))
                    .foregroundStyle(.secondary)
                    .padding(40)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 12)], spacing: 12) {
                ForEach(catalog.templates.filter { !$0.isHidden }) { t in
                    templateCard(t)
                }
            }
            .padding(16)
        }
    }

    private func templateCard(_ t: ScriptTemplate) -> some View {
        let selected = t.id == selectedTemplateID
        return Button {
            selectTemplate(t)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: t.icon)
                        .font(.title3)
                        .foregroundStyle(selected ? Color.accentColor : .secondary)
                        .frame(width: 24)
                    Text(t.name.text(for: lm.language.rawValue))
                        .font(.headline)
                    Spacer()
                }
                Text(t.tagline.text(for: lm.language.rawValue))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(t.durationPresets.map(durationLabel).joined(separator: " / "))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(selected ? Color.accentColor.opacity(0.12) : Color.secondary.opacity(0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(selected ? Color.accentColor : Color.clear, lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
    }

    private func selectTemplate(_ t: ScriptTemplate) {
        let switching = selectedTemplateID != t.id
        selectedTemplateID = t.id
        if switching || fieldValues.isEmpty {
            loadDraftOrDefaults(for: t)
        }
        step = .fillFields
    }

    // MARK: Step 2 — dynamic form

    private var fieldForm: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let t = template {
                    // Responsive 2-column card grid for common generation parameters (never clips in EN or narrow widths).
                    LazyVGrid(columns: [GridItem(.flexible(minimum: 260), spacing: 16),
                                        GridItem(.flexible(minimum: 260), spacing: 16)],
                              alignment: .leading,
                              spacing: 12) {
                        if !t.durationPresets.isEmpty {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(lm.l(.stuDuration)).font(.caption).foregroundStyle(.secondary)
                                Picker("", selection: $durationSec) {
                                    ForEach(t.durationPresets, id: \.self) { Text(durationLabel($0)).tag($0) }
                                }
                                .pickerStyle(.segmented)
                                .labelsHidden()
                            }
                        }
                        VStack(alignment: .leading, spacing: 5) {
                            Text(lm.l(.stuTone)).font(.caption).foregroundStyle(.secondary)
                            Picker("", selection: $tone) {
                                ForEach(StudioTone.allCases) { Text(toneLabel($0)).tag($0) }
                            }
                            .pickerStyle(.segmented)
                            .labelsHidden()
                        }
                        VStack(alignment: .leading, spacing: 5) {
                            Text(lm.l(.stuGenLanguage)).font(.caption).foregroundStyle(.secondary)
                            Picker("", selection: $genLocale) {
                                Text("中文").tag("zh")
                                Text("English").tag("en")
                            }
                            .pickerStyle(.segmented)
                            .labelsHidden()
                        }
                        VStack(alignment: .leading, spacing: 5) {
                            Text(lm.l(.stuEffort)).font(.caption).foregroundStyle(.secondary)
                            Picker("", selection: $effort) {
                                Text(lm.l(.stuEffortDeep)).tag("deep")
                                Text(lm.l(.stuEffortFast)).tag("fast")
                            }
                            .pickerStyle(.segmented)
                            .labelsHidden()
                        }
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.secondary.opacity(0.06)))

                    Divider()

                    ForEach(t.fields) { field in
                        fieldView(field)
                    }
                }
            }
            .padding(16)
        }
    }

    @ViewBuilder
    private func fieldView(_ field: StudioTemplateField) -> some View {
        let lang = lm.language.rawValue
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 3) {
                Text(field.label.text(for: lang)).font(.caption).foregroundStyle(.secondary)
                if field.required {
                    Text("*").font(.caption).foregroundStyle(.red)
                }
                if field.importAllowed {
                    Spacer()
                    Button(lm.l(.stuImportFromDoc)) {
                        Task { await importIntoField(field) }
                    }
                    .buttonStyle(.link)
                    .font(.caption)
                }
            }
            switch field.kind {
            case .text:
                TextField(field.placeholder?.text(for: lang) ?? "", text: fieldBinding(field))
                    .textFieldStyle(.roundedBorder)
            case .multiline:
                ZStack(alignment: .topLeading) {
                    TextEditor(text: fieldBinding(field))
                        .font(.system(size: 12))
                        .frame(height: field.importAllowed ? 96 : 64)
                        // allowsHitTesting(false): a bare shape overlay swallows
                        // clicks and the editor can never gain focus by mouse.
                        .overlay(
                            RoundedRectangle(cornerRadius: 5)
                                .strokeBorder(Color.secondary.opacity(0.25))
                                .allowsHitTesting(false)
                        )
                    if (fieldValues[field.id] ?? "").isEmpty, let ph = field.placeholder?.text(for: lang) {
                        Text(ph)
                            .font(.system(size: 12))
                            .foregroundStyle(.tertiary)
                            .padding(.top, 8).padding(.leading, 5)
                            .allowsHitTesting(false)
                    }
                }
            case .segmented:
                Picker("", selection: fieldBinding(field)) {
                    ForEach(field.options ?? []) { opt in
                        Text(opt.label.text(for: lang)).tag(opt.id)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            case .toggle:
                Toggle("", isOn: Binding(
                    get: { fieldValues[field.id] != "off" },
                    set: { fieldValues[field.id] = $0 ? "on" : "off" }
                ))
                .toggleStyle(.switch)
                .labelsHidden()
            }
        }
    }

    /// L1 document import (PRD §7): fill a material field from TXT/MD/DOCX/PDF…
    /// via the existing ScriptFileIO pipeline, clamped to the field's cap.
    private func importIntoField(_ field: StudioTemplateField) async {
        guard let url = await FilePanelCoordinator.presentImportPanel(from: NSApp.keyWindow) else { return }
        do {
            let text = try await ScriptFileIO.importText(from: url)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if text.count > field.maxLength {
                fieldValues[field.id] = String(text.prefix(field.maxLength))
                validationMessage = lm.l(.stuImportTruncated, field.maxLength)
            } else {
                fieldValues[field.id] = text
                validationMessage = nil
            }
        } catch {
            validationMessage = error.localizedDescription
        }
    }

    private func fieldBinding(_ field: StudioTemplateField) -> Binding<String> {
        Binding(
            get: { fieldValues[field.id] ?? "" },
            set: { fieldValues[field.id] = String($0.prefix(field.maxLength)) }
        )
    }

    // MARK: Step 3 — streaming

    private var generatingView: some View {
        VStack(spacing: 0) {
            if let err = genError {
                VStack(spacing: 10) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.title)
                        .foregroundStyle(.orange)
                    Text(errorMessage(err))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                if generatedText.isEmpty {
                    // Reasoning models (deepseek-v4-pro) think 30–90s before the
                    // first visible character — show progress, not a blank page.
                    VStack(spacing: 10) {
                        ProgressView()
                        Text(effort == "deep" ? lm.l(.stuThinking) : lm.l(.stuStep3Title) + "…")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollViewReader { proxy in
                        ScrollView {
                            Text(generatedText)
                                .font(.system(size: 13, design: .monospaced))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(16)
                            Color.clear.frame(height: 1).id("bottom")
                        }
                        .onChange(of: generatedText) { _, _ in
                            proxy.scrollTo("bottom", anchor: .bottom)
                        }
                    }
                }
            }
        }
    }

    private func startGeneration(regenerate: Bool) {
        guard let t = template else { return }
        let missing = StudioRequest.missingRequiredFields(fieldValues, template: t)
        guard missing.isEmpty else {
            let lang = lm.language.rawValue
            let names = missing.compactMap { t.field($0)?.label.text(for: lang) }.joined(separator: "、")
            validationMessage = lm.l(.stuRequiredHint, names)
            return
        }
        validationMessage = nil
        saveDraft(for: t)

        let target = effectiveDuration(for: t)
        lastTargetDuration = target
        let request = StudioRequest(
            templateId: t.id,
            templateVersion: t.version,
            locale: genLocale,
            targetDurationSec: target,
            tone: tone,
            fields: StudioRequest.sanitizedFields(fieldValues, template: t),
            regenerate: regenerate,
            effort: effort
        )

        step = .generating
        generatedText = ""
        genError = nil
        isStreaming = true
        savedItemID = nil
        isEditingResult = false

        genTask = Task {
            do {
                for try await chunk in generator.generate(request) {
                    generatedText += chunk
                }
                guard !Task.isCancelled else { return }
                isStreaming = false
                finishToPreview()
            } catch let err as StudioError {
                isStreaming = false
                genError = err
            } catch is CancellationError {
                isStreaming = false
            } catch {
                isStreaming = false
                genError = .interrupted
            }
        }
    }

    /// Rewrite has no duration presets — target follows the original's length.
    private func effectiveDuration(for t: ScriptTemplate) -> Int {
        guard t.durationPresets.isEmpty else { return durationSec }
        let original = fieldValues["original"] ?? ""
        let units = PrompterModel.readingUnitCount(in: CueParser.parse(original).spokenOnly)
        let perMinute = genLocale == "en" ? 160.0 : 240.0
        return min(1800, max(30, Int(Double(units) / perMinute * 60.0)))
    }

    private func stopGeneration() {
        genTask?.cancel()
        genTask = nil
        isStreaming = false
        if generatedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            step = .fillFields
        } else {
            finishToPreview()
        }
    }

    private func finishToPreview() {
        if resultTitle.isEmpty, let t = template {
            let lang = lm.language.rawValue
            let topic = fieldValues["topic"] ?? fieldValues["productName"] ?? fieldValues["targetRole"] ?? ""
            let suffix = topic.isEmpty ? "" : " · \(topic.prefix(14))"
            resultTitle = "\(t.name.text(for: lang))\(suffix)"
        }
        step = .preview
    }

    // MARK: Step 4 — preview

    private var previewView: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Text(lm.l(.stuTitleLabel)).font(.caption).foregroundStyle(.secondary)
                TextField("", text: $resultTitle)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 340)
                Spacer()
                estimateBadge
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)

            if isEditingResult {
                TextEditor(text: $generatedText)
                    .font(.system(size: 13, design: .monospaced))
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
            } else {
                structuredPreview
            }
        }
    }

    private var structuredPreview: some View {
        let parsed = CueParser.parse(generatedText)
        return ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                if parsed.canUseCueMode {
                    ForEach(parsed.sections) { section in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(section.title).font(.headline)
                                if let b = section.timeBudgetSeconds {
                                    Text(String(format: "%d:%02d", b / 60, b % 60))
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            if !section.spoken.isEmpty {
                                Text(section.spoken).font(.system(size: 13))
                            }
                            ForEach(Array(section.materials.enumerated()), id: \.offset) { _, mat in
                                Label(mat.text, systemImage: mat.isOptional ? "circle.dashed" : "circle.fill")
                                    .font(.caption)
                                    .foregroundStyle(mat.isOptional ? .tertiary : .secondary)
                            }
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.secondary.opacity(0.06)))
                    }
                } else {
                    Text(generatedText)
                        .font(.system(size: 13, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        }
    }

    private var estimateBadge: some View {
        let est = estimatedSeconds
        let target = lastTargetDuration
        let off = target > 0 && abs(est - target) > Int(Double(target) * 0.2)
        return VStack(alignment: .trailing, spacing: 2) {
            Text(lm.l(.stuEstimated, durationLabel(est), durationLabel(target)))
                .font(.caption)
                .foregroundStyle(off ? Color.orange : Color.secondary)
            if off {
                Text(lm.l(.stuDurationOff))
                    .font(.caption2)
                    .foregroundStyle(.orange)
            }
        }
    }

    private var estimatedSeconds: Int {
        let spoken = CueParser.parse(generatedText).spokenOnly
        let units = PrompterModel.readingUnitCount(in: spoken)
        let perMinute = genLocale == "en" ? 160.0 : 240.0
        return Int(Double(units) / perMinute * 60.0)
    }

    // MARK: Save

    private func saveToLibrary(andUse use: Bool) {
        guard savedItemID == nil else {
            if use, let id = savedItemID { model.loadLibraryScript(id); dismiss() }
            return
        }
        let title = resultTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let id = ScriptLibrary.shared.add(
            title: title.isEmpty ? lm.l(.libUntitled) : title,
            content: generatedText
        )
        savedItemID = id
        if use {
            model.loadLibraryScript(id)
            dismiss()
        }
    }

    // MARK: Footer

    private var footer: some View {
        HStack(spacing: 10) {
            // Note: quotaRemaining stays plumbed through the client but is not
            // shown — usage limits become a Free/Pro tier concern later.
            if generator is MockStudioGenerator {
                Label(lm.l(.stuMockBadge), systemImage: "wifi.slash")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            if let msg = validationMessage, step == .fillFields {
                Text(msg).font(.caption).foregroundStyle(.orange)
            }
            Spacer()
            footerButtons
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    @ViewBuilder
    private var footerButtons: some View {
        switch step {
        case .pickTemplate:
            EmptyView()
        case .fillFields:
            Button(lm.l(.stuBack)) { step = .pickTemplate }
            Button(lm.l(.stuGenerate)) { Task { await generateTapped(regenerate: false) } }
                .buttonStyle(.borderedProminent)
                .disabled(template == nil)
        case .generating:
            if genError != nil {
                Button(lm.l(.stuBack)) { genError = nil; step = .fillFields }
                Button(lm.l(.stuRetry)) { Task { await generateTapped(regenerate: false) } }
                    .buttonStyle(.borderedProminent)
            } else {
                Button(lm.l(.stuStop)) { stopGeneration() }
            }
        case .preview:
            Button(lm.l(.stuNewRun)) { resetForNewRun() }
            Button(lm.l(.stuBack)) { step = .fillFields }
            Button(lm.l(.stuRegenerate)) { Task { await generateTapped(regenerate: true) } }
            Toggle(lm.l(.stuEditResult), isOn: $isEditingResult)
                .toggleStyle(.button)
            if savedItemID != nil {
                Label(lm.l(.stuSaved), systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .font(.caption)
            } else {
                Button(lm.l(.stuSave)) { saveToLibrary(andUse: false) }
            }
            Button(lm.l(.stuSaveAndUse)) { saveToLibrary(andUse: true) }
                .buttonStyle(.borderedProminent)
        }
    }

    /// Back to a clean template picker for the next script (state fully reset).
    private func resetForNewRun() {
        step = .pickTemplate
        generatedText = ""
        genError = nil
        resultTitle = ""
        savedItemID = nil
        isEditingResult = false
        validationMessage = nil
    }

    // MARK: Drafts

    private func draftKey(_ t: ScriptTemplate) -> String { "studioDraft.\(t.id)" }

    private func loadDraftOrDefaults(for t: ScriptTemplate) {
        durationSec = t.defaultDuration
        tone = t.defaultTone
        effort = "deep"
        var values: [String: String] = [:]
        for field in t.fields {
            if let def = field.defaultOption { values[field.id] = def }
        }
        if let data = UserDefaults.standard.data(forKey: draftKey(t)),
           let draft = try? JSONDecoder().decode(StudioDraft.self, from: data) {
            values.merge(draft.fields) { _, saved in saved }
            if t.durationPresets.contains(draft.durationSec) { durationSec = draft.durationSec }
            if let savedTone = StudioTone(rawValue: draft.tone) { tone = savedTone }
            if let savedEffort = draft.effort, savedEffort == "fast" || savedEffort == "deep" {
                effort = savedEffort
            }
        }
        fieldValues = values
        validationMessage = nil
    }

    private func saveDraft(for t: ScriptTemplate) {
        let draft = StudioDraft(fields: fieldValues, durationSec: durationSec, tone: tone.rawValue, effort: effort)
        if let data = try? JSONEncoder().encode(draft) {
            UserDefaults.standard.set(data, forKey: draftKey(t))
        }
    }

    // MARK: Helpers

    private func durationLabel(_ seconds: Int) -> String {
        let en = lm.language == .en
        if seconds < 60 { return en ? "\(seconds)s" : "\(seconds) 秒" }
        if seconds % 60 == 0 {
            let m = seconds / 60
            return en ? "\(m) min" : "\(m) 分钟"
        }
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }

    private func toneLabel(_ t: StudioTone) -> String {
        switch t {
        case .professional: return lm.l(.stuToneProfessional)
        case .warm: return lm.l(.stuToneWarm)
        case .humorous: return lm.l(.stuToneHumorous)
        case .energetic: return lm.l(.stuToneEnergetic)
        }
    }

    private func errorMessage(_ e: StudioError) -> String {
        switch e {
        case .offline: return lm.l(.stuErrOffline)
        case .quotaExceeded(let hint):
            return hint.map { lm.l(.stuErrQuota) + " (\($0))" } ?? lm.l(.stuErrQuota)
        case .upstreamFailed: return lm.l(.stuErrUpstream)
        case .maintenance: return lm.l(.stuErrMaintenance)
        case .badRequest, .interrupted: return lm.l(.stuErrGeneric)
        }
    }
}
