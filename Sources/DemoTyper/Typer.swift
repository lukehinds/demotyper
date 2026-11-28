import AppKit
import ApplicationServices
import Carbon.HIToolbox

/// Types into the frontmost app by posting keyboard events. Requires Accessibility permission.
@MainActor
final class Typer: ObservableObject {
    @Published private(set) var isTyping = false
    @Published private(set) var progress: Double = 0

    private var task: Task<Void, Never>?
    private var runID = UUID()

    static var isTrusted: Bool { AXIsProcessTrusted() }

    static func requestAccess() {
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    /// Delay before the next keystroke after typing `ch`.
    nonisolated static func delay(after ch: Character, charactersPerSecond: Double, humanize: Bool) -> TimeInterval {
        var delay = 1.0 / max(charactersPerSecond, 1)
        if humanize {
            delay *= Double.random(in: 0.5...1.5)
            if ch == " " { delay *= 1.3 }
            if ".,!?;:\n".contains(ch) { delay *= 2.5 }
        }
        return delay
    }

    func run(_ actions: [TypingAction], charactersPerSecond: Double, humanize: Bool) {
        guard Typer.isTrusted else {
            Typer.requestAccess()
            return
        }
        cancel()
        let total = actions.reduce(0) { sum, action in
            switch action {
            case .text(let s): return sum + s.count
            case .key(let k): return sum + k.count
            default: return sum
            }
        }
        guard !actions.isEmpty else { return }

        let id = UUID()
        runID = id
        isTyping = true
        progress = 0
        task = Task { [weak self] in
            await Typer.waitForModifiersReleased()
            var cps = charactersPerSecond
            var done = 0
            @MainActor func tick() {
                done += 1
                if total > 0 { self?.progress = Double(done) / Double(total) }
            }

            run: for action in actions {
                switch action {
                case .text(let s):
                    for ch in s {
                        if Task.isCancelled { break run }
                        Typer.post(ch)
                        tick()
                        await Typer.sleep(Typer.delay(after: ch, charactersPerSecond: cps, humanize: humanize))
                    }
                case .key(let key):
                    for _ in 0..<key.count {
                        if Task.isCancelled { break run }
                        Typer.postKey(key.keyCode, flags: key.flags)
                        tick()
                        await Typer.sleep(Typer.delay(after: "a", charactersPerSecond: cps, humanize: humanize))
                    }
                    // Give the target app a moment to react to shortcuts like ⌘S.
                    if !key.flags.isEmpty { await Typer.sleep(0.15) }
                case .pause(let seconds):
                    await Typer.sleep(seconds)
                case .speed(let value):
                    cps = value
                }
                if Task.isCancelled { break run }
            }

            guard let self, self.runID == id else { return }
            self.isTyping = false
            self.progress = 0
        }
    }

    func cancel() {
        task?.cancel()
        task = nil
        runID = UUID()
        isTyping = false
        progress = 0
    }

    private static func sleep(_ seconds: TimeInterval) async {
        try? await Task.sleep(nanoseconds: UInt64(max(seconds, 0) * 1_000_000_000))
    }

    /// The user is likely still holding the hotkey's modifiers when it fires; typing
    /// before they let go would turn letters into ⌘-shortcuts. Wait (up to ~2s) for release.
    private static func waitForModifiersReleased() async {
        let watched: CGEventFlags = [.maskCommand, .maskAlternate, .maskControl, .maskShift]
        for _ in 0..<100 {
            let flags = CGEventSource.flagsState(.combinedSessionState)
            if flags.intersection(watched).isEmpty { break }
            await sleep(0.02)
        }
        await sleep(0.05)
    }

    private static let source = CGEventSource(stateID: .privateState)

    private static func post(_ ch: Character) {
        switch ch {
        case "\n", "\r", "\r\n":
            postKey(CGKeyCode(kVK_Return))
        case "\t":
            postKey(CGKeyCode(kVK_Tab))
        default:
            let utf16 = Array(String(ch).utf16)
            for keyDown in [true, false] {
                guard let event = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: keyDown)
                else { continue }
                event.flags = []
                event.keyboardSetUnicodeString(stringLength: utf16.count, unicodeString: utf16)
                event.post(tap: .cghidEventTap)
            }
        }
    }

    private static func postKey(_ keyCode: CGKeyCode, flags: CGEventFlags = []) {
        for keyDown in [true, false] {
            guard let event = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: keyDown)
            else { continue }
            event.flags = flags
            event.post(tap: .cghidEventTap)
        }
    }
}
