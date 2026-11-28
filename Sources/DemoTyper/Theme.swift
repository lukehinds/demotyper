import Carbon.HIToolbox
import SwiftUI

enum Theme {
    static let palette: [Color] = [
        Color(red: 0.36, green: 0.42, blue: 0.98), // indigo
        Color(red: 0.62, green: 0.36, blue: 0.96), // purple
        Color(red: 0.95, green: 0.36, blue: 0.56), // pink
        Color(red: 0.98, green: 0.55, blue: 0.24), // orange
        Color(red: 0.20, green: 0.74, blue: 0.56), // green
        Color(red: 0.18, green: 0.64, blue: 0.92), // blue
        Color(red: 0.92, green: 0.74, blue: 0.18), // yellow
    ]

    static let symbols = [
        "text.cursor", "terminal", "chevron.left.forwardslash.chevron.right",
        "text.bubble", "sparkles", "doc.text", "bolt",
    ]
}

extension Snippet {
    /// Stable per-snippet accent colour, derived from the UUID (not hashValue, which is randomised per launch).
    var accent: Color { Theme.palette[Int(id.uuid.0) % Theme.palette.count] }
    var symbol: String { Theme.symbols[Int(id.uuid.1) % Theme.symbols.count] }
}

/// A rounded, gradient-filled icon tile.
struct IconTile: View {
    let symbol: String
    let color: Color
    var size: CGFloat = 28

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
            .fill(LinearGradient(colors: [color.opacity(0.85), color],
                                 startPoint: .top, endPoint: .bottom))
            .overlay(
                Image(systemName: symbol)
                    .font(.system(size: size * 0.46, weight: .semibold))
                    .foregroundStyle(.white)
            )
            .frame(width: size, height: size)
            .shadow(color: color.opacity(0.35), radius: size * 0.12, y: size * 0.05)
    }
}

/// Renders a shortcut as a row of physical-looking keycaps.
struct KeycapsView: View {
    let shortcut: Shortcut
    var size: Size = .regular
    var tint: Color = .primary

    enum Size { case small, regular, large }

    var body: some View {
        HStack(spacing: size == .small ? 2 : 4) {
            ForEach(Array(shortcut.keyParts.enumerated()), id: \.offset) { _, part in
                Keycap(label: part, size: size, tint: tint)
            }
        }
    }
}

struct Keycap: View {
    let label: String
    let size: KeycapsView.Size
    var tint: Color = .primary

    private var fontSize: CGFloat { switch size { case .small: 10; case .regular: 12; case .large: 15 } }
    private var height: CGFloat { switch size { case .small: 18; case .regular: 22; case .large: 30 } }

    var body: some View {
        Text(label)
            .font(.system(size: fontSize, weight: .semibold, design: .rounded))
            .foregroundStyle(tint)
            .padding(.horizontal, height * 0.3)
            .frame(minWidth: height, minHeight: height)
            .background {
                let shape = RoundedRectangle(cornerRadius: height * 0.24, style: .continuous)
                if size == .small {
                    // Translucent so it stays legible on a highlighted (selected) sidebar row.
                    shape.fill(.quaternary)
                } else {
                    shape.fill(Color(nsColor: .controlBackgroundColor))
                        .shadow(color: .black.opacity(0.18), radius: 0, y: 1.5)
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: height * 0.24, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.12))
            )
    }
}

extension Shortcut {
    /// Individual key labels, e.g. ["⌃", "⌥", "1"].
    var keyParts: [String] {
        let flags = modifierFlags
        var parts: [String] = []
        if flags.contains(.control) { parts.append("⌃") }
        if flags.contains(.option) { parts.append("⌥") }
        if flags.contains(.shift) { parts.append("⇧") }
        if flags.contains(.command) { parts.append("⌘") }
        parts.append(KeyNames.name(for: keyCode))
        return parts
    }
}

/// A rounded card container.
struct Card<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08))
            )
    }
}

/// Plays a script back inside the app with a typewriter effect and blinking caret.
/// Text-editing keys (enter, tab, backspace) are applied; other keys and shortcuts
/// flash up as a keycap badge.
struct TypewriterPreview: View {
    let script: Script
    let charactersPerSecond: Double
    let humanize: Bool
    let onFinish: () -> Void

    @State private var buffer = ""
    @State private var caretOn = true
    @State private var badge: String?
    @State private var badgeID = 0

    var body: some View {
        ScrollView {
            (Text(buffer) + Text("▍").foregroundColor(caretOn ? .accentColor : .clear))
                .font(.system(size: 13, design: .monospaced))
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .padding(EdgeInsets(top: 10, leading: 13, bottom: 10, trailing: 13))
        }
        .overlay(alignment: .bottomTrailing) {
            if let badge {
                Text(badge)
                    .font(.system(.callout, design: .rounded).weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(.regularMaterial, in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.primary.opacity(0.1)))
                    .padding(12)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.snappy, value: badge)
        .task { await play() }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 530_000_000)
                caretOn.toggle()
            }
        }
    }

    private func play() async {
        buffer = ""
        for (index, step) in script.steps.enumerated() {
            if index > 0 {
                flash("⏸ Step \(index + 1)")
                await sleep(0.9)
            }
            var cps = charactersPerSecond
            for action in step {
                if Task.isCancelled { return }
                switch action {
                case .text(let s):
                    for ch in s {
                        if Task.isCancelled { return }
                        buffer.append(ch)
                        await sleep(Typer.delay(after: ch, charactersPerSecond: cps, humanize: humanize))
                    }
                case .key(let key):
                    for _ in 0..<key.count {
                        if Task.isCancelled { return }
                        apply(key)
                        await sleep(Typer.delay(after: "a", charactersPerSecond: cps, humanize: humanize))
                    }
                case .pause(let seconds):
                    await sleep(seconds)
                case .speed(let value):
                    cps = value
                }
            }
        }
        await sleep(1.2)
        if !Task.isCancelled { onFinish() }
    }

    private func apply(_ key: KeyPress) {
        guard key.flags.isEmpty else { flash(key.display); return }
        switch Int(key.keyCode) {
        case kVK_Return: buffer.append("\n")
        case kVK_Tab: buffer.append("\t")
        case kVK_Space: buffer.append(" ")
        case kVK_Delete: if !buffer.isEmpty { buffer.removeLast() }
        default: flash(key.display)
        }
    }

    private func flash(_ label: String) {
        badgeID += 1
        let id = badgeID
        badge = label
        Task {
            try? await Task.sleep(nanoseconds: 800_000_000)
            if badgeID == id { badge = nil }
        }
    }

    private func sleep(_ seconds: TimeInterval) async {
        try? await Task.sleep(nanoseconds: UInt64(max(seconds, 0) * 1_000_000_000))
    }
}

/// Shows a multi-step snippet's progress: done, typing, next and upcoming steps.
struct StepProgressView: View {
    @EnvironmentObject var store: SnippetStore
    @ObservedObject var typer: Typer
    let snippet: Snippet
    let script: Script

    var body: some View {
        let count = script.steps.count
        let next = store.nextStep[snippet.id] ?? 0
        let active: Int? = typer.isTyping && store.activeStep?.snippetID == snippet.id
            ? store.activeStep?.step : nil

        Card {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    Image(systemName: "list.number")
                        .font(.title3)
                        .foregroundStyle(snippet.accent)
                        .frame(width: 24)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(count) Steps").font(.headline)
                        Text(status(count: count, next: next, active: active))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Restart", systemImage: "arrow.counterclockwise") {
                        store.restartSteps(for: snippet.id)
                    }
                    .controlSize(.small)
                    .disabled(next == 0 && active == nil)
                    .help("Go back to step 1")
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(0..<count, id: \.self) { i in
                            StepChip(number: i + 1,
                                     summary: script.summary(ofStep: i),
                                     state: state(of: i, next: next, active: active),
                                     accent: snippet.accent)
                                .onTapGesture { store.setNextStep(i, for: snippet.id) }
                                .help("Click to make this the next step")
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .animation(.snappy, value: next)
        .animation(.snappy, value: active)
    }

    private func state(of i: Int, next: Int, active: Int?) -> StepChip.State {
        if i == active { return .typing }
        if i < next { return .done }
        if i == next && active == nil { return .next }
        return .upcoming
    }

    private func status(count: Int, next: Int, active: Int?) -> String {
        if let active { return "Typing step \(active + 1) of \(count)…" }
        if next >= count { return "All steps typed. Press the shortcut to start again." }
        if next == 0 { return "Press the shortcut to type step 1. Each press types the next step." }
        return "Step \(next + 1) is next."
    }
}

struct StepChip: View {
    enum State { case done, typing, next, upcoming }

    let number: Int
    let summary: String
    let state: State
    let accent: Color

    var body: some View {
        HStack(spacing: 6) {
            ZStack {
                Circle().fill(circleFill)
                if state == .done {
                    Image(systemName: "checkmark").font(.system(size: 9, weight: .bold))
                } else {
                    Text("\(number)").font(.system(size: 10, weight: .bold, design: .rounded))
                }
            }
            .foregroundStyle(state == .upcoming ? Color.secondary : Color.white)
            .frame(width: 18, height: 18)
            .symbolEffect(.pulse, isActive: state == .typing)

            Text(summary)
                .font(.system(.caption, design: .monospaced))
                .lineLimit(1)
                .foregroundStyle(state == .upcoming ? .secondary : .primary)
        }
        .padding(.leading, 5)
        .padding(.trailing, 9)
        .padding(.vertical, 4)
        .background(Capsule().fill(state == .upcoming ? Color.primary.opacity(0.05) : accent.opacity(0.14)))
        .overlay(Capsule().strokeBorder(state == .next || state == .typing ? accent : .clear, lineWidth: 1.5))
        .contentShape(Capsule())
    }

    private var circleFill: Color {
        switch state {
        case .upcoming: return Color.primary.opacity(0.1)
        default: return accent
        }
    }
}
