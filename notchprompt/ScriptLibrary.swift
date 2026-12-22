//
//  ScriptLibrary.swift
//  Cueflow
//
//  Persistent library of saved scripts (records). Supports pinning frequently
//  used openers to the top and one-click duplication for script revisions,
//  while preserving 100% backward-compatible JSON decoding for existing users.
//

import Foundation
import Combine

struct ScriptItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var content: String
    var updatedAt: Date = Date()
    var isPinned: Bool = false

    enum CodingKeys: String, CodingKey {
        case id, title, content, updatedAt, isPinned
    }

    init(id: UUID = UUID(), title: String, content: String, updatedAt: Date = Date(), isPinned: Bool = false) {
        self.id = id
        self.title = title
        self.content = content
        self.updatedAt = updatedAt
        self.isPinned = isPinned
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try c.decode(String.self, forKey: .title)
        content = try c.decode(String.self, forKey: .content)
        updatedAt = try c.decodeIfPresent(Date.self, forKey: .updatedAt) ?? Date()
        isPinned = try c.decodeIfPresent(Bool.self, forKey: .isPinned) ?? false
    }
}

@MainActor
final class ScriptLibrary: ObservableObject {
    static let shared = ScriptLibrary()

    @Published private(set) var items: [ScriptItem] = []

    private static let key = "scriptLibraryV1"

    private init() {
        load()
    }

    // MARK: Lookups

    func item(_ id: UUID) -> ScriptItem? { items.first { $0.id == id } }
    func title(for id: UUID) -> String? { item(id)?.title }
    func content(for id: UUID) -> String? { item(id)?.content }
    func index(of id: UUID) -> Int? { items.firstIndex { $0.id == id } }

    func cycledID(from current: UUID?, forward: Bool) -> UUID? {
        guard !items.isEmpty else { return nil }
        guard let current, let i = index(of: current) else {
            return forward ? items.first?.id : items.last?.id
        }
        let n = items.count
        let j = forward ? (i + 1) % n : (i - 1 + n) % n
        return items[j].id
    }

    // MARK: Mutations

    @discardableResult
    func add(title: String, content: String) -> UUID {
        let item = ScriptItem(title: title, content: content)
        let firstUnpinned = items.firstIndex(where: { !$0.isPinned }) ?? items.endIndex
        items.insert(item, at: firstUnpinned)
        save()
        return item.id
    }

    @discardableResult
    func duplicate(id: UUID, copySuffix: String) -> UUID? {
        guard let source = item(id) else { return nil }
        let baseTitle = source.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let newTitle = baseTitle.isEmpty ? copySuffix : "\(baseTitle) · \(copySuffix)"
        let copy = ScriptItem(title: newTitle, content: source.content, updatedAt: Date(), isPinned: source.isPinned)
        if let idx = index(of: id) {
            items.insert(copy, at: min(items.count, idx + 1))
        } else {
            items.insert(copy, at: 0)
        }
        sortPinnedFirst()
        save()
        return copy.id
    }

    func togglePin(id: UUID) {
        guard let i = index(of: id) else { return }
        items[i].isPinned.toggle()
        sortPinnedFirst()
        save()
    }

    func setTitle(_ newTitle: String, for id: UUID) {
        guard let i = items.firstIndex(where: { $0.id == id }), items[i].title != newTitle else { return }
        items[i].title = newTitle
        items[i].updatedAt = Date()
        save()
    }

    func setContent(_ newContent: String, for id: UUID) {
        guard let i = items.firstIndex(where: { $0.id == id }), items[i].content != newContent else { return }
        items[i].content = newContent
        items[i].updatedAt = Date()
        save()
    }

    func delete(id: UUID) {
        items.removeAll { $0.id == id }
        save()
    }

    func delete(atOffsets offsets: IndexSet) {
        items.remove(atOffsets: offsets)
        save()
    }

    private func sortPinnedFirst() {
        let pinned = items.filter(\.isPinned)
        let unpinned = items.filter { !$0.isPinned }
        items = pinned + unpinned
    }

    // MARK: Persistence

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: Self.key),
              let decoded = try? JSONDecoder().decode([ScriptItem].self, from: data) else { return }
        items = decoded
        sortPinnedFirst()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: Self.key)
        }
    }
}
