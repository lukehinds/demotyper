import Combine
import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: SnippetStore
    @State private var selection: UUID?
    @State private var pendingDelete: Snippet?

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                Section("Snippets") {
                    ForEach(store.snippets) { snippet in
                        SnippetRow(snippet: snippet,
                                   failed: store.failedRegistrations.contains(snippet.id),
                                   nextStep: store.nextStep[snippet.id])
                            .tag(snippet.id)
                            .contextMenu {
                                Button("Delete…", systemImage: "trash", role: .destructive) {
                                    requestDelete(snippet.id)
                                }
                            }
                    }
                    .onMove { store.snippets.move(fromOffsets: $0, toOffset: $1) }
                }
            }
            .listStyle(.sidebar)
            .onDeleteCommand { if let selection { requestDelete(selection) } }
            .navigationSplitViewColumnWidth(min: 240, ideal: 270)
            .safeAreaInset(edge: .bottom) {
                SettingsPanel(typer: store.typer)
                    .padding(10)
            }
            .toolbar {
                ToolbarItem {
                    Button {
                        withAnimation { selection = store.add().id }
                    } label: {
                        Label("Add Snippet", systemImage: "plus")
                    }
                    .keyboardShortcut("n")
                    .help("New snippet (⌘N)")
                }
                ToolbarItem {
                    Button {
                        if let selection { requestDelete(selection) }
                    } label: {
                        Label("Delete Snippet", systemImage: "trash")
                    }
                    .disabled(selection == nil)
                    .help("Delete snippet (⌫)")
                }
            }
        } detail: {
            if let selection, let binding = store.binding(for: selection) {
                SnippetEditor(snippet: binding, onDelete: { requestDelete(selection) })
                    .id(selection)
            } else {
                EmptyState { selection = store.add().id }
            }
        }
        .onAppear { if selection == nil { selection = store.snippets.first?.id } }
        .confirmationDialog(
            "Delete “\(pendingDelete.map { $0.title.isEmpty ? "Untitled" : $0.title } ?? "")”?",
            isPresented: Binding(get: { pendingDelete != nil },
                                 set: { if !$0 { pendingDelete = nil } }),
            presenting: pendingDelete
        ) { snippet in
            Button("Delete", role: .destructive) { delete(snippet.id) }
            Button("Cancel", role: .cancel) {}
        } message: { snippet in
            Text(snippet.shortcut.map { "Its shortcut \($0.displayString) will be freed. This can’t be undone." }
                 ?? "This can’t be undone.")
        }
    }

    private func requestDelete(_ id: UUID) {
        pendingDelete = store.snippets.first { $0.id == id }
    }

    private func delete(_ id: UUID) {
        let index = store.snippets.firstIndex { $0.id == id }
        withAnimation { store.delete(id: id) }
        if selection == id, let index {
            selection = store.snippets.indices.contains(index)
                ? store.snippets[index].id : store.snippets.last?.id
        }
    }
}

// MARK: - Sidebar

struct SnippetRow: View {
    let snippet: Snippet
    let failed: Bool
    let nextStep: Int?

    var body: some View {
        let stepCount = ScriptParser.parse(snippet.text).steps.count
        HStack(spacing: 10) {
            IconTile(symbol: snippet.symbol, color: snippet.accent, size: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(snippet.title.isEmpty ? "Untitled" : snippet.title)
                    .font(.system(.body, weight: .medium))
                    .lineLimit(1)
                HStack(spacing: 4) {
                    if stepCount > 1 {
                        Text(stepLabel(count: stepCount))
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Capsule().fill(.quaternary))
                    }
                    Text(preview)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 4)
            if let shortcut = snippet.shortcut {
                KeycapsView(shortcut: shortcut, size: .small, tint: failed ? .red : .secondary)
                    .help(failed ? "This shortcut is in use by another app" : "")
            }
        }
        .padding(.vertical, 4)
    }

    private func stepLabel(count: Int) -> String {
        guard let next = nextStep, next > 0 else { return "\(count) steps" }
        return next >= count ? "Done" : "Step \(next + 1)/\(count)"
    }

    private var preview: String {
        let flat = snippet.text.replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespaces)
        return flat.isEmpty ? "No text yet" : flat
    }
}

struct SettingsPanel: View {
    @EnvironmentObject var store: SnippetStore
    @ObservedObject var typer: Typer
    @State private var trusted = Typer.isTrusted
    private let timer = Timer.publish(every: 2, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !trusted {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Accessibility access needed", systemImage: "lock.shield.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.orange)
                    Text("DemoTyper needs it to type into other apps.")
                        .font(.caption2).foregroundStyle(.secondary)
                    Button("Grant Access…") { Typer.requestAccess() }
                        .controlSize(.small)
                        .buttonStyle(.borderedProminent)
                        .tint(.orange)
                }
                Divider()
            }

            if typer.isTyping {
                HStack(spacing: 8) {
                    Image(systemName: "keyboard.fill")
                        .foregroundStyle(Color.accentColor)
                        .symbolEffect(.pulse)
                    ProgressView(value: typer.progress)
                        .controlSize(.small)
                    Button { typer.cancel() } label: { Image(systemName: "stop.fill") }
                        .buttonStyle(.borderless)
                        .help("Stop typing")
                }
                Divider()
            }

            HStack {
                Text("Speed").font(.caption.weight(.semibold))
                Spacer()
                Text("\(Int(store.charactersPerSecond.rounded())) chars/sec")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: 6) {
                Image(systemName: "tortoise.fill").font(.caption).foregroundStyle(.secondary)
                Slider(value: $store.charactersPerSecond, in: 3...60)
                    .controlSize(.small)
                Image(systemName: "hare.fill").font(.caption).foregroundStyle(.secondary)
            }
            Toggle(isOn: $store.humanize) {
                Text("Human-like rhythm").font(.caption)
            }
            .toggleStyle(.switch)
            .controlSize(.mini)
        }
        .padding(12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.primary.opacity(0.08)))
        .animation(.snappy, value: typer.isTyping)
        .animation(.snappy, value: trusted)
        .onReceive(timer) { _ in trusted = Typer.isTrusted }
    }
}

// MARK: - Editor

struct SnippetEditor: View {
    @EnvironmentObject var store: SnippetStore
    @Binding var snippet: Snippet
    let onDelete: () -> Void

    @State private var previewing = false
    @State private var showReference = false
    @StateObject private var proxy = TextViewProxy()
    @FocusState private var titleFocused: Bool

    private var script: Script { ScriptParser.parse(snippet.text) }

    var body: some View {
        let script = self.script
        VStack(alignment: .leading, spacing: 16) {
            header(script)
            shortcutCard
            if script.steps.count > 1 {
                StepProgressView(typer: store.typer, snippet: snippet, script: script)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
            textCard(script)
        }
        .animation(.snappy, value: script.steps.count > 1)
        .padding(24)
        .frame(minWidth: 460, minHeight: 360)
        .background(Color(nsColor: .windowBackgroundColor))
        .onAppear { if snippet.title == "New Snippet" { titleFocused = true } }
    }

    private func header(_ script: Script) -> some View {
        HStack(alignment: .center, spacing: 14) {
            IconTile(symbol: snippet.symbol, color: snippet.accent, size: 48)
            VStack(alignment: .leading, spacing: 4) {
                // Wraps onto a second line instead of clipping long titles.
                TextField("Untitled", text: $snippet.title, axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .lineLimit(1...2)
                    .focused($titleFocused)
                    .onChange(of: snippet.title) { _, title in
                        // Titles are single-line: drop any pasted or typed line breaks.
                        if title.contains(where: \.isNewline) {
                            snippet.title = title.filter { !$0.isNewline }
                        }
                    }
                    .onSubmit { titleFocused = false }
                HStack(spacing: 12) {
                    stat("character.cursor.ibeam", "\(script.typedCharacterCount) characters")
                    if script.steps.count > 1 {
                        stat("list.number", "\(script.steps.count) steps")
                    } else {
                        stat("text.alignleft", "\(lineCount) \(lineCount == 1 ? "line" : "lines")")
                    }
                    stat("timer", "≈ \(durationText(script))")
                }
            }
            Spacer()
            Button(role: .destructive, action: onDelete) {
                Label("Delete", systemImage: "trash")
                    .foregroundStyle(.red)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .help("Delete this snippet")
        }
    }

    private var shortcutCard: some View {
        Card {
            HStack(spacing: 12) {
                Image(systemName: "command")
                    .font(.title3)
                    .foregroundStyle(snippet.accent)
                    .frame(width: 24)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Keyboard Shortcut").font(.headline)
                    if store.failedRegistrations.contains(snippet.id) {
                        Label("In use by another app. Pick a different one.",
                              systemImage: "exclamationmark.triangle.fill")
                            .font(.caption).foregroundStyle(.orange)
                            .lineLimit(1)
                    } else {
                        Text(snippet.shortcut == nil
                             ? "Type this snippet from any app."
                             : "Works in any app. Press again to stop.")
                            .font(.caption).foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer()
                ShortcutRecorder(
                    shortcut: snippet.shortcut,
                    onChange: { store.assign($0, to: snippet.id) },
                    onRecordingChanged: { store.setHotKeysSuspended($0) })
            }
        }
    }

    private func textCard(_ script: Script) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text(previewing ? "Preview" : "Text")
                    .font(.headline)
                Spacer()
                if !previewing {
                    CommandInsertMenu(proxy: proxy)
                    Button {
                        showReference.toggle()
                    } label: {
                        Image(systemName: "questionmark.circle")
                    }
                    .buttonStyle(.borderless)
                    .help("Command reference")
                    .popover(isPresented: $showReference, arrowEdge: .bottom) {
                        CommandReference()
                    }
                }
                Button {
                    withAnimation(.snappy) { previewing.toggle() }
                } label: {
                    Label(previewing ? "Stop" : "Preview",
                          systemImage: previewing ? "stop.fill" : "play.fill")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(script.steps.isEmpty)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)

            Divider()

            ZStack(alignment: .topLeading) {
                if previewing {
                    TypewriterPreview(script: script,
                                      charactersPerSecond: store.charactersPerSecond,
                                      humanize: store.humanize,
                                      onFinish: { withAnimation(.snappy) { previewing = false } })
                        .transition(.opacity)
                } else {
                    ScriptEditor(text: $snippet.text, proxy: proxy)
                    if snippet.text.isEmpty {
                        Text("Type or paste the text you want DemoTyper to type out…\nUse {wait} to split it into steps, and Insert for commands like {enter}.")
                            .font(.system(size: 13, design: .monospaced))
                            .foregroundStyle(.tertiary)
                            .padding(.leading, ScriptEditor.inset.width + 5)
                            .padding(.top, ScriptEditor.inset.height)
                            .allowsHitTesting(false)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(nsColor: .textBackgroundColor))
        }
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.primary.opacity(0.08)))
    }

    private func stat(_ symbol: String, _ text: String) -> some View {
        Label(text, systemImage: symbol)
            .font(.caption)
            .foregroundStyle(.secondary)
            .labelStyle(.titleAndIcon)
    }

    private var lineCount: Int {
        snippet.text.isEmpty ? 0 : snippet.text.split(separator: "\n", omittingEmptySubsequences: false).count
    }

    private func durationText(_ script: Script) -> String {
        let seconds = script.estimatedDuration(charactersPerSecond: store.charactersPerSecond)
        if seconds < 60 { return "\(Int(seconds.rounded()))s" }
        return "\(Int(seconds) / 60)m \(Int(seconds) % 60)s"
    }
}

struct EmptyState: View {
    let onCreate: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            IconTile(symbol: "keyboard", color: Theme.palette[0], size: 72)
            Text("No Snippet Selected")
                .font(.title2.weight(.semibold))
            Text("Create a snippet, give it a shortcut, and DemoTyper\nwill type it out for you, typewriter-style.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button("New Snippet", systemImage: "plus", action: onCreate)
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
