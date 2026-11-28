# DemoTyper

A native macOS app that types out text for you, typewriter-style, at the press of a keyboard shortcut.

Write your text once, give it a shortcut, and press that shortcut in any app (an editor, a terminal, a browser, a slide deck) to have it typed out character by character, as if you were typing it live. It's built for live demos, screen recordings and presentations, where you want the look of typing without the typos.

![DemoTyper showing a snippet with highlighted {pause} and {enter} commands](images/screencapture-one.png)

## Features

- **Multiple snippets**: create as many chunks of text as you like, each with its own title.
- **Global shortcuts**: assign a shortcut such as `⌃⌥1` or `F5` to any snippet. It works in every app, even when DemoTyper is in the background.
- **Typewriter typing**: text is typed one character at a time. Newlines and tabs are sent as real Return and Tab key presses, so editors auto-indent and terminals run commands just as they would if you typed them.
- **Demo scripts**: split a snippet into steps with `{wait}`. Each press of the shortcut types the next step, so a whole demo runs from one key.
- **Inline commands**: press keys (`{enter}`, `{backspace 3}`), run shortcuts (`{cmd+s}`), pause (`{pause 2}`) or change speed (`{speed 40}`) in the middle of the text. Commands are highlighted in the editor.
- **Adjustable speed**: from 3 to 60 characters per second.
- **Human-like rhythm**: optional random variation, with short pauses after punctuation and line breaks.
- **Live preview**: watch a snippet play back inside the app to check the pacing before you go live.
- **Stop at any time**: press any snippet shortcut while typing, or use the stop button in the window or the menu bar.
- **Menu bar access**: trigger snippets from the ⌨ menu bar icon. The app keeps running when its window is closed.
- **Saves automatically**: snippets are saved as you edit.
- **Built-in help**: full documentation under **Help → DemoTyper Help** (`⌘?`), also available from the menu bar icon.

## Requirements

- macOS 14 (Sonoma) or later
- To build it: Xcode 16 or later, or the Xcode Command Line Tools with Swift 6 (`xcode-select --install`)

## Installation

### Build and install

```bash
git clone <repo-url> demotyper
cd demotyper
make install
```

This builds `DemoTyper.app`, copies it to `/Applications` and launches it.

To install somewhere else, such as your user Applications folder:

```bash
make install INSTALL_DIR=~/Applications
```

### Other make targets

| Command | What it does |
| --- | --- |
| `make` / `make build` | Build `build/DemoTyper.app` without installing it |
| `make run` | Build and launch from the `build` folder |
| `make install` | Build, copy to `/Applications` and launch |
| `make uninstall` | Remove the installed app (your snippets are kept) |
| `make reset-permissions` | Clear DemoTyper's Accessibility permission (see [Troubleshooting](#troubleshooting)) |
| `make clean` | Delete build output |

### Code signing

`build-app.sh` signs the app with, in order of preference:

1. the identity in the `SIGN_IDENTITY` environment variable, if set
2. the first **Apple Development** certificate in your keychain
3. an ad-hoc signature (`-`)

```bash
SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" make install
```

A real certificate is recommended. macOS ties the Accessibility permission to the app's signature, and an ad-hoc signature changes on every build, so with ad-hoc signing you'll have to grant permission again after each rebuild.

## First launch: grant Accessibility access

DemoTyper types by sending keyboard events to the frontmost app, which macOS only allows for apps with **Accessibility** permission. The shortcuts themselves work without it.

1. Launch DemoTyper. An orange **Accessibility access needed** notice appears in the sidebar.
2. Click **Grant Access…**, or just press one of your shortcuts.
3. In **System Settings → Privacy & Security → Accessibility**, turn on **DemoTyper**.

The notice disappears within a couple of seconds of granting access. You don't need to restart the app.

## Usage

1. **Create a snippet**: click **+** in the toolbar or press `⌘N`.
2. **Name it and add text**: edit the title at the top and type or paste the text below it.
3. **Assign a shortcut**: click **Record Shortcut** and press the key combination you want.
   - It must include `⌘`, `⌥` or `⌃`, or be a function key (`F1`–`F20`), so it can't take over normal typing.
   - Press `Esc` to cancel, or `⌫` to clear the shortcut.
   - If another snippet already has that shortcut, it moves to this one.
   - If another app already owns the shortcut, it's shown in red. Pick a different one.
4. **Use it**: switch to any app, put the cursor where you want the text, and press the shortcut.
   - DemoTyper waits for you to let go of the modifier keys before typing, so letters don't turn into shortcuts.
   - Press any snippet shortcut while it's typing to stop part-way through.

### Steps: running a demo from one shortcut

Put `{wait}` between parts of a snippet to split it into steps. The first press of the shortcut types step 1, the next press types step 2, and so on. After the last step, the next press starts again from step 1.

```
git status{enter}{wait}
git add .{enter}{wait}
git commit -m "Add feature"{enter}
```

This gives three steps, so you can talk between commands and carry on with the same key.

- A line break straight after `{wait}` is ignored, so you can put each step on its own line as above.
- When a snippet has more than one step, the editor shows a **Steps** card. Steps already typed are ticked and the next one is outlined.
  - Click any step to make it the next one, for example to repeat a step or skip ahead.
  - Click **Restart** to go back to step 1.
- The snippet list and the menu bar show each snippet's progress, such as "Step 2/3". **Restart All Steps** in the menu bar resets every snippet.
- Editing a snippet's text resets its progress to step 1.
- If you stop a step part-way through, the next press moves on to the following step.

### Commands

Commands go in the text in curly braces and are highlighted in the editor. Use the **Insert** menu above the text to add one at the cursor, or click **?** for a quick reference.

| Command | What it does |
| --- | --- |
| `{wait}` | Ends a step (see above) |
| `{pause 2}` | Waits 2 seconds. Also `{pause 1.5s}` and `{pause 500ms}`; `{pause}` on its own is 1 second |
| `{speed 40}` | Types the rest of the current step at 40 characters per second |
| `{enter}` `{tab}` `{esc}` `{space}` | Presses a key |
| `{backspace}` or `{delete}` | Presses ⌫. Use `{forwarddelete}` for ⌦ |
| `{left}` `{right}` `{up}` `{down}` | Arrow keys. Also `{home}`, `{end}`, `{pageup}` and `{pagedown}` |
| `{f1}` … `{f12}` | Function keys |
| `{cmd+s}` `{cmd+shift+t}` `{ctrl+c}` `{opt+left}` | Keyboard shortcuts. Modifiers are `cmd`, `shift`, `opt` (or `alt`) and `ctrl`, joined with `+` |
| `{backspace 3}` `{cmd+z 2}` | Adding a number repeats any key or shortcut |
| `{lbrace}` `{rbrace}` | Types a literal `{` or `}` |

Commands aren't case-sensitive. Only the exact commands above are recognised; anything else in braces is typed as normal. So code such as `const {x} = obj`, `function() { return 1; }` or `{{name}}` is safe. You only need `{lbrace}` and `{rbrace}` to type a command's name as text, for example `{lbrace}enter{rbrace}` to type `{enter}`.

The **Preview** button plays commands too. Enter, Tab and Backspace change the preview text, while other keys and shortcuts flash up as a badge in the corner.

### Settings

At the bottom of the sidebar:

- **Speed**: characters per second. The editor header shows roughly how long the current snippet will take at this speed.
- **Human-like rhythm**: varies the delay between keystrokes and pauses briefly after punctuation and line breaks. Turn it off for a perfectly steady pace.

### Deleting snippets

Use the red **Delete** button in the editor, the trash icon in the toolbar, the `Delete` key in the snippet list, or right-click a snippet. You'll be asked to confirm.

### Tips for demos

- Choose shortcuts that the app you're demoing doesn't use. `⌃⌥` combinations and high function keys (`F13`–`F19`) are usually free.
- Use **Preview** to rehearse the pacing.
- Turn a whole demo into one snippet with `{wait}` between steps, and give it one easy shortcut.
- Use `{pause 1}` before `{enter}` on terminal commands, so the audience can read a command before it runs.
- Use `{backspace}` to stage a deliberate "typo and fix".
- Text is typed with the formatting you'd get from typing it, so an editor's auto-indent or auto-closing brackets will apply. Remove the leading indentation from code snippets, or turn off auto-indent in the target editor.

## Troubleshooting

**Nothing is typed when I press the shortcut.**
Check that DemoTyper has Accessibility permission (see above). If you've rebuilt the app, macOS may still list it as allowed while ignoring the new build. Run `make reset-permissions`, then grant access again.

**The shortcut shows in red.**
Another app or a system shortcut is already using it. Choose a different combination.

**Typing doesn't appear in a particular app.**
Some places reject simulated keystrokes:

- password fields and other secure text fields
- Terminal or iTerm2 with **Secure Keyboard Entry** turned on (in the app's menu)
- some games, virtual machines and remote-desktop apps

**Letters are typed as shortcuts (for example, text gets selected or windows close).**
DemoTyper waits up to two seconds for you to let go of the modifier keys. Release the shortcut promptly after pressing it.

## Uninstalling

```bash
make uninstall
```

To also remove your snippets, settings and the Accessibility permission:

```bash
rm -rf ~/Library/Application\ Support/DemoTyper
defaults delete dev.demotyper.DemoTyper
tccutil reset Accessibility dev.demotyper.DemoTyper
```

## Where your data lives

| What | Where |
| --- | --- |
| Snippets | `~/Library/Application Support/DemoTyper/snippets.json` |
| Speed and rhythm settings | `defaults read dev.demotyper.DemoTyper` |

`snippets.json` is plain JSON, so you can back it up, keep it under version control or copy it to another Mac. Quit DemoTyper before editing it by hand.

## How it works

| File | Purpose |
| --- | --- |
| `Sources/DemoTyper/HotKeyManager.swift` | Registers global shortcuts with Carbon's `RegisterEventHotKey`, which needs no special permission |
| `Sources/DemoTyper/Script.swift` | Parses `{commands}` and `{wait}` steps into a list of typing actions |
| `Sources/DemoTyper/Typer.swift` | Carries out typing actions by posting `CGEvent` keyboard events. Text is sent as Unicode, so any character works on any keyboard layout |
| `Sources/DemoTyper/ScriptEditor.swift` | The text editor with command highlighting, the Insert menu and the command reference |
| `Sources/DemoTyper/SnippetStore.swift` | Holds the snippets and settings, saves them and keeps the shortcuts registered |
| `Sources/DemoTyper/ShortcutRecorder.swift` | The control for recording a shortcut |
| `Sources/DemoTyper/ContentView.swift` | The main window: snippet list, editor and settings |
| `Sources/DemoTyper/Theme.swift` | Shared styling (colours, keycaps, cards), the typewriter preview and the Steps card |
| `Sources/DemoTyper/HelpView.swift` | The in-app Help window |
| `Sources/DemoTyper/DemoTyperApp.swift` | The app entry point and menu bar item |
| `scripts/make-icon.swift` | Draws the app icon; `build-app.sh` runs it at build time |

The project is a Swift package. `build-app.sh` compiles it with `swift build` and wraps the result in an `.app` bundle. To work on it in Xcode, open `Package.swift`.
