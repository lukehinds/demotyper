import AppKit
import Carbon.HIToolbox

/// A single key press (optionally with modifiers), repeated `count` times.
struct KeyPress: Equatable {
    var keyCode: CGKeyCode
    var flags: CGEventFlags
    var count: Int
    /// Human-readable label, e.g. "⌘S" or "↩".
    var display: String
}

enum TypingAction: Equatable {
    case text(String)
    case key(KeyPress)
    case pause(TimeInterval)
    case speed(Double)
}

/// A parsed snippet: one or more steps, separated by `{wait}`.
struct Script: Equatable {
    var steps: [[TypingAction]]

    var typedCharacterCount: Int {
        steps.joined().reduce(0) { total, action in
            if case .text(let s) = action { return total + s.count }
            return total
        }
    }

    func estimatedDuration(charactersPerSecond: Double) -> TimeInterval {
        var total = 0.0
        for step in steps {
            var cps = max(charactersPerSecond, 1)
            for action in step {
                switch action {
                case .text(let s): total += Double(s.count) / cps
                case .key(let k): total += Double(k.count) / cps + (k.flags.isEmpty ? 0 : 0.15)
                case .pause(let t): total += t
                case .speed(let v): cps = v
                }
            }
        }
        return total
    }

    /// A short preview of what a step types, for labels.
    func summary(ofStep index: Int, maxLength: Int = 24) -> String {
        guard steps.indices.contains(index) else { return "" }
        var out = ""
        for action in steps[index] {
            switch action {
            case .text(let s): out += s
            case .key(let k): out += k.display
            default: break
            }
            if out.count > maxLength * 2 { break }
        }
        let flat = out.replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "\t", with: " ")
            .trimmingCharacters(in: .whitespaces)
        if flat.isEmpty { return "…" }
        return flat.count > maxLength ? String(flat.prefix(maxLength)) + "…" : flat
    }
}

/// Parses `{command}` tokens in snippet text.
///
/// Only exact, known commands are interpreted; anything else in braces (such as
/// `{x}` or `{{name}}` in code) is typed literally.
enum ScriptParser {
    enum TokenKind { case wait, command }
    struct Token {
        let range: NSRange
        let kind: TokenKind
    }

    private enum Command {
        case wait
        case actions([TypingAction])
    }

    private static let regex = try! NSRegularExpression(pattern: "\\{([^{}\\n]{1,40})\\}")

    /// Ranges of recognised commands, for syntax highlighting.
    static func tokens(in text: String) -> [Token] {
        let ns = text as NSString
        return regex.matches(in: text, range: NSRange(location: 0, length: ns.length)).compactMap { match in
            guard let command = command(ns.substring(with: match.range(at: 1))) else { return nil }
            if case .wait = command { return Token(range: match.range, kind: .wait) }
            return Token(range: match.range, kind: .command)
        }
    }

    static func parse(_ text: String) -> Script {
        let ns = text as NSString
        var steps: [[TypingAction]] = []
        var current: [TypingAction] = []
        var cursor = 0
        var swallowNewline = false

        func appendText(_ string: String) {
            var s = string
            // A newline directly after {wait} is just formatting, not something to type.
            if swallowNewline, let first = s.first, first.isNewline { s.removeFirst() }
            swallowNewline = false
            guard !s.isEmpty else { return }
            if case .text(let previous)? = current.last {
                current[current.count - 1] = .text(previous + s)
            } else {
                current.append(.text(s))
            }
        }

        for match in regex.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
            guard let command = command(ns.substring(with: match.range(at: 1))) else { continue }
            appendText(ns.substring(with: NSRange(location: cursor, length: match.range.location - cursor)))
            cursor = match.range.location + match.range.length
            switch command {
            case .wait:
                steps.append(current)
                current = []
                swallowNewline = true
            case .actions(let actions):
                for action in actions {
                    if case .text(let s) = action { appendText(s) } else { current.append(action) }
                }
            }
        }
        appendText(ns.substring(from: cursor))
        steps.append(current)
        return Script(steps: steps.filter { !$0.isEmpty })
    }

    // MARK: - Commands

    private static func command(_ raw: String) -> Command? {
        let s = raw.trimmingCharacters(in: .whitespaces).lowercased()
        var parts = s.split(separator: " ").map(String.init)
        guard let head = parts.first else { return nil }

        switch head {
        case "wait", "step":
            return parts.count == 1 ? .wait : nil
        case "lbrace":
            return parts.count == 1 ? .actions([.text("{")]) : nil
        case "rbrace":
            return parts.count == 1 ? .actions([.text("}")]) : nil
        case "pause":
            if parts.count == 1 { return .actions([.pause(1)]) }
            guard parts.count == 2, let seconds = duration(parts[1]) else { return nil }
            return .actions([.pause(min(max(seconds, 0), 60))])
        case "speed":
            guard parts.count == 2, let v = Double(parts[1]), v > 0 else { return nil }
            return .actions([.speed(min(v, 200))])
        default:
            var count = 1
            if parts.count == 2, let n = Int(parts[1]), (1...500).contains(n) {
                count = n
                parts.removeLast()
            }
            guard parts.count == 1, let key = keyPress(parts[0], count: count) else { return nil }
            return .actions([.key(key)])
        }
    }

    private static func duration(_ s: String) -> TimeInterval? {
        if s.hasSuffix("ms"), let v = Double(s.dropLast(2)) { return v / 1000 }
        if s.hasSuffix("s"), let v = Double(s.dropLast()) { return v }
        return Double(s)
    }

    private static let modifiers: [String: CGEventFlags] = [
        "cmd": .maskCommand, "command": .maskCommand,
        "shift": .maskShift,
        "opt": .maskAlternate, "option": .maskAlternate, "alt": .maskAlternate,
        "ctrl": .maskControl, "control": .maskControl,
    ]

    private static let namedKeys: [String: (Int, String)] = [
        "enter": (kVK_Return, "↩"), "return": (kVK_Return, "↩"),
        "tab": (kVK_Tab, "⇥"), "space": (kVK_Space, "Space"),
        "backspace": (kVK_Delete, "⌫"), "delete": (kVK_Delete, "⌫"),
        "forwarddelete": (kVK_ForwardDelete, "⌦"),
        "esc": (kVK_Escape, "⎋"), "escape": (kVK_Escape, "⎋"),
        "left": (kVK_LeftArrow, "←"), "right": (kVK_RightArrow, "→"),
        "up": (kVK_UpArrow, "↑"), "down": (kVK_DownArrow, "↓"),
        "home": (kVK_Home, "↖"), "end": (kVK_End, "↘"),
        "pageup": (kVK_PageUp, "⇞"), "pagedown": (kVK_PageDown, "⇟"),
        "f1": (kVK_F1, "F1"), "f2": (kVK_F2, "F2"), "f3": (kVK_F3, "F3"), "f4": (kVK_F4, "F4"),
        "f5": (kVK_F5, "F5"), "f6": (kVK_F6, "F6"), "f7": (kVK_F7, "F7"), "f8": (kVK_F8, "F8"),
        "f9": (kVK_F9, "F9"), "f10": (kVK_F10, "F10"), "f11": (kVK_F11, "F11"), "f12": (kVK_F12, "F12"),
    ]

    private static func keyPress(_ s: String, count: Int) -> KeyPress? {
        let parts = s.split(separator: "+", omittingEmptySubsequences: false).map(String.init)
        guard let keyName = parts.last, !keyName.isEmpty else { return nil }
        var flags: CGEventFlags = []
        for name in parts.dropLast() {
            guard let flag = modifiers[name] else { return nil }
            flags.insert(flag)
        }
        var display = ""
        if flags.contains(.maskControl) { display += "⌃" }
        if flags.contains(.maskAlternate) { display += "⌥" }
        if flags.contains(.maskShift) { display += "⇧" }
        if flags.contains(.maskCommand) { display += "⌘" }

        if let (code, label) = namedKeys[keyName] {
            return KeyPress(keyCode: CGKeyCode(code), flags: flags, count: count, display: display + label)
        }
        // A bare single character needs a modifier, so `{x}` in code stays literal.
        guard keyName.count == 1, !flags.isEmpty,
              let code = KeyNames.keyCode(for: Character(keyName))
        else { return nil }
        return KeyPress(keyCode: CGKeyCode(code), flags: flags, count: count, display: display + keyName.uppercased())
    }
}
