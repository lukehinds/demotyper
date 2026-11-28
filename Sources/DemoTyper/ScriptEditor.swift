import AppKit
import SwiftUI

/// Lets SwiftUI controls (like the Insert menu) insert text at the editor's cursor.
@MainActor
final class TextViewProxy: ObservableObject {
    weak var textView: NSTextView?

    func insert(_ string: String) {
        guard let tv = textView else { return }
        tv.window?.makeFirstResponder(tv)
        let range = tv.selectedRange()
        guard tv.shouldChangeText(in: range, replacementString: string) else { return }
        tv.textStorage?.replaceCharacters(in: range, with: string)
        tv.didChangeText()
        tv.setSelectedRange(NSRange(location: range.location + (string as NSString).length, length: 0))
    }
}

/// A plain-text code editor that highlights `{commands}`.
struct ScriptEditor: NSViewRepresentable {
    @Binding var text: String
    let proxy: TextViewProxy

    static let font = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
    static let inset = NSSize(width: 8, height: 10)

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSTextView.scrollableTextView()
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true

        let tv = scroll.documentView as! NSTextView
        tv.isRichText = false
        tv.importsGraphics = false
        tv.allowsUndo = true
        tv.drawsBackground = false
        tv.font = Self.font
        tv.textColor = .labelColor
        tv.textContainerInset = Self.inset
        // Typed text must arrive exactly as written: no smart quotes, dashes or autocorrect.
        tv.isAutomaticQuoteSubstitutionEnabled = false
        tv.isAutomaticDashSubstitutionEnabled = false
        tv.isAutomaticTextReplacementEnabled = false
        tv.isAutomaticSpellingCorrectionEnabled = false
        tv.isContinuousSpellCheckingEnabled = false
        tv.isAutomaticLinkDetectionEnabled = false
        tv.delegate = context.coordinator
        tv.string = text
        Self.highlight(tv)
        proxy.textView = tv
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        context.coordinator.parent = self
        guard let tv = scroll.documentView as? NSTextView else { return }
        proxy.textView = tv
        if tv.string != text {
            tv.string = text
            Self.highlight(tv)
        }
    }

    static func highlight(_ tv: NSTextView) {
        guard let storage = tv.textStorage else { return }
        let full = NSRange(location: 0, length: storage.length)
        let base: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: NSColor.labelColor]
        storage.beginEditing()
        storage.setAttributes(base, range: full)
        let bold = NSFont.monospacedSystemFont(ofSize: 13, weight: .semibold)
        for token in ScriptParser.tokens(in: storage.string) {
            switch token.kind {
            case .wait:
                storage.addAttributes([
                    .foregroundColor: NSColor.systemOrange,
                    .backgroundColor: NSColor.systemOrange.withAlphaComponent(0.15),
                    .font: bold,
                ], range: token.range)
            case .command:
                storage.addAttributes([
                    .foregroundColor: NSColor.systemPurple,
                    .font: bold,
                ], range: token.range)
            }
        }
        storage.endEditing()
        tv.typingAttributes = base
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: ScriptEditor
        init(_ parent: ScriptEditor) { self.parent = parent }

        func textDidChange(_ notification: Notification) {
            guard let tv = notification.object as? NSTextView else { return }
            ScriptEditor.highlight(tv)
            parent.text = tv.string
        }
    }
}

// MARK: - Insert menu & reference

struct CommandInsertMenu: View {
    let proxy: TextViewProxy

    var body: some View {
        Menu {
            Section("Steps") {
                item("Wait for Next Step", "{wait}\n")
            }
            Section("Timing") {
                item("Pause 1 Second", "{pause 1}")
                item("Pause 500 ms", "{pause 500ms}")
                item("Change Speed", "{speed 30}")
            }
            Section("Keys") {
                item("Enter", "{enter}")
                item("Tab", "{tab}")
                item("Backspace ×3", "{backspace 3}")
                item("Escape", "{esc}")
                item("Arrow Left", "{left}")
                item("Arrow Down", "{down}")
            }
            Section("Shortcuts") {
                item("Save  ⌘S", "{cmd+s}")
                item("Select All  ⌘A", "{cmd+a}")
                item("Copy  ⌘C", "{cmd+c}")
                item("Paste  ⌘V", "{cmd+v}")
                item("Undo  ⌘Z", "{cmd+z}")
                item("New Tab  ⌘T", "{cmd+t}")
            }
        } label: {
            Label("Insert", systemImage: "curlybraces")
        }
        .menuStyle(.button)
        .controlSize(.small)
        .fixedSize()
        .help("Insert a command at the cursor")
    }

    private func item(_ title: String, _ snippet: String) -> some View {
        Button("\(title)    \(snippet.trimmingCharacters(in: .newlines))") { proxy.insert(snippet) }
    }
}

struct CommandReference: View {
    @Environment(\.openWindow) private var openWindow
    private let rows: [(String, String)] = [
        ("{wait}", "End this step. The next shortcut press types the next step."),
        ("{pause 2}", "Pause for 2 seconds. Also {pause 500ms}; {pause} is 1 second."),
        ("{speed 40}", "Type the rest of this step at 40 characters per second."),
        ("{enter}  {tab}  {esc}  {space}", "Press a key."),
        ("{backspace 3}", "Press a key several times. Works with any key or shortcut."),
        ("{left} {right} {up} {down}", "Arrow keys. Also {home}, {end}, {pageup}, {pagedown}."),
        ("{delete}  {forwarddelete}", "⌫ and ⌦."),
        ("{f1} … {f12}", "Function keys."),
        ("{cmd+s}  {cmd+shift+t}", "Shortcuts: cmd, shift, opt (alt) and ctrl, joined with +."),
        ("{lbrace}  {rbrace}", "Type a literal { or }. Only needed to type a command's name as text."),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Commands").font(.headline)
            Text("Put commands in the text in curly braces. Anything in braces that isn’t a command below, like {x} in code, is typed as normal.")
                .font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 14, verticalSpacing: 8) {
                ForEach(rows, id: \.0) { row in
                    GridRow {
                        Text(row.0)
                            .font(.system(.callout, design: .monospaced).weight(.semibold))
                            .foregroundStyle(row.0 == "{wait}" ? Color.orange : Color.purple)
                        Text(row.1).font(.callout)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            HStack {
                Spacer()
                Button("More Help…") { openWindow(id: "help") }
                    .controlSize(.small)
            }
        }
        .padding(16)
        .frame(width: 520)
    }
}
