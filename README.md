this is a swift keyboard replacement for the keyboard not coming up in swift playgrounds instruction on how to use after you have imported it are below:

## How to Use

### 1. Attach `.Keyboard` to Any `TextField` or `TextEditor`

Add `.Keyboard(text:)` to any text input view. Pass `isMultiline: true` for multi-line inputs like `TextEditor`.

```swift
import SwiftUI

struct ContentView: View {
    @State private var username = ""
    @State private var notes = ""

    var body: some View {
        VStack(spacing: 16) {
            // Single-line TextField
            TextField("Enter username...", text: \$username)
                .textFieldStyle(.roundedBorder)
                .Keyboard(text: \$username)

            // Multi-line TextEditor
            TextEditor(text: $notes)
                .frame(height: 120)
                .Keyboard(text: $notes, isMultiline: true)
        }
        .padding()
    }
}
```

### 2. Use `KeyboardType` as a Drop-In Input Field

Use `KeyboardType` directly instead of wrapping an existing `TextField` or `TextEditor`:

```swift
import SwiftUI

struct QuickFormView: View {
    @State private var singleLine = ""
    @State private var multiLine = ""

    var body: some View {
        VStack(spacing: 16) {
            // Acts like a TextField
            KeyboardType("Type here...", text: \$singleLine)

            // Acts like a TextEditor
            KeyboardType("Write a paragraph...", text: \$multiLine, isMultiline: true)
        }
        .padding()
    }
}
```

### 3. Handle Physical Keys & `Return`

Use `onSpecialKey` to detect physical/PC keys (`Esc`, `F1–F12`, `Ctrl`, `Alt`, `Cmd`, `ArrowUp`, `ArrowDown`, etc.) and `onReturn` for custom submit actions:

```swift
TextField("Terminal command...", text: \$command)
    .textFieldStyle(.roundedBorder)
    .Keyboard(
        text: \$command,
        onSpecialKey: { event in
            print("Key: \(event.key) | Ctrl: \(event.ctrl) | Alt: \(event.alt) | Cmd: \(event.cmd)")
        },
        onReturn: {
            print("Submitted: \(command)")
        }
    )
```

