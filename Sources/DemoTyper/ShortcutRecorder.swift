import AppKit
import Carbon.HIToolbox
import SwiftUI

/// A button that, when clicked, captures the next key combination as a shortcut.
/// Esc cancels, Delete clears.
struct ShortcutRecorder: View {
    let shortcut: Shortcut?
    let onChange: (Shortcut?) -> Void
    var onRecordingChanged: (Bool) -> Void = { _ in }

    @State private var isRecording = false
    @State private var monitor: Any?
    @State private var hint: String?

    var body: some View {
        VStack(alignment: .trailing, spacing: 4) {
            HStack(spacing: 6) {
                Button(action: toggleRecording) {
                    Group {
                        if isRecording {
                            HStack(spacing: 6) {
                                Circle().fill(.red).frame(width: 7, height: 7)
                                    .symbolEffect(.pulse)
                                Text("Press keys…")
                            }
                            .foregroundStyle(Color.accentColor)
                        } else if let shortcut {
                            KeycapsView(shortcut: shortcut, size: .large)
                        } else {
                            Label("Record Shortcut", systemImage: "record.circle")
                        }
                    }
                    .font(.system(.body, design: .rounded).weight(.medium))
                    .frame(minWidth: 130, minHeight: 34)
                    .padding(.horizontal, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(isRecording ? Color.accentColor.opacity(0.12) : Color.primary.opacity(0.05))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(isRecording ? Color.accentColor : Color.primary.opacity(0.1),
                                      lineWidth: isRecording ? 1.5 : 1)
                )
                .help(shortcut == nil ? "Click to record a shortcut" : "Click to change shortcut")

                if shortcut != nil && !isRecording {
                    Button {
                        onChange(nil)
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.tertiary)
                    }
                    .buttonStyle(.borderless)
                    .help("Clear shortcut")
                }
            }
            if let hint {
                Text(hint).font(.caption2).foregroundStyle(.secondary)
            }
        }
        .animation(.snappy, value: isRecording)
        .onDisappear(perform: stopRecording)
    }

    private func toggleRecording() {
        isRecording ? stopRecording() : startRecording()
    }

    private func startRecording() {
        isRecording = true
        hint = "Esc to cancel, ⌫ to clear"
        onRecordingChanged(true)
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            handle(event)
            return nil // swallow the event while recording
        }
    }

    private func stopRecording() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        if isRecording { onRecordingChanged(false) }
        isRecording = false
        hint = nil
    }

    private func handle(_ event: NSEvent) {
        let keyCode = UInt32(event.keyCode)
        let flags = event.modifierFlags.intersection([.command, .option, .control, .shift])

        if flags.isEmpty && keyCode == UInt32(kVK_Escape) {
            stopRecording()
            return
        }
        if flags.isEmpty && (keyCode == UInt32(kVK_Delete) || keyCode == UInt32(kVK_ForwardDelete)) {
            onChange(nil)
            stopRecording()
            return
        }
        // Require ⌘, ⌥ or ⌃ (shift alone isn't enough) unless it's a function key,
        // otherwise the shortcut would hijack normal typing.
        let hasStrongModifier = !flags.intersection([.command, .option, .control]).isEmpty
        guard hasStrongModifier || KeyNames.functionKeys.contains(keyCode) else {
            hint = "Include ⌘, ⌥ or ⌃ (or use an F-key)"
            NSSound.beep()
            return
        }
        onChange(Shortcut(keyCode: keyCode, modifiers: flags.rawValue))
        stopRecording()
    }
}
