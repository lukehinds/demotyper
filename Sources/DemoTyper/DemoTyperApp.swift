import SwiftUI

@main
struct DemoTyperApp: App {
    @StateObject private var store = SnippetStore()

    var body: some Scene {
        Window("DemoTyper", id: "main") {
            ContentView()
                .environmentObject(store)
                .frame(minWidth: 700, minHeight: 420)
        }
        .defaultSize(width: 860, height: 520)
        .commands {
            CommandGroup(replacing: .help) {
                HelpMenuButton()
            }
        }

        Window("DemoTyper Help", id: "help") {
            HelpView()
        }
        .defaultSize(width: 900, height: 620)

        MenuBarExtra {
            MenuBarContent(typer: store.typer)
                .environmentObject(store)
        } label: {
            MenuBarIcon(typer: store.typer)
        }
    }
}

struct HelpMenuButton: View {
    @Environment(\.openWindow) private var openWindow
    var body: some View {
        Button("DemoTyper Help") { openWindow(id: "help") }
            .keyboardShortcut("?", modifiers: .command)
    }
}

struct MenuBarIcon: View {
    @ObservedObject var typer: Typer
    var body: some View {
        Image(systemName: typer.isTyping ? "keyboard.fill" : "keyboard")
    }
}

struct MenuBarContent: View {
    @EnvironmentObject var store: SnippetStore
    @ObservedObject var typer: Typer
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        if typer.isTyping {
            Button("Stop Typing") { typer.cancel() }
            Divider()
        }
        if store.snippets.isEmpty {
            Text("No snippets")
        }
        ForEach(store.snippets) { snippet in
            Button {
                // Give the menu time to close so keystrokes land in the previously focused app.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    store.trigger(id: snippet.id)
                }
            } label: {
                let title = snippet.title + stepSuffix(snippet)
                if let shortcut = snippet.shortcut {
                    Text("\(title)\t\(shortcut.displayString)")
                } else {
                    Text(title)
                }
            }
        }
        if !store.nextStep.isEmpty {
            Divider()
            Button("Restart All Steps") { store.restartAllSteps() }
        }
        Divider()
        Button("Open DemoTyper…") {
            openWindow(id: "main")
            NSApp.activate(ignoringOtherApps: true)
        }
        Button("DemoTyper Help") {
            openWindow(id: "help")
            NSApp.activate(ignoringOtherApps: true)
        }
        Button("Quit") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }

    private func stepSuffix(_ snippet: Snippet) -> String {
        let count = ScriptParser.parse(snippet.text).steps.count
        guard count > 1 else { return "" }
        let next = store.nextStep[snippet.id] ?? 0
        if next >= count { return "  (done)" }
        return "  (step \(next + 1)/\(count))"
    }
}
