import Foundation
import SwiftUI

@MainActor
final class SnippetStore: ObservableObject {
    @Published var snippets: [Snippet] = [] {
        didSet {
            save()
            if snippets.map(\.shortcut) != oldValue.map(\.shortcut) { registerHotKeys() }
            // Editing a snippet's text restarts its steps.
            let oldTexts = Dictionary(uniqueKeysWithValues: oldValue.map { ($0.id, $0.text) })
            for s in snippets where nextStep[s.id] != nil && oldTexts[s.id] != s.text {
                nextStep[s.id] = nil
            }
        }
    }

    struct ActiveStep: Equatable {
        let snippetID: UUID
        let step: Int
    }

    /// For multi-step snippets: the index of the step the next shortcut press will type.
    /// Equal to the step count once every step has been typed.
    @Published private(set) var nextStep: [UUID: Int] = [:]
    /// The step most recently started (only meaningful while `typer.isTyping`).
    @Published private(set) var activeStep: ActiveStep?
    /// Snippet IDs whose shortcut the system refused (taken by another app).
    @Published private(set) var failedRegistrations: Set<UUID> = []

    @Published var charactersPerSecond: Double =
        UserDefaults.standard.object(forKey: "charactersPerSecond") as? Double ?? 18 {
        didSet { UserDefaults.standard.set(charactersPerSecond, forKey: "charactersPerSecond") }
    }
    @Published var humanize: Bool = UserDefaults.standard.object(forKey: "humanize") as? Bool ?? true {
        didSet { UserDefaults.standard.set(humanize, forKey: "humanize") }
    }

    let typer = Typer()
    private var hotKeysSuspended = false

    private let fileURL: URL = {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("DemoTyper", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("snippets.json")
    }()

    init() {
        if let data = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder().decode([Snippet].self, from: data) {
            snippets = decoded
        } else {
            snippets = [Snippet(
                title: "Welcome",
                text: "Hello! This text is being typed by DemoTyper.{pause 1}{enter}{wait}\nThis is step two. Press the shortcut again for each step.{enter}",
                shortcut: nil)]
        }
        registerHotKeys()
    }

    // MARK: - Editing

    func add() -> Snippet {
        let snippet = Snippet(title: "New Snippet", text: "")
        snippets.append(snippet)
        return snippet
    }

    func delete(id: UUID) {
        snippets.removeAll { $0.id == id }
    }

    func binding(for id: UUID) -> Binding<Snippet>? {
        guard snippets.contains(where: { $0.id == id }) else { return nil }
        return Binding(
            get: { [weak self] in
                self?.snippets.first { $0.id == id } ?? Snippet(title: "", text: "")
            },
            set: { [weak self] newValue in
                guard let self, let i = self.snippets.firstIndex(where: { $0.id == id }) else { return }
                self.snippets[i] = newValue
            })
    }

    /// Assigns a shortcut, removing it from any other snippet that had it.
    func assign(_ shortcut: Shortcut?, to id: UUID) {
        var updated = snippets
        if let shortcut {
            for i in updated.indices where updated[i].shortcut == shortcut && updated[i].id != id {
                updated[i].shortcut = nil
            }
        }
        if let i = updated.firstIndex(where: { $0.id == id }) { updated[i].shortcut = shortcut }
        snippets = updated
    }

    // MARK: - Typing

    func trigger(id: UUID) {
        if typer.isTyping {
            typer.cancel() // pressing any snippet shortcut mid-typing stops it
            return
        }
        guard let snippet = snippets.first(where: { $0.id == id }) else { return }
        let script = ScriptParser.parse(snippet.text)
        guard !script.steps.isEmpty else { return }
        guard Typer.isTrusted else {
            Typer.requestAccess() // don't advance a step we can't type
            return
        }
        var step = nextStep[id] ?? 0
        if step >= script.steps.count { step = 0 } // finished: start over
        nextStep[id] = step + 1
        activeStep = ActiveStep(snippetID: id, step: step)
        typer.run(script.steps[step], charactersPerSecond: charactersPerSecond, humanize: humanize)
    }

    func setNextStep(_ step: Int, for id: UUID) {
        nextStep[id] = step
    }

    func restartSteps(for id: UUID) {
        nextStep[id] = nil
    }

    func restartAllSteps() {
        nextStep = [:]
    }

    // MARK: - Hotkeys

    /// Temporarily disable hotkeys, e.g. while recording a new shortcut.
    func setHotKeysSuspended(_ suspended: Bool) {
        hotKeysSuspended = suspended
        registerHotKeys()
    }

    private func registerHotKeys() {
        HotKeyManager.shared.unregisterAll()
        guard !hotKeysSuspended else { return }
        var failed: Set<UUID> = []
        for snippet in snippets {
            guard let shortcut = snippet.shortcut else { continue }
            let id = snippet.id
            let ok = HotKeyManager.shared.register(shortcut) { [weak self] in
                Task { @MainActor in self?.trigger(id: id) }
            }
            if !ok { failed.insert(id) }
        }
        if failed != failedRegistrations { failedRegistrations = failed }
    }

    private func save() {
        do {
            let data = try JSONEncoder().encode(snippets)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            NSLog("DemoTyper: failed to save snippets: \(error)")
        }
    }
}
