import AppKit
import SwiftUI

enum HelpTopic: String, CaseIterable, Identifiable {
    case gettingStarted, shortcuts, steps, commands, settings, tips, troubleshooting, data

    var id: String { rawValue }

    var title: String {
        switch self {
        case .gettingStarted: "Getting Started"
        case .shortcuts: "Keyboard Shortcuts"
        case .steps: "Steps"
        case .commands: "Commands"
        case .settings: "Speed & Rhythm"
        case .tips: "Tips for Demos"
        case .troubleshooting: "Troubleshooting"
        case .data: "Your Data"
        }
    }

    var symbol: String {
        switch self {
        case .gettingStarted: "sparkles"
        case .shortcuts: "command"
        case .steps: "list.number"
        case .commands: "curlybraces"
        case .settings: "gauge.with.dots.needle.67percent"
        case .tips: "lightbulb"
        case .troubleshooting: "wrench.and.screwdriver"
        case .data: "externaldrive"
        }
    }

    var color: Color {
        switch self {
        case .gettingStarted: Theme.palette[0]
        case .shortcuts: Theme.palette[5]
        case .steps: Theme.palette[3]
        case .commands: Theme.palette[1]
        case .settings: Theme.palette[4]
        case .tips: Theme.palette[6]
        case .troubleshooting: Theme.palette[2]
        case .data: Color.gray
        }
    }
}

struct HelpView: View {
    @State private var topic: HelpTopic? = .gettingStarted

    var body: some View {
        NavigationSplitView {
            List(HelpTopic.allCases, selection: $topic) { topic in
                Label {
                    Text(topic.title)
                } icon: {
                    IconTile(symbol: topic.symbol, color: topic.color, size: 22)
                }
                .tag(topic)
                .padding(.vertical, 2)
            }
            .navigationSplitViewColumnWidth(min: 200, ideal: 220)
        } detail: {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if let topic {
                        HStack(spacing: 12) {
                            IconTile(symbol: topic.symbol, color: topic.color, size: 40)
                            Text(topic.title)
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                        }
                        .padding(.bottom, 4)
                        content(for: topic)
                    }
                }
                .frame(maxWidth: 640, alignment: .leading)
                .padding(28)
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)
            }
            .id(topic)
        }
        .frame(minWidth: 760, minHeight: 500)
    }

    @ViewBuilder
    private func content(for topic: HelpTopic) -> some View {
        switch topic {
        case .gettingStarted: GettingStartedHelp()
        case .shortcuts: ShortcutsHelp()
        case .steps: StepsHelp()
        case .commands: CommandsHelp()
        case .settings: SettingsHelp()
        case .tips: TipsHelp()
        case .troubleshooting: TroubleshootingHelp()
        case .data: DataHelp()
        }
    }
}

// MARK: - Building blocks

private struct P: View {
    let text: LocalizedStringKey
    init(_ text: LocalizedStringKey) { self.text = text }
    var body: some View {
        Text(text)
            .font(.body)
            .lineSpacing(3)
            .fixedSize(horizontal: false, vertical: true)
    }
}

private struct Heading: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).font(.title3.weight(.semibold)).padding(.top, 6)
    }
}

private struct Bullets: View {
    let items: [LocalizedStringKey]
    var numbered = false
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(numbered ? "\(index + 1)." : "•")
                        .foregroundStyle(.secondary)
                        .frame(width: 18, alignment: .trailing)
                    Text(item)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

private struct CodeBlock: View {
    let code: String
    init(_ code: String) { self.code = code }
    var body: some View {
        Text(code)
            .font(.system(size: 13, design: .monospaced))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 8).fill(Color(nsColor: .textBackgroundColor)))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.primary.opacity(0.08)))
    }
}

private struct Callout: View {
    let symbol: String
    let color: Color
    let text: LocalizedStringKey
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: symbol).foregroundStyle(color)
            Text(text).fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 8).fill(color.opacity(0.1)))
    }
}

private struct DefinitionTable: View {
    let rows: [(String, LocalizedStringKey)]
    var monospacedKeys = true
    var body: some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 16, verticalSpacing: 10) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                GridRow {
                    Text(row.0)
                        .font(monospacedKeys ? .system(.callout, design: .monospaced).weight(.semibold) : .callout.weight(.semibold))
                        .foregroundStyle(monospacedKeys ? (row.0.hasPrefix("{wait") ? Color.orange : Color.purple) : Color.primary)
                    Text(row.1)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Divider().gridCellUnsizedAxes(.horizontal)
            }
        }
    }
}

// MARK: - Topics

private struct GettingStartedHelp: View {
    var body: some View {
        P("DemoTyper types out text for you, typewriter-style, when you press a keyboard shortcut. It's made for live demos, screen recordings and presentations, where you want the look of live typing without the typos.")
        Heading("Your first snippet")
        Bullets(items: [
            "Click **+** in the toolbar, or press **⌘N**, to create a snippet.",
            "Give it a title, then type or paste its text in the editor.",
            "Click **Record Shortcut** and press a key combination, such as **⌃⌥1**.",
            "Switch to any app, click where the text should go, and press your shortcut.",
        ], numbered: true)
        Heading("Allow DemoTyper to type")
        P("macOS only lets apps send keystrokes to other apps once you've given them **Accessibility** permission. Your shortcuts work without it, but nothing will be typed.")
        Bullets(items: [
            "Click **Grant Access…** in the sidebar, or press one of your shortcuts.",
            "In System Settings, turn on **DemoTyper** under Privacy & Security → Accessibility.",
        ], numbered: true)
        Button("Open Accessibility Settings") { HelpActions.openAccessibilitySettings() }
        Heading("The menu bar icon")
        P("DemoTyper keeps running in the menu bar when you close its window. Click the ⌨ icon to type a snippet, stop typing, restart steps or reopen the window. The icon fills in while DemoTyper is typing.")
    }
}

private struct ShortcutsHelp: View {
    var body: some View {
        P("Each snippet can have one keyboard shortcut. It works in every app, even when DemoTyper is in the background.")
        Heading("Recording a shortcut")
        Bullets(items: [
            "Click **Record Shortcut** and press the combination you want.",
            "A shortcut must include **⌘**, **⌥** or **⌃**, or be a function key (**F1**–**F20**), so it can't take over normal typing.",
            "Press **Esc** to cancel recording, or **⌫** to remove the shortcut.",
            "Click the shortcut to change it, or **×** to remove it.",
        ])
        Heading("Conflicts")
        Bullets(items: [
            "If you give a snippet a shortcut another snippet already has, it moves to the new snippet.",
            "If another app or macOS already uses the shortcut, it's shown in **red**. Choose a different one.",
        ])
        Heading("While typing")
        P("DemoTyper waits for you to let go of the modifier keys before it starts, so letters don't turn into shortcuts. Press **any** snippet shortcut while it's typing to stop.")
        Heading("In the app")
        DefinitionTable(rows: [
            ("⌘N", "New snippet"),
            ("⌫", "Delete the selected snippet (in the snippet list)"),
            ("⌘?", "Open this help"),
        ], monospacedKeys: false)
    }
}

private struct StepsHelp: View {
    var body: some View {
        P("Steps let you run a whole demo from one shortcut. Put **{wait}** between the parts of a snippet: each press of the shortcut types the next part.")
        CodeBlock("""
        git status{enter}{wait}
        git add .{enter}{wait}
        git commit -m "Add feature"{enter}
        """)
        P("This snippet has three steps. Press the shortcut once to type `git status`, talk about the output, then press it again for `git add .`, and so on. After the last step, the next press starts again from step 1.")
        Callout(symbol: "info.circle.fill", color: .blue,
                text: "A line break straight after **{wait}** is ignored, so you can put each step on its own line.")
        Heading("Following along")
        Bullets(items: [
            "The **Steps** card in the editor shows each step. Typed steps are ticked, the next one is outlined, and the one being typed pulses.",
            "Click any step to make it the next one, to repeat a step or skip ahead.",
            "Click **Restart** to go back to step 1.",
            "The snippet list and the menu bar show progress, such as **Step 2/3**. **Restart All Steps** in the menu bar resets every snippet.",
        ])
        Heading("Good to know")
        Bullets(items: [
            "Editing a snippet's text sends it back to step 1.",
            "If you stop a step part-way through, the next press moves on to the following step.",
        ])
    }
}

private struct CommandsHelp: View {
    var body: some View {
        P("Commands go in a snippet's text in curly braces. They press keys, run shortcuts, pause or change speed in the middle of typing. Commands are highlighted in the editor: **{wait}** in orange, everything else in purple.")
        P("Use the **Insert** menu above the editor to add a command at the cursor.")
        DefinitionTable(rows: [
            ("{wait}", "Ends a step. See **Steps**."),
            ("{pause 2}", "Waits 2 seconds. Also `{pause 1.5s}` and `{pause 500ms}`. `{pause}` on its own waits 1 second."),
            ("{speed 40}", "Types the rest of the current step at 40 characters per second."),
            ("{enter} {tab} {esc} {space}", "Presses a key."),
            ("{backspace} {delete}", "Both press ⌫. Use `{forwarddelete}` for ⌦."),
            ("{left} {right} {up} {down}", "Arrow keys. Also `{home}`, `{end}`, `{pageup}` and `{pagedown}`."),
            ("{f1} … {f12}", "Function keys."),
            ("{cmd+s} {cmd+shift+t}", "Keyboard shortcuts. Modifiers are `cmd`, `shift`, `opt` (or `alt`) and `ctrl`, joined with `+`."),
            ("{backspace 3} {cmd+z 2}", "A number after any key or shortcut repeats it."),
            ("{lbrace} {rbrace}", "Types a literal `{` or `}`."),
        ])
        Heading("Braces in code")
        P("Only the exact commands above are recognised. Anything else in braces is typed as written, so code is safe:")
        CodeBlock("const {x} = obj;\nfunction f() { return 1; }\nHello, {{name}}!")
        P("You only need `{lbrace}` and `{rbrace}` to type a command's own name as text. For example, `{lbrace}enter{rbrace}` types `{enter}`. Commands aren't case-sensitive.")
        Heading("Previewing")
        P("**Preview** plays commands too. Enter, Tab and Backspace change the preview text, while other keys and shortcuts flash up as a badge in the corner.")
    }
}

private struct SettingsHelp: View {
    var body: some View {
        P("Typing settings are at the bottom of the main window's sidebar and apply to every snippet.")
        DefinitionTable(rows: [
            ("Speed", "How fast DemoTyper types, from 3 to 60 characters per second. The editor header shows roughly how long the current snippet takes at this speed."),
            ("Human-like rhythm", "Varies the gap between keystrokes and pauses briefly after punctuation and line breaks, like a real typist. Turn it off for a perfectly steady pace."),
        ], monospacedKeys: false)
        P("To change speed partway through one snippet, use the `{speed}` command. See **Commands**.")
    }
}

private struct TipsHelp: View {
    var body: some View {
        Bullets(items: [
            "**Rehearse with Preview.** It uses your speed and rhythm settings, so you can check the pacing without typing into another app.",
            "**One demo, one shortcut.** Put a whole demo in one snippet with `{wait}` between steps.",
            "**Let the audience read.** Put `{pause 1}` before `{enter}` on terminal commands, so people can read a command before it runs.",
            "**Stage a typo.** Type a deliberate mistake, then fix it with `{backspace 3}`. It makes typing look live.",
            "**Choose free shortcuts.** Pick ones the app you're demoing doesn't use. `⌃⌥` combinations and high function keys (F13–F19) are usually free.",
            "**Watch for auto-indent.** DemoTyper types exactly what you wrote, so an editor's auto-indent and auto-closing brackets still apply. Remove leading indentation from code snippets, or turn auto-indent off in the editor you're demoing.",
        ])
    }
}

private struct TroubleshootingHelp: View {
    var body: some View {
        Heading("Nothing is typed when I press the shortcut")
        P("Check that DemoTyper has Accessibility permission. If you've rebuilt or reinstalled the app, macOS may still list it as allowed while ignoring it. Turn DemoTyper off and on again in the list, or remove it with **−** and add it back.")
        Button("Open Accessibility Settings") { HelpActions.openAccessibilitySettings() }
        Heading("My shortcut is shown in red")
        P("Another app or macOS already uses that shortcut. Choose a different combination.")
        Heading("Text doesn't appear in a particular app")
        P("Some places reject simulated keystrokes:")
        Bullets(items: [
            "password fields and other secure text fields",
            "Terminal or iTerm2 with **Secure Keyboard Entry** turned on (in the app's menu)",
            "some games, virtual machines and remote-desktop apps",
        ])
        Heading("Letters are typed as shortcuts")
        P("DemoTyper waits up to two seconds for you to let go of ⌘, ⌥, ⌃ and ⇧. Release the shortcut promptly after pressing it.")
        Heading("A shortcut command doesn't work")
        P("Some system shortcuts, such as ⌘Tab for switching apps, ignore simulated key presses. Shortcuts handled by the app in front, like ⌘S or ⌘T, work normally.")
        Heading("Braces were typed instead of a command")
        P("Check the command's spelling. Misspelled commands aren't highlighted in the editor and are typed as written.")
    }
}

private struct DataHelp: View {
    var body: some View {
        P("Everything stays on your Mac. DemoTyper has no accounts and doesn't connect to the internet.")
        DefinitionTable(rows: [
            ("Snippets", "Saved automatically as you edit, in `~/Library/Application Support/DemoTyper/snippets.json`. It's plain JSON, so you can back it up or copy it to another Mac. Quit DemoTyper before editing it by hand."),
            ("Settings", "Speed and rhythm are stored in DemoTyper's preferences."),
        ], monospacedKeys: false)
        Button("Show Snippets in Finder") { HelpActions.revealSnippetsFile() }
    }
}

enum HelpActions {
    static func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    static func revealSnippetsFile() {
        let file = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("DemoTyper/snippets.json")
        NSWorkspace.shared.activateFileViewerSelecting([file])
    }
}
