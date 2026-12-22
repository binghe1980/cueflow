//
//  ScriptEditorView.swift
//  Cueflow
//
//  Polished single-track, auto-saving, live-syncing script editor:
//   • Delete confirmation dialog (prevents accidental one-click script loss).
//   • Right-click context menu on every script: Pin/Unpin, Duplicate, Export, Delete.
//   • 1-click Smart Oral Breath-Line Formatter (智能口播断句), rich oral markup
//     insertion (`★ 重点词`, `⏸ 动作/停顿`), visual Cue-Card pills, Card Preview,
//     and WYSIWYG "Match Prompter Width" centered paper column mode.
//

import AppKit
import SwiftUI

enum OralLineFormatter {
    private static let majorTerminators: Set<Character> = ["。", "！", "？", "!", "?", "；", ";"]
    private static let clausePauses: Set<Character> = ["，", ",", "、", "：", ":", "—"]

    static func format(_ raw: String, targetLineUnits: Int = 18) -> String {
        let lines = raw.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
        var output: [String] = []

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty {
                if output.last != "" { output.append("") }
                continue
            }
            if CueParser.parseHeading(trimmed) != nil || trimmed.hasPrefix(">") {
                output.append(trimmed)
                continue
            }

            let sentences = splitKeepingDelimiter(trimmed, delimiters: majorTerminators)
            for sentence in sentences {
                let s = sentence.trimmingCharacters(in: .whitespaces)
                guard !s.isEmpty else { continue }
                if PrompterModel.readingUnitCount(in: s) <= targetLineUnits + 4 {
                    output.append(s)
                } else {
                    let clauses = splitKeepingDelimiter(s, delimiters: clausePauses)
                    var bucket = ""
                    for clause in clauses {
                        let c = clause.trimmingCharacters(in: .whitespaces)
                        guard !c.isEmpty else { continue }
                        if bucket.isEmpty {
                            bucket = c
                        } else if PrompterModel.readingUnitCount(in: bucket + c) <= targetLineUnits {
                            bucket += (needsSpaceBetween(bucket, c) ? " " : "") + c
                        } else {
                            output.append(bucket)
                            bucket = c
                        }
                    }
                    if !bucket.isEmpty { output.append(bucket) }
                }
            }
        }

        while output.last == "" { output.removeLast() }
        return output.joined(separator: "\n")
    }

    private static func splitKeepingDelimiter(_ text: String, delimiters: Set<Character>) -> [String] {
        var parts: [String] = []
        var cur = ""
        let chars = Array(text)
        var i = 0
        while i < chars.count {
            let ch = chars[i]
            cur.append(ch)
            if delimiters.contains(ch) {
                while i + 1 < chars.count && "”’\"')）]】》".contains(chars[i + 1]) {
                    i += 1
                    cur.append(chars[i])
                }
                parts.append(cur)
                cur = ""
            }
            i += 1
        }
        if !cur.trimmingCharacters(in: .whitespaces).isEmpty {
            parts.append(cur)
        }
        return parts
    }

    private static func needsSpaceBetween(_ a: String, _ b: String) -> Bool {
        guard let last = a.last, let first = b.first else { return false }
        return last.isASCII && first.isASCII && (last.isLetter || last.isNumber || last == ",")
    }
}

struct ScriptEditorView: View {
    @ObservedObject private var model = PrompterModel.shared
    @ObservedObject private var lm = LocalizationManager.shared
    @ObservedObject private var library = ScriptLibrary.shared

    @State private var selectedID: UUID?
    @State private var searchQuery: String = ""
    @State private var draftTitle: String = ""
    @State private var draftContent: String = ""
    @State private var showingCardPreview: Bool = false
    @AppStorage("editorMatchPrompterPaperWidth") private var matchPrompterWidth: Bool = false
    @State private var previousContentBeforeSmartBreak: String?
    @State private var pendingDeleteID: UUID?
    @State private var fileErrorMessage: String?

    private var filteredItems: [ScriptItem] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return library.items }
        return library.items.filter {
            $0.title.lowercased().contains(q) || $0.content.lowercased().contains(q)
        }
    }

    /// Computes an editor column width matching the actual characters-per-line ratio of the prompter!
    private var simulatedPaperColumnWidth: CGFloat {
        let prompterW: Double = model.displayMode == .floating ? model.floatingWidth : model.overlayWidth
        let effectivePrompterW: Double = model.constrainReadingWidth
            ? min(prompterW - 40, max(300, min(560, model.fontSize * 16.5)))
            : max(260, prompterW - 40)
        let charsPerLine = max(10.0, min(38.0, effectivePrompterW / max(12.0, model.fontSize)))
        // Editor font is 15.5pt
        return CGFloat(charsPerLine * 15.8 + 36)
    }

    var body: some View {
        HStack(spacing: 0) {
            sidebar
                .frame(width: 256)
            Divider()
            detail
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onAppear { ensureUnifiedSelection() }
        .onChange(of: model.activeScriptID) { _, newActive in
            if let newActive, newActive != selectedID, library.item(newActive) != nil {
                selectedID = newActive
                loadSelectedIntoDraft(newActive)
            }
        }
        .onChange(of: selectedID) { _, newID in
            guard let newID, library.item(newID) != nil else { return }
            loadSelectedIntoDraft(newID)
            if model.activeScriptID != newID {
                model.loadLibraryScript(newID)
            }
        }
        .onChange(of: draftTitle) { _, value in
            guard let id = selectedID, library.title(for: id) != value else { return }
            library.setTitle(value, for: id)
        }
        .onChange(of: draftContent) { _, value in
            guard let id = selectedID else { return }
            if library.content(for: id) != value {
                library.setContent(value, for: id)
            }
            if model.activeScriptID == id, model.script != value {
                model.script = value
            }
        }
        .confirmationDialog(
            lm.l(.libDeleteConfirmTitle),
            isPresented: Binding(
                get: { pendingDeleteID != nil },
                set: { if !$0 { pendingDeleteID = nil } }
            )
        ) {
            Button(lm.l(.libDelete), role: .destructive) {
                if let id = pendingDeleteID {
                    performDelete(id: id)
                }
                pendingDeleteID = nil
            }
            Button(lm.l(.statsCancel), role: .cancel) {
                pendingDeleteID = nil
            }
        } message: {
            Text(lm.l(.libDeleteConfirmMsg))
        }
        .alert(lm.l(.edFileOpFailed), isPresented: Binding(
            get: { fileErrorMessage != nil },
            set: { _ in fileErrorMessage = nil }
        )) {
            Button(lm.l(.edOK), role: .cancel) {}
        } message: {
            Text(fileErrorMessage ?? lm.l(.edFileOpFailedMsg))
        }
    }

    // MARK: - Sidebar

    private var sidebar: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextField(lm.l(.libSearch), text: $searchQuery)
                    .textFieldStyle(.plain)
                    .font(.subheadline)
                if !searchQuery.isEmpty {
                    Button {
                        searchQuery = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
            .padding(10)

            Divider()

            List(selection: $selectedID) {
                ForEach(filteredItems) { item in
                    sidebarRow(item)
                        .tag(item.id)
                        .contextMenu {
                            Button {
                                library.togglePin(id: item.id)
                            } label: {
                                Label(item.isPinned ? lm.l(.libUnpin) : lm.l(.libPin),
                                      systemImage: item.isPinned ? "pin.slash" : "pin")
                            }
                            Button {
                                duplicateItem(item.id)
                            } label: {
                                Label(lm.l(.libDuplicate), systemImage: "plus.square.on.square")
                            }
                            Button {
                                Task { await exportText(item.content) }
                            } label: {
                                Label(lm.l(.edExport), systemImage: "square.and.arrow.up")
                            }
                            Divider()
                            Button(role: .destructive) {
                                pendingDeleteID = item.id
                            } label: {
                                Label(lm.l(.libDelete), systemImage: "trash")
                            }
                        }
                }
            }
            .listStyle(.sidebar)

            Divider()

            HStack(spacing: 8) {
                Menu {
                    Button(lm.l(.libNewBlank)) { addNew() }
                    Button(lm.l(.libNewCue)) { addNewCue() }
                    Divider()
                    Button {
                        NotificationCenter.default.post(name: .cueflowOpenScriptStudio, object: nil)
                    } label: {
                        Label(lm.l(.menuScriptStudio), systemImage: "sparkles")
                    }
                } label: {
                    Label(lm.l(.libNewScript), systemImage: "plus")
                        .labelStyle(.iconOnly)
                }
                .menuIndicator(.hidden)
                .fixedSize()
                .help(lm.l(.libNewScript))

                Button {
                    if let id = selectedID { duplicateItem(id) }
                } label: {
                    Image(systemName: "plus.square.on.square")
                }
                .disabled(selectedID == nil)
                .help(lm.l(.libDuplicate))

                Button {
                    if let id = selectedID { pendingDeleteID = id }
                } label: {
                    Image(systemName: "trash")
                }
                .disabled(selectedID == nil)
                .help(lm.l(.libDelete))

                Spacer()

                Button(lm.l(.edImport)) { Task { await importScriptAsync() } }
                    .controlSize(.small)
            }
            .padding(9)
        }
        .background(Color(nsColor: .underPageBackgroundColor).opacity(0.35))
    }

    private func sidebarRow(_ item: ScriptItem) -> some View {
        let isActive = model.activeScriptID == item.id
        let units = PrompterModel.readingUnitCount(in: CueParser.parse(item.content).spokenOnly)
        return VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 5) {
                if isActive {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 7, height: 7)
                        .help(lm.l(.edActiveInPrompter))
                }
                if item.isPinned {
                    Image(systemName: "pin.fill")
                        .font(.system(size: 9))
                        .foregroundStyle(.orange)
                }
                Text(item.title.isEmpty ? lm.l(.libUntitled) : item.title)
                    .font(.system(size: 13, weight: isActive ? .semibold : .regular))
                    .lineLimit(1)
                Spacer(minLength: 4)
                typeBadge(for: item)
            }
            HStack(spacing: 6) {
                Text(lm.l(.edWordsCountFormat, units))
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
                Text("·")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                Text(item.updatedAt, format: .dateTime.month().day().hour().minute())
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 2)
    }

    // MARK: - Detail Editor & Visual Toolbar

    private var detail: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Top Row: Title + Paper Width Simulator Toggle + Card Preview Switcher
            HStack(spacing: 10) {
                TextField(lm.l(.libTitle), text: $draftTitle)
                    .font(.system(size: 15, weight: .semibold))
                    .textFieldStyle(.roundedBorder)

                Toggle(isOn: $matchPrompterWidth) {
                    Label(lm.l(.edPaperWidthToggle), systemImage: "arrow.left.and.right.text.vertical")
                        .font(.caption)
                }
                .toggleStyle(.button)
                .controlSize(.small)
                .help(lm.l(.edPaperWidthHelp))

                Picker("", selection: $showingCardPreview) {
                    Text(lm.l(.edEditRaw)).tag(false)
                    Text(lm.l(.edPreviewCards)).tag(true)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }

            // Formatting, Oral Markup & Cue-Card Tools Strip
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    Button {
                        applySmartOralBreak()
                    } label: {
                        Label(lm.l(.edSmartBreak), systemImage: "text.line.first.and.arrowtriangle.forward")
                            .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(draftContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .help(lm.l(.edSmartBreakHelp))

                    if previousContentBeforeSmartBreak != nil {
                        Button(lm.l(.editUndo)) {
                            if let prev = previousContentBeforeSmartBreak {
                                draftContent = prev
                                previousContentBeforeSmartBreak = nil
                            }
                        }
                        .buttonStyle(.borderless)
                        .font(.caption)
                    }

                    Divider().frame(height: 16)

                    // Rich Oral Markup chips (**重点** & 【停顿/动作】)
                    insertChip(lm.l(.edInsertEmphasis), tint: .orange) {
                        appendInlineSnippet(lm.l(.edSnippetEmphasis))
                    }
                    insertChip(lm.l(.edInsertStageCue), tint: .cyan) {
                        appendInlineSnippet(lm.l(.edSnippetStageCue))
                    }

                    Divider().frame(height: 16)

                    // Visual Cue-Card structure insertion pills
                    insertChip(lm.l(.edInsertSection)) {
                        appendSnippet(lm.l(.edSnippetSection))
                    }
                    insertChip(lm.l(.edInsertMust)) {
                        ensureHasSectionHeadingThenAppend(lm.l(.edSnippetMust))
                    }
                    insertChip(lm.l(.edInsertOptional)) {
                        ensureHasSectionHeadingThenAppend(lm.l(.edSnippetOptional))
                    }

                    Spacer(minLength: 8)

                    Button {
                        StudioLaunch.shared.rewrite = .init(title: draftTitle, content: draftContent)
                        NotificationCenter.default.post(name: .cueflowOpenScriptStudio, object: nil)
                    } label: {
                        Label(lm.l(.stuRewrite), systemImage: "sparkles")
                            .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(draftContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }

            // Main Editor (with optional WYSIWYG prompter column paper width!) or Visual Card Preview
            if showingCardPreview {
                visualCardPreview
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(matchPrompterWidth
                              ? Color.secondary.opacity(0.06)
                              : Color(nsColor: .textBackgroundColor))

                    TextEditor(text: $draftContent)
                        .font(.system(size: 15.5, weight: .regular))
                        .lineSpacing(6)
                        .padding(10)
                        .frame(maxWidth: matchPrompterWidth ? simulatedPaperColumnWidth : .infinity)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(Color(nsColor: .textBackgroundColor))
                                .shadow(color: matchPrompterWidth ? Color.black.opacity(0.06) : .clear, radius: 4, y: 1)
                        )
                        .padding(matchPrompterWidth ? 8 : 0)
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color.secondary.opacity(0.16), lineWidth: 1)
                )
            }

            footerStatsBar
        }
        .padding(14)
    }

    private func insertChip(_ title: String, tint: Color = .secondary, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(tint == .secondary ? Color.primary.opacity(0.85) : tint)
                .padding(.horizontal, 8.5)
                .padding(.vertical, 3.5)
                .background(tint.opacity(0.11), in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private var visualCardPreview: some View {
        let parsed = CueParser.parse(draftContent)
        return ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                if parsed.canUseCueMode {
                    ForEach(Array(parsed.sections.enumerated()), id: \.element.id) { idx, section in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("\(idx + 1). \(section.title.isEmpty ? lm.l(.libUntitled) : section.title)")
                                    .font(.headline)
                                Spacer()
                                if let b = section.timeBudgetSeconds {
                                    Label(TimeFormat.clock(b), systemImage: "timer")
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                }
                            }
                            if !section.spoken.isEmpty {
                                Text(section.spoken)
                                    .font(.system(size: 14))
                                    .foregroundStyle(.primary.opacity(0.9))
                                    .padding(.vertical, 2)
                            }
                            ForEach(Array(section.materials.enumerated()), id: \.offset) { _, mat in
                                HStack(alignment: .top, spacing: 6) {
                                    Image(systemName: mat.isOptional ? "circle.dashed" : "circle.fill")
                                        .font(.system(size: 8))
                                        .foregroundStyle(mat.isOptional ? Color.secondary : Color.orange)
                                        .padding(.top, 5)
                                    Text(mat.text)
                                        .font(.callout)
                                        .foregroundStyle(mat.isOptional ? .secondary : .primary)
                                }
                            }
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.secondary.opacity(0.07)))
                    }
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "rectangle.stack.badge.plus")
                            .font(.title2)
                            .foregroundStyle(.secondary)
                        Text(lm.l(.cueNoOutlineHint))
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 48)
                }
            }
            .padding(4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var footerStatsBar: some View {
        let parsed = CueParser.parse(draftContent)
        let spokenTarget = parsed.spokenOnly.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? draftContent : parsed.spokenOnly
        let cleanSpoken = OralMarkup.parse(spokenTarget)
        let spokenWithoutStageCues = ScriptTokenizer.tokenize(cleanSpoken.displayText, skippedRanges: cleanSpoken.stageCueRanges)
        let words = spokenWithoutStageCues.isEmpty ? PrompterModel.readingUnitCount(in: cleanSpoken.displayText) : spokenWithoutStageCues.count
        let upm = max(60, model.currentEstimatedUnitsPerMinute)
        let estSeconds = words > 0 ? Int((Double(words) / Double(upm) * 60.0).rounded()) : 0

        return HStack(spacing: 12) {
            HStack(spacing: 5) {
                Circle().fill(Color.green).frame(width: 6, height: 6)
                Text(lm.l(.edActiveInPrompter))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Divider().frame(height: 12)

            Text(lm.l(.edWordsCountFormat, words))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)

            Text(lm.l(.edEstimatedReadTime, TimeFormat.clock(estSeconds)))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)

            if parsed.canUseCueMode {
                Text("· " + lm.l(.edCardsCountFormat, parsed.sections.count))
                    .font(.caption)
                    .foregroundStyle(.orange)
            }

            Spacer()

            Button(lm.l(.edExport)) { Task { await exportText(draftContent) } }
                .controlSize(.small)
                .disabled(draftContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }

    @ViewBuilder
    private func typeBadge(for item: ScriptItem) -> some View {
        let isCue = CueParser.parse(item.content).hasStructure
        Text(isCue ? lm.l(.badgeCue) : lm.l(.badgeRead))
            .font(.system(size: 9, weight: .medium))
            .padding(.horizontal, 5)
            .padding(.vertical, 1)
            .background((isCue ? Color.orange : Color.secondary).opacity(0.18), in: Capsule())
            .foregroundStyle(isCue ? Color.orange : Color.secondary)
    }

    // MARK: - Helpers

    private func ensureUnifiedSelection() {
        if let activeID = model.activeScriptID, library.item(activeID) != nil {
            selectedID = activeID
            loadSelectedIntoDraft(activeID)
            return
        }
        let currentText = model.script.trimmingCharacters(in: .whitespacesAndNewlines)
        if !currentText.isEmpty {
            if let existing = library.items.first(where: { $0.content == model.script }) {
                model.activeScriptID = existing.id
                selectedID = existing.id
                loadSelectedIntoDraft(existing.id)
            } else {
                let id = library.add(title: deriveTitle(from: model.script), content: model.script)
                model.activeScriptID = id
                selectedID = id
                loadSelectedIntoDraft(id)
            }
        } else if let first = library.items.first {
            selectedID = first.id
            model.loadLibraryScript(first.id)
            loadSelectedIntoDraft(first.id)
        } else {
            addNew()
        }
    }

    private func loadSelectedIntoDraft(_ id: UUID) {
        guard let item = library.item(id) else { return }
        previousContentBeforeSmartBreak = nil
        draftTitle = item.title
        draftContent = item.content
    }

    private func applySmartOralBreak() {
        let formatted = OralLineFormatter.format(draftContent)
        guard formatted != draftContent else { return }
        previousContentBeforeSmartBreak = draftContent
        draftContent = formatted
    }

    private func appendInlineSnippet(_ snippet: String) {
        showingCardPreview = false
        if draftContent.isEmpty || draftContent.hasSuffix("\n") || draftContent.hasSuffix(" ") {
            draftContent += snippet
        } else {
            draftContent += " " + snippet
        }
    }

    private func appendSnippet(_ snippet: String) {
        showingCardPreview = false
        if draftContent.isEmpty {
            draftContent = snippet.trimmingCharacters(in: .newlines) + "\n"
        } else if draftContent.hasSuffix("\n") {
            draftContent += snippet.hasPrefix("\n") ? String(snippet.dropFirst()) : snippet
        } else {
            draftContent += snippet
        }
    }

    private func ensureHasSectionHeadingThenAppend(_ line: String) {
        if !CueParser.parse(draftContent).hasStructure {
            appendSnippet(lm.l(.edSnippetSection) + line)
        } else {
            appendSnippet("\n" + line)
        }
    }

    private func addNew() {
        let id = library.add(title: lm.l(.libUntitled), content: "")
        selectedID = id
        model.loadLibraryScript(id)
    }

    private func addNewCue() {
        let id = library.add(title: lm.l(.libCueTemplateTitle), content: lm.l(.libCueTemplateBody))
        selectedID = id
        model.loadLibraryScript(id)
    }

    private func duplicateItem(_ id: UUID) {
        if let copyID = library.duplicate(id: id, copySuffix: lm.l(.libCopySuffix)) {
            selectedID = copyID
            model.loadLibraryScript(copyID)
        }
    }

    private func performDelete(id: UUID) {
        let wasSelected = (selectedID == id)
        library.delete(id: id)
        if wasSelected {
            if let next = library.items.first {
                selectedID = next.id
                model.loadLibraryScript(next.id)
            } else {
                model.clearScript()
                addNew()
            }
        }
    }

    private func deriveTitle(from text: String) -> String {
        let firstLine = text.split(whereSeparator: \.isNewline).first.map(String.init) ?? ""
        let trimmed = firstLine.replacingOccurrences(of: "#", with: "").trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? lm.l(.libUntitled) : String(trimmed.prefix(28))
    }

    @MainActor
    private func importScriptAsync() async {
        let url = await FilePanelCoordinator.presentImportPanel(from: NSApp.keyWindow)
        guard let url else { return }
        do {
            let text = try await ScriptFileIO.importText(from: url)
            let title = url.deletingPathExtension().lastPathComponent
            let id = library.add(title: title.isEmpty ? deriveTitle(from: text) : title, content: text)
            selectedID = id
            model.loadLibraryScript(id)
        } catch {
            fileErrorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func exportText(_ content: String) async {
        guard !content.isEmpty else { return }
        let url = await FilePanelCoordinator.presentExportPanel(from: NSApp.keyWindow)
        guard let url else { return }
        do {
            try await ScriptFileIO.exportText(content, to: url)
        } catch {
            fileErrorMessage = error.localizedDescription
        }
    }
}
