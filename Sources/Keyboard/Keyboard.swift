#if canImport(SwiftUI)
import SwiftUI
import UIKit

public struct TheKeyboardKeyEvent {
    public let key: String
    public let ctrl: Bool
    public let alt: Bool
    public let cmd: Bool
    public let shift: Bool
}

// MARK: - 1. .Keyboard Modifier (Attach to any TextField, TextEditor, or View)
public struct TheKeyboardModifier: ViewModifier {
    @Binding var text: String
    var isMultiline: Bool
    var onSpecialKey: ((TheKeyboardKeyEvent) -> Void)?
    var onReturn: (() -> Void)?
    
    @State private var isOpen = false
    @State private var cursor = 0
    @State private var blink = true
    @State private var blinkTimer: Timer?
    
    public func body(content: Content) -> some View {
        VStack(spacing: 8) {
            ZStack(alignment: .leading) {
                content
                    .opacity(isOpen ? 0 : 1)
                    .disabled(true)
                
                if isOpen {
                    Text(renderedWithCursor)
                        .font(.body)
                        .frame(
                            maxWidth: .infinity,
                            minHeight: isMultiline ? 80 : 24,
                            alignment: isMultiline ? .topLeading : .leading
                        )
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(Color(.systemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
            .contentShape(Rectangle())
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isOpen ? Color.accentColor : Color.clear, lineWidth: 2)
            )
            .onTapGesture {
                if !isOpen {
                    cursor = text.count
                    isOpen = true
                    startBlinking()
                }
            }
            
            if isOpen {
                InternalTheKeyboardPad(
                    text: $text,
                    cursor: $cursor,
                    onSpecialKey: { ev in
                        if ev.key == "SelectAll" { cursor = text.count }
                        onSpecialKey?(ev)
                    },
                    onReturn: {
                        if let onReturn {
                            onReturn()
                        } else if isMultiline {
                            let safe = max(0, min(cursor, text.count))
                            text.insert("\n", at: text.index(text.startIndex, offsetBy: safe))
                            cursor = safe + 1
                        } else {
                            closeKeyboard()
                        }
                    },
                    onDismiss: {
                        closeKeyboard()
                    }
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: isOpen)
        .onDisappear { stopBlinking() }
    }
    
    private var renderedWithCursor: AttributedString {
        let safe = max(0, min(cursor, text.count))
        let splitIdx = text.index(text.startIndex, offsetBy: safe)
        let before = String(text[..<splitIdx])
        let after = String(text[splitIdx...])
        
        var result = AttributedString(before)
        var caret = AttributedString("|")
        caret.foregroundColor = blink ? .accentColor : .clear
        caret.font = .body.bold()
        result.append(caret)
        result.append(AttributedString(after))
        return result
    }
    
    private func startBlinking() {
        stopBlinking()
        blink = true
        blinkTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in
            blink.toggle()
        }
    }
    
    private func stopBlinking() {
        blinkTimer?.invalidate()
        blinkTimer = nil
    }
    
    private func closeKeyboard() {
        stopBlinking()
        isOpen = false
    }
}

public extension View {
    /// Use it as a modifier so on click of the place to type, the keyboard will open, and when you close the keyboard, you will stop typing.
    ///
    /// Example:
    /// ```swift
    /// TextField("Type here", text: $test)
    ///     .Keyboard(text: $test, isMultiline: false)
    /// ```
    /// - Parameters:
    ///   - text: A binding to the string to edit.
    ///   - isMultiline: `true` for a TextEditor-style input, `false` for a TextField-style input.
    func Keyboard(
        text: Binding<String>,
        isMultiline: Bool = false
    ) -> some View {
        modifier(TheKeyboardModifier(
            text: text,
            isMultiline: isMultiline,
            onSpecialKey: nil,
            onReturn: nil
        ))
    }

    /// Attaches the custom keyboard with handlers for physical/special keys and the return key.
    /// - Parameters:
    ///   - text: A binding to the string to edit.
    ///   - isMultiline: `true` for a TextEditor-style input, `false` for a TextField-style input.
    ///   - onSpecialKey: Closure triggered when a special or modifier key is pressed.
    ///   - onReturn: Closure triggered when the return key is pressed.
    func Keyboard(
        text: Binding<String>,
        isMultiline: Bool = false,
        onSpecialKey: ((TheKeyboardKeyEvent) -> Void)? = nil,
        onReturn: (() -> Void)? = nil
    ) -> some View {
        modifier(TheKeyboardModifier(
            text: text,
            isMultiline: isMultiline,
            onSpecialKey: onSpecialKey,
            onReturn: onReturn
        ))
    }
}

// MARK: - 2. KeyboardType View (Drop-In TextField / TextEditor Replacement)
public struct KeyboardType: View {
    private let placeholder: String
    @Binding private var text: String
    private let isMultiline: Bool
    private let onSpecialKey: ((TheKeyboardKeyEvent) -> Void)?
    private let onReturn: (() -> Void)?
    
    /// A drop-in replacement for a `TextField` or `TextEditor`. Set `isMultiline` to `true` for multi-line input.
    ///
    /// Example:
    /// ```swift
    /// KeyboardType("Type here", text: $test, isMultiline: false)
    /// ```
    /// - Parameters:
    ///   - placeholder: The prompt text displayed when the field is empty.
    ///   - text: A binding to the string to edit.
    ///   - isMultiline: `true` if using like a `TextEditor`, or `false` if using like a `TextField`.
    public init(
        _ placeholder: String,
        text: Binding<String>,
        isMultiline: Bool = false
    ) {
        self.placeholder = placeholder
        self._text = text
        self.isMultiline = isMultiline
        self.onSpecialKey = nil
        self.onReturn = nil
    }
    
    /// A drop-in replacement for a `TextField` or `TextEditor` with handlers for special keys and return.
    /// - Parameters:
    ///   - placeholder: The prompt text displayed when the field is empty.
    ///   - text: A binding to the string to edit.
    ///   - isMultiline: `true` if using like a `TextEditor`, or `false` if using like a `TextField`.
    ///   - onSpecialKey: Closure triggered when a special or modifier key is pressed.
    ///   - onReturn: Closure triggered when the return key is pressed.
    public init(
        _ placeholder: String,
        text: Binding<String>,
        isMultiline: Bool = false,
        onSpecialKey: ((TheKeyboardKeyEvent) -> Void)? = nil,
        onReturn: (() -> Void)? = nil
    ) {
        self.placeholder = placeholder
        self._text = text
        self.isMultiline = isMultiline
        self.onSpecialKey = onSpecialKey
        self.onReturn = onReturn
    }
    
    public var body: some View {
        Group {
            if isMultiline {
                TextEditor(text: $text)
                    .frame(minHeight: 100)
            } else {
                TextField(placeholder, text: $text)
                    .textFieldStyle(.roundedBorder)
            }
        }
        .Keyboard(
            text: $text,
            isMultiline: isMultiline,
            onSpecialKey: onSpecialKey,
            onReturn: onReturn
        )
    }
}

// MARK: - Internal Physical + Mobile Keyboard Engine
private enum PadLayer: String, CaseIterable {
    case letters = "ABC"
    case numbers = "123"
    case symbols = "#+="
    case emoji = "😀"
    case function = "Fn/PC"
}

private struct InternalTheKeyboardPad: View {
    @Binding var text: String
    @Binding var cursor: Int
    var onSpecialKey: ((TheKeyboardKeyEvent) -> Void)?
    var onReturn: (() -> Void)?
    var onDismiss: (() -> Void)?
    
    @State private var layer: PadLayer = .letters
    @State private var shifted = false
    @State private var caps = false
    @State private var ctrl = false
    @State private var alt = false
    @State private var cmd = false
    @State private var insertMode = true
    @State private var lastShift: Date?
    @State private var undoStack: [String] = []
    @State private var redoStack: [String] = []
    @State private var timer: Timer?
    
    private let letters = [
        ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"],
        ["a", "s", "d", "f", "g", "h", "j", "k", "l"],
        ["z", "x", "c", "v", "b", "n", "m"]
    ]
    private let numbers = [
        ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
        ["-", "/", ":", ";", "(", ")", "$", "&", "@", "\""],
        [".", ",", "?", "!", "'"]
    ]
    private let symbols = [
        ["[", "]", "{", "}", "#", "%", "^", "*", "+", "="],
        ["_", "\\", "|", "~", "<", ">", "€", "£", "¥", "•"],
        [".", ",", "?", "!", "'"]
    ]
    private let emojis = [
        ["😀", "😂", "🥰", "😎", "🤔", "😭", "😡", "🥳", "🤯", "😴"],
        ["👍", "👎", "👏", "🙌", "🔥", "✨", "💯", "❤️", "🎉", "🚀"],
        ["✅", "❌", "⚠️", "💡", "📌", "🎮", "💻", "📱"]
    ]
    private let fKeys = ["F1", "F2", "F3", "F4", "F5", "F6", "F7", "F8", "F9", "F10", "F11", "F12"]
    
    var body: some View {
        VStack(spacing: 6) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 5) {
                    chip("Esc") { fire("Escape") }
                    chip("Tab") { typeText("\t") }
                    mod("Ctrl", on: $ctrl)
                    mod("Alt", on: $alt)
                    mod("Cmd", on: $cmd)
                    chip("Home") { cursor = 0 }
                    chip("End") { cursor = text.count }
                    chip("PgUp") { fire("PageUp") }
                    chip("PgDn") { fire("PageDown") }
                    chip(insertMode ? "Ins" : "Ovr") { insertMode.toggle(); fire("Insert") }
                    chip("Del") { delForward() }
                    chip("PrtSc") { fire("PrintScreen") }
                }
            }
            
            HStack(spacing: 5) {
                icon("arrow.uturn.backward", off: undoStack.isEmpty) { undo() }
                icon("arrow.uturn.forward", off: redoStack.isEmpty) { redo() }
                icon("doc.on.doc") { UIPasteboard.general.string = text }
                icon("doc.on.clipboard") { if let c = UIPasteboard.general.string { typeText(c) } }
                Spacer()
                holdIcon("arrow.left") { cursor = max(0, cursor - 1) }
                icon("arrow.up") { fire("ArrowUp") }
                icon("arrow.down") { fire("ArrowDown") }
                holdIcon("arrow.right") { cursor = min(text.count, cursor + 1) }
                if let onDismiss {
                    icon("keyboard.chevron.compact.down") { onDismiss() }
                }
            }
            
            if layer == .function {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 6), spacing: 5) {
                    ForEach(fKeys, id: \.self) { f in
                        Button(f) { fire(f) }
                            .font(.caption.bold())
                            .frame(maxWidth: .infinity, minHeight: 36)
                            .background(Color(.secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                            .buttonStyle(.plain)
                    }
                }
            } else {
                let grid: [[String]] = {
                    switch layer {
                    case .letters: return letters
                    case .numbers: return numbers
                    case .symbols: return symbols
                    case .emoji: return emojis
                    case .function: return []
                    }
                }()
                
                ForEach(Array(grid.enumerated()), id: \.offset) { idx, row in
                    HStack(spacing: 5) {
                        if idx == 2 && layer == .letters {
                            Button { tapShift() } label: {
                                Image(systemName: caps ? "capslock.fill" : (shifted ? "shift.fill" : "shift"))
                                    .frame(width: 40, height: 38)
                                    .background(shifted || caps ? Color.accentColor.opacity(0.3) : Color(.tertiarySystemBackground))
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                            }
                            .buttonStyle(.plain)
                        } else if idx == 2 {
                            Button(layer == .symbols ? "123" : "#+=") {
                                layer = (layer == .symbols) ? .numbers : .symbols
                            }
                            .font(.caption.bold())
                            .frame(width: 42, height: 38)
                            .background(Color(.tertiarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                            .buttonStyle(.plain)
                        }
                        
                        ForEach(row, id: \.self) { k in
                            let out = (layer == .letters && (shifted || caps)) ? k.uppercased() : k
                            Button {
                                if ctrl || alt || cmd {
                                    fire(out); ctrl = false; alt = false; cmd = false
                                } else {
                                    typeText(out)
                                    if shifted && !caps { shifted = false }
                                }
                            } label: {
                                Text(out)
                                    .font(.system(size: layer == .emoji ? 21 : 18, weight: .medium))
                                    .frame(maxWidth: .infinity, minHeight: 38)
                                    .background(Color(.secondarySystemBackground))
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                            }
                            .buttonStyle(.plain)
                        }
                        
                        if idx == 2 {
                            holdIcon("delete.left", w: 42, h: 38) { delBack() }
                        }
                    }
                }
            }
            
            HStack(spacing: 5) {
                ForEach([PadLayer.letters, .numbers, .emoji, .function], id: \.self) { target in
                    Button(target.rawValue) { layer = target }
                        .font(.caption.bold())
                        .padding(.horizontal, 8)
                        .frame(height: 38)
                        .background(layer == target ? Color.accentColor : Color(.tertiarySystemBackground))
                        .foregroundStyle(layer == target ? .white : .primary)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                        .buttonStyle(.plain)
                }
                
                Button("space") { typeText(" ") }
                    .font(.subheadline)
                    .frame(maxWidth: .infinity, minHeight: 38)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .buttonStyle(.plain)
                
                Button("return") { onReturn?() }
                    .font(.subheadline.bold())
                    .padding(.horizontal, 12)
                    .frame(height: 38)
                    .background(Color.accentColor)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(Color(.systemGray4))
        .onDisappear { timer?.invalidate() }
    }
    
    private func chip(_ t: String, act: @escaping () -> Void) -> some View {
        Button(t, action: act).font(.caption.weight(.semibold)).padding(.horizontal, 8).frame(height: 28)
            .background(Color(.secondarySystemBackground)).clipShape(RoundedRectangle(cornerRadius: 5)).buttonStyle(.plain)
    }
    
    private func mod(_ t: String, on: Binding<Bool>) -> some View {
        Button(t) { on.wrappedValue.toggle() }.font(.caption.bold()).padding(.horizontal, 8).frame(height: 28)
            .background(on.wrappedValue ? Color.accentColor : Color(.tertiarySystemBackground))
            .foregroundStyle(on.wrappedValue ? .white : .primary).clipShape(RoundedRectangle(cornerRadius: 5)).buttonStyle(.plain)
    }
    
    private func icon(_ s: String, off: Bool = false, act: @escaping () -> Void) -> some View {
        Button(action: act) {
            Image(systemName: s).font(.caption.bold()).frame(width: 28, height: 28)
                .background(Color(.tertiarySystemBackground)).clipShape(RoundedRectangle(cornerRadius: 5))
        }.buttonStyle(.plain).disabled(off).opacity(off ? 0.4 : 1)
    }
    
    private func holdIcon(_ s: String, w: CGFloat = 28, h: CGFloat = 28, act: @escaping () -> Void) -> some View {
        Image(systemName: s).font(.caption.bold()).frame(width: w, height: h)
            .background(Color(.tertiarySystemBackground)).clipShape(RoundedRectangle(cornerRadius: 6))
            .onTapGesture { act() }
            .onLongPressGesture(minimumDuration: 0.35, pressing: { p in
                timer?.invalidate()
                if p { timer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { _ in act() } }
            }, perform: {})
    }
    
    private func typeText(_ s: String) {
        undoStack.append(text); redoStack.removeAll()
        let safe = max(0, min(cursor, text.count))
        let idx = text.index(text.startIndex, offsetBy: safe)
        if !insertMode && safe < text.count {
            text.replaceSubrange(idx..<text.index(after: idx), with: s)
        } else {
            text.insert(contentsOf: s, at: idx)
        }
        cursor = safe + s.count
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
    
    private func delBack() {
        guard cursor > 0, !text.isEmpty else { return }
        undoStack.append(text); redoStack.removeAll()
        let safe = max(1, min(cursor, text.count))
        text.remove(at: text.index(text.startIndex, offsetBy: safe - 1))
        cursor = safe - 1
    }
    
    private func delForward() {
        guard cursor < text.count else { return }
        undoStack.append(text); redoStack.removeAll()
        text.remove(at: text.index(text.startIndex, offsetBy: cursor))
    }
    
    private func undo() {
        guard let p = undoStack.popLast() else { return }
        redoStack.append(text); text = p; cursor = text.count
    }
    
    private func redo() {
        guard let n = redoStack.popLast() else { return }
        undoStack.append(text); text = n; cursor = text.count
    }
    
    private func fire(_ name: String) {
        onSpecialKey?(TheKeyboardKeyEvent(key: name, ctrl: ctrl, alt: alt, cmd: cmd, shift: shifted || caps))
        ctrl = false; alt = false; cmd = false
    }
    
    private func tapShift() {
        let now = Date()
        if let last = lastShift, now.timeIntervalSince(last) < 0.35 {
            caps.toggle(); shifted = caps
        } else {
            if caps { caps = false; shifted = false } else { shifted.toggle() }
        }
        lastShift = now
    }
}
#endif
