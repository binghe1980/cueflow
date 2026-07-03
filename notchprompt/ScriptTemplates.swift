//
//  ScriptTemplates.swift
//  Cueflow (随读)
//
//  F9 AI Script Studio — template catalog decoded from the bundled
//  Templates.json. Field definitions live client-side (they drive native
//  form UI); the per-template writing methodology (system prompts) lives
//  on the gateway and is never shipped in the app.
//
//  This file is also compiled standalone by Tools/studiotest, so it must
//  not depend on any other app source file.
//

import Foundation

// MARK: - Localized text (zh/en inline in JSON)

struct StudioLocalizedText: Codable, Equatable {
    var zh: String
    var en: String

    /// `languageCode` is the app language raw value ("zh-Hans" / "en").
    func text(for languageCode: String) -> String {
        languageCode.hasPrefix("en") ? en : zh
    }
}

// MARK: - Field model

enum StudioFieldKind: String, Codable {
    case text
    case multiline
    case segmented
    case toggle
}

struct StudioFieldOption: Codable, Identifiable, Equatable {
    var id: String
    var label: StudioLocalizedText
}

struct StudioTemplateField: Codable, Identifiable, Equatable {
    var id: String
    var kind: StudioFieldKind
    var required: Bool
    var maxLength: Int
    var label: StudioLocalizedText
    var placeholder: StudioLocalizedText?
    var options: [StudioFieldOption]?
    var defaultOption: String?
    /// Multiline fields that accept "import from document" (materials).
    var allowsImport: Bool?

    var importAllowed: Bool { allowsImport == true }
}

// MARK: - Tone

enum StudioTone: String, Codable, CaseIterable, Identifiable {
    case professional
    case warm
    case humorous
    case energetic

    var id: String { rawValue }
}

// MARK: - Template

struct ScriptTemplate: Codable, Identifiable, Equatable {
    var id: String
    var version: Int
    var icon: String
    var name: StudioLocalizedText
    var tagline: StudioLocalizedText
    var durationPresets: [Int]      // seconds; empty = duration follows content (rewrite)
    var defaultDuration: Int        // seconds
    var defaultTone: StudioTone
    var fields: [StudioTemplateField]
    /// Hidden templates (rewrite) are reachable via dedicated entry points only,
    /// not the picker grid.
    var hidden: Bool?

    var isHidden: Bool { hidden == true }

    func field(_ id: String) -> StudioTemplateField? {
        fields.first { $0.id == id }
    }
}

// MARK: - Catalog

struct TemplateCatalog: Codable, Equatable {
    var catalogVersion: Int
    var templates: [ScriptTemplate]

    func template(_ id: String) -> ScriptTemplate? {
        templates.first { $0.id == id }
    }

    static func load(from url: URL) throws -> TemplateCatalog {
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(TemplateCatalog.self, from: data)
    }

    /// Bundle-backed load used by the app. Missing/corrupt resource is a
    /// packaging bug: assert in debug, degrade to an empty catalog in release
    /// (the studio entry then shows an inline error instead of crashing).
    static func loadFromBundle() -> TemplateCatalog {
        guard let url = Bundle.main.url(forResource: "Templates", withExtension: "json") else {
            assertionFailure("Templates.json missing from bundle")
            return TemplateCatalog(catalogVersion: 0, templates: [])
        }
        do {
            return try load(from: url)
        } catch {
            assertionFailure("Templates.json failed to decode: \(error)")
            return TemplateCatalog(catalogVersion: 0, templates: [])
        }
    }
}

// MARK: - Generation request

/// Payload sent to the generator (mock in M1, Cloudflare gateway in M2).
/// Mirrors the wire contract in PRD §6.2 — field *values* only, no prompts.
struct StudioRequest: Codable, Equatable {
    var templateId: String
    var templateVersion: Int
    var locale: String              // "zh" | "en" (generation language)
    var targetDurationSec: Int
    var tone: StudioTone
    var fields: [String: String]    // fieldId -> user-entered value
    var regenerate: Bool
    /// "deep" = bounded reasoning (slower, deeper); "fast" = reasoning off.
    var effort: String = "deep"

    /// Field values trimmed and clamped to each field's maxLength; empty
    /// values dropped. Single choke point so UI, mock, and client agree.
    static func sanitizedFields(_ raw: [String: String], template: ScriptTemplate) -> [String: String] {
        var out: [String: String] = [:]
        for field in template.fields {
            guard let value = raw[field.id] else { continue }
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            out[field.id] = String(trimmed.prefix(field.maxLength))
        }
        return out
    }

    /// Missing required field ids (for step-2 validation).
    static func missingRequiredFields(_ raw: [String: String], template: ScriptTemplate) -> [String] {
        let sanitized = sanitizedFields(raw, template: template)
        return template.fields
            .filter { $0.required && sanitized[$0.id] == nil }
            .map(\.id)
    }
}
