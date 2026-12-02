import SwiftUI

private let ink = Color(red: 0.13, green: 0.19, blue: 0.27)
private let muted = Color(red: 0.43, green: 0.50, blue: 0.58)
private let accent = Color(red: 0.17, green: 0.49, blue: 0.85)
private let selectionAccent = Color(red: 0.56, green: 0.29, blue: 0.79)
private let paper = Color(red: 0.975, green: 0.98, blue: 0.99)

struct ContentView: View {
    @State private var mode: ScaleMode = .major
    @State private var tonality = Tonality.parse("C", mode: .major)!
    @State private var showSelector = true
    @State private var showOutOfScaleNotes = true
    @State private var pressedMidi: Int?
    @State private var highlightedMidi: Int?
    @State private var highlightOpacity = 0.0
    @State private var highlightGeneration = 0
    @State private var pianoAudio = PianoAudioEngine()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        VStack(spacing: 0) {
            header
            HStack(spacing: 20) {
                selectorPanel.frame(width: 264)
                VStack(alignment: .leading, spacing: 16) {
                    staffPanel
                    keyboardPanel
                    footer
                }
            }
            .padding(22)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(paper)
        .foregroundStyle(ink)
        .onChange(of: mode) { _, next in tonality = Tonality(tonic: tonality.tonic, mode: next) }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { releaseAllKeys() }
        }
        .onDisappear { releaseAllKeys() }
    }

    private var header: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 13).fill(accent).frame(width: 42, height: 42)
                Image(systemName: "pianokeys").font(.system(size: 20, weight: .medium)).foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("Keyscape").font(.system(size: 21, weight: .bold, design: .rounded))
                Text("钢琴调性速查").font(.system(size: 12)).foregroundStyle(muted)
            }
            Spacer()
            HStack(spacing: 8) {
                Circle().fill(Color(red: 0.32, green: 0.73, blue: 0.55)).frame(width: 7, height: 7)
                Text("离线可用").font(.system(size: 12, weight: .medium)).foregroundStyle(muted)
            }
        }
        .padding(.horizontal, 26).padding(.vertical, 15)
        .background(.white)
        .overlay(alignment: .bottom) { Rectangle().fill(ink.opacity(0.07)).frame(height: 1) }
    }

    private var selectorPanel: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Text("选择调性").font(.system(size: 16, weight: .bold))
                Spacer()
                Button { showSelector.toggle() } label: {
                    Image(systemName: showSelector ? "circle.grid.3x3.fill" : "circle.lefthalf.filled")
                        .foregroundStyle(accent)
                }.buttonStyle(.plain).help("切换调性列表与圆圈五度图")
            }
            Picker("调式", selection: $mode) {
                ForEach(ScaleMode.allCases) { item in Text(item.rawValue).tag(item) }
            }.pickerStyle(.segmented)

            HStack(spacing: 7) {
                Text(tonality.title).font(.system(size: 23, weight: .bold, design: .rounded))
                Text(signatureText(tonality.keySignature))
                    .font(.system(size: 16, weight: .semibold, design: .serif)).foregroundStyle(accent)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 13).padding(.vertical, 11)
            .background(accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))

            if showSelector { keyList } else { fifthsWheel }
            Spacer(minLength: 0)
            VStack(alignment: .leading, spacing: 7) {
                Text("音阶音").font(.system(size: 11, weight: .semibold)).foregroundStyle(muted)
                HStack(spacing: 5) {
                    ForEach(Array(tonality.scaleNotes.enumerated()), id: \.offset) { index, note in
                        Text(note.label).font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(index == 0 ? .white : accent)
                            .frame(maxWidth: .infinity).padding(.vertical, 7)
                            .background(index == 0 ? accent : accent.opacity(0.09), in: RoundedRectangle(cornerRadius: 7))
                    }
                }
            }
            Text("含同音异名的常用调性拼写").font(.system(size: 10)).foregroundStyle(muted.opacity(0.8))
        }
        .padding(16)
        .background(.white, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(ink.opacity(0.07), lineWidth: 1))
    }

    private var keyList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                keyGroup(title: "降号调", keys: Tonality.all(mode: mode).filter { $0.keySignature < 0 })
                keyGroup(title: "无升降号", keys: Tonality.all(mode: mode).filter { $0.keySignature == 0 })
                keyGroup(title: "升号调", keys: Tonality.all(mode: mode).filter { $0.keySignature > 0 })
            }
            .padding(.vertical, 2)
        }
    }

    private func keyGroup(title: String, keys: [Tonality]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 10, weight: .semibold)).foregroundStyle(muted).padding(.leading, 2)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                ForEach(keys) { key in
                    Button { tonality = key } label: {
                        HStack(spacing: 4) {
                            Text(key.tonic.label).font(.system(size: 13, weight: .semibold, design: .rounded))
                            Spacer(minLength: 0)
                            Text(signatureText(key.keySignature)).font(.system(size: 10, design: .serif)).foregroundStyle(muted)
                        }
                        .padding(.horizontal, 9).frame(height: 34)
                        .background(key == tonality ? accent : paper, in: RoundedRectangle(cornerRadius: 8))
                        .foregroundStyle(key == tonality ? .white : ink)
                    }.buttonStyle(.plain)
                }
            }
        }
    }

    private var fifthsWheel: some View {
        VStack(spacing: 10) {
            Text("外圈大调 · 内圈小调").font(.system(size: 10)).foregroundStyle(muted)
            ZStack {
                Circle().fill(paper).overlay(Circle().stroke(ink.opacity(0.08), lineWidth: 1))
                Circle().stroke(ink.opacity(0.07), lineWidth: 1).padding(38)
                ForEach(0..<12, id: \.self) { index in
                    let pc = (index * 7) % 12
                    let angle = Double(index) * .pi / 6 - .pi / 2
                    let major = Tonality.wheelTonic(pitchClass: pc, mode: .major)
                    let minor = Tonality.wheelTonic(pitchClass: Tonality.normalized(pc - 3), mode: .minor)
                    Button { tonality = major } label: {
                        Text(major.tonic.label)
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundStyle(tonality.tonicPC == major.tonicPC && tonality.mode == .major ? .white : ink)
                            .frame(width: 34, height: 34)
                            .background(tonality.tonicPC == major.tonicPC && tonality.mode == .major ? accent : .white,
                                        in: Circle())
                    }
                    .buttonStyle(.plain)
                    .offset(x: cos(angle) * 83, y: sin(angle) * 83)
                    Button { tonality = minor } label: {
                        Text(minor.tonic.label)
                            .font(.system(size: 9, weight: .semibold, design: .rounded))
                            .foregroundStyle(tonality.tonicPC == minor.tonicPC && tonality.mode == .minor ? .white : muted)
                            .frame(width: 30, height: 30)
                            .background(tonality.tonicPC == minor.tonicPC && tonality.mode == .minor ? accent : .white,
                                        in: Circle())
                    }
                    .buttonStyle(.plain)
                    .offset(x: cos(angle) * 53, y: sin(angle) * 53)
                }
                Text("五度圈").font(.system(size: 10, weight: .medium)).foregroundStyle(muted)
            }
            .frame(width: 214, height: 214)
            .frame(maxWidth: .infinity)
            Text("选择列表可选同音异名拼写").font(.system(size: 10)).foregroundStyle(muted)
        }
        .padding(.top, 4)
    }

    private var staffPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("大谱表 · C2–B5").font(.system(size: 15, weight: .bold))
                    Text("点击琴键试听 · 谱面同步定位音符")
                        .font(.system(size: 11)).foregroundStyle(muted)
                }
                Spacer()
                HStack(spacing: 13) {
                    Toggle("显示调外音", isOn: $showOutOfScaleNotes)
                        .toggleStyle(.switch)
                        .controlSize(.mini)
                        .font(.system(size: 10, weight: .medium))
                        .help("关闭后隐藏谱面上的调外音，并淡化键盘上的对应琴键")
                    legend(color: accent, text: "调内音")
                    legend(color: Color(red: 0.92, green: 0.61, blue: 0.23), text: "主音")
                }
            }
            GeometryReader { proxy in
                StaffDrawing(tonality: tonality, showOutOfScaleNotes: showOutOfScaleNotes,
                             highlightedMidi: highlightedMidi, highlightOpacity: highlightOpacity)
                    .frame(width: proxy.size.width, height: proxy.size.height)
            }
            .frame(height: 220)
            .padding(.horizontal, 5)
        }
        .padding(16)
        .background(.white, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(ink.opacity(0.07), lineWidth: 1))
    }

    private func legend(color: Color, text: String) -> some View {
        HStack(spacing: 5) { Circle().fill(color).frame(width: 7, height: 7); Text(text).font(.system(size: 10)).foregroundStyle(muted) }
    }

    private var keyboardPanel: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("钢琴键盘").font(.system(size: 15, weight: .bold))
                    Text("4个八度 · C2–B5").font(.system(size: 11)).foregroundStyle(muted)
                }
                Spacer()
                HStack(spacing: 10) {
                    legend(color: accent, text: "调内")
                    legend(color: Color(red: 0.92, green: 0.61, blue: 0.23), text: "主音")
                }
            }
            PianoKeyboard(
                tonality: tonality,
                showOutOfScaleNotes: showOutOfScaleNotes,
                pressedMidi: $pressedMidi,
                onNoteOn: beginNote,
                onNoteOff: endNote
            ).frame(height: 146)
        }
        .padding(16)
        .background(.white, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(ink.opacity(0.07), lineWidth: 1))
    }

    private var footer: some View {
        HStack(spacing: 6) {
            Image(systemName: "info.circle").font(.system(size: 11))
            Text("自然大调与自然小调 · 琴键按音高高亮，谱面按调性拼写标注").font(.system(size: 10))
            Spacer()
            Text("KEYSCAPE  ·  1.0").font(.system(size: 9, weight: .medium, design: .monospaced)).tracking(0.6)
        }.foregroundStyle(muted.opacity(0.85)).padding(.horizontal, 4)
    }

    private func beginNote(_ midi: Int, velocity: UInt8) {
        if let previous = pressedMidi, previous != midi { pianoAudio.stop(note: previous) }
        pressedMidi = midi
        highlightedMidi = midi
        highlightGeneration += 1
        withAnimation(.easeOut(duration: 0.06)) { highlightOpacity = 1 }
        pianoAudio.play(note: midi, velocity: velocity)
    }

    private func endNote(_ midi: Int) {
        guard pressedMidi == midi else { return }
        pianoAudio.stop(note: midi)
        pressedMidi = nil
        highlightGeneration += 1
        let generation = highlightGeneration
        withAnimation(.easeOut(duration: 0.30)) { highlightOpacity = 0 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
            if highlightGeneration == generation && pressedMidi == nil { highlightedMidi = nil }
        }
    }

    private func releaseAllKeys() {
        pianoAudio.stopAll()
        pressedMidi = nil
        highlightGeneration += 1
        withAnimation(.easeOut(duration: 0.18)) { highlightOpacity = 0 }
    }
}

private func signatureText(_ count: Int) -> String {
    count > 0 ? String(repeating: "♯", count: count) : (count < 0 ? String(repeating: "♭", count: -count) : "♮")
}

private struct PianoKeyboard: View {
    let tonality: Tonality
    let showOutOfScaleNotes: Bool
    @Binding var pressedMidi: Int?
    let onNoteOn: (Int, UInt8) -> Void
    let onNoteOff: (Int) -> Void
    private let whiteNotes = PianoNote.all.filter { !$0.isBlack }
    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width / CGFloat(whiteNotes.count)
            ZStack(alignment: .topLeading) {
                HStack(spacing: 0) {
                    ForEach(whiteNotes) { note in
                        let active = tonality.scaleNotes.contains { Tonality.normalized(Tonality.naturalPC[$0.letter] + $0.accidental) == note.pitchClass }
                        let root = Tonality.normalized(tonality.tonicPC) == note.pitchClass
                        Button {} label: {
                            VStack(spacing: 0) {
                                Spacer()
                                if note.pitchClass == 0 { Text("C\(note.octave)").font(.system(size: 9, weight: .semibold, design: .rounded)).foregroundStyle(root ? .white : muted).padding(.bottom, 8) }
                            }
                            .frame(width: width, height: proxy.size.height)
                            .background(pressedMidi == note.midi ? Color(red: 0.83, green: 0.88, blue: 0.98) : (root ? Color(red: 0.93, green: 0.62, blue: 0.25) : (active ? accent : .white)))
                            .overlay(Rectangle().stroke(Color.black.opacity(0.23), lineWidth: 0.65))
                            .overlay(alignment: .top) {
                                if pressedMidi == note.midi {
                                    Rectangle().fill(Color.white.opacity(0.45)).frame(height: 5)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(KeyboardPressButtonStyle(midi: note.midi, onNoteOn: onNoteOn, onNoteOff: onNoteOff))
                        .opacity(showOutOfScaleNotes || active ? 1 : 0.20)
                        .help(note.label(in: tonality))
                        .accessibilityLabel("钢琴键 \(note.label(in: tonality))")
                    }
                }
                ForEach(PianoNote.all.filter(\.isBlack)) { note in
                    let whiteIndex = whiteNotes.firstIndex(where: { $0.midi > note.midi }) ?? whiteNotes.count
                    let x = CGFloat(whiteIndex) * width - width * 0.31
                    let active = tonality.scaleNotes.contains { Tonality.normalized(Tonality.naturalPC[$0.letter] + $0.accidental) == note.pitchClass }
                    let root = Tonality.normalized(tonality.tonicPC) == note.pitchClass
                    Button {} label: {
                        RoundedRectangle(cornerRadius: 0, style: .continuous)
                            .fill(pressedMidi == note.midi ? Color(red: 0.48, green: 0.57, blue: 0.76) : (root ? Color(red: 0.88, green: 0.51, blue: 0.16) : (active ? accent.opacity(0.96) : Color(red: 0.14, green: 0.17, blue: 0.22))))
                            .overlay(alignment: .bottom) {
                                if active { Text(blackLabel(for: note.pitchClass)).font(.system(size: 8, weight: .semibold)).foregroundStyle(.white.opacity(0.93)).padding(.bottom, 7) }
                            }
                            .frame(width: width * 0.62, height: proxy.size.height * 0.61)
                            .overlay(alignment: .top) {
                                if pressedMidi == note.midi {
                                    RoundedRectangle(cornerRadius: 1).fill(Color.white.opacity(0.45)).frame(height: 4)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .offset(x: x, y: 0)
                        .offset(y: pressedMidi == note.midi ? 2 : 0)
                        .shadow(color: .black.opacity(pressedMidi == note.midi ? 0.05 : 0.22), radius: pressedMidi == note.midi ? 1 : 3, x: 0, y: pressedMidi == note.midi ? 1 : 2)
                        .zIndex(Double(note.midi) + 1)
                        .buttonStyle(KeyboardPressButtonStyle(midi: note.midi, onNoteOn: onNoteOn, onNoteOff: onNoteOff))
                        .opacity(showOutOfScaleNotes || active ? 1 : 0.20)
                        .help(note.label(in: tonality))
                        .accessibilityLabel("钢琴键 \(note.label(in: tonality))")
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(ink.opacity(0.16), lineWidth: 1))
        }
    }
    private func blackLabel(for pitchClass: Int) -> String {
        tonality.spelling(for: pitchClass).label
    }

}

private struct KeyboardPressButtonStyle: ButtonStyle {
    let midi: Int
    let onNoteOn: (Int, UInt8) -> Void
    let onNoteOff: (Int) -> Void

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(x: 1, y: configuration.isPressed ? 0.975 : 1, anchor: .top)
            .brightness(configuration.isPressed ? 0.06 : 0)
            .shadow(color: .black.opacity(configuration.isPressed ? 0.03 : 0.15), radius: configuration.isPressed ? 1 : 3, x: 0, y: configuration.isPressed ? 1 : 2)
            .animation(.easeOut(duration: 0.06), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, isPressed in
                if isPressed {
                    onNoteOn(midi, 88)
                } else {
                    onNoteOff(midi)
                }
            }
    }
}

private struct StaffDrawing: View {
    let tonality: Tonality
    let showOutOfScaleNotes: Bool
    let highlightedMidi: Int?
    let highlightOpacity: Double
    private let startMidi = 36
    private let endMidi = 83
    private let noteLetters = ["C", "D", "E", "F", "G", "A", "B"]
    private let naturalSemitones = [0, 2, 4, 5, 7, 9, 11]
    var body: some View {
        Canvas { context, size in
            let left: CGFloat = 51
            let right: CGFloat = size.width - 8
            let top: CGFloat = 37
            let gap: CGFloat = 10
            let lineColor = ink.opacity(0.68)
            for index in 0..<5 {
                let y = top + CGFloat(index) * gap
                context.stroke(Path(CGRect(x: left, y: y, width: right-left, height: 0.8)), with: .color(lineColor), lineWidth: 0.8)
            }
            let bassTop = top + 82
            for index in 0..<5 {
                let y = bassTop + CGFloat(index) * gap
                context.stroke(Path(CGRect(x: left, y: y, width: right-left, height: 0.8)), with: .color(lineColor), lineWidth: 0.8)
            }
            let treble = Text("𝄞").font(.system(size: 42, weight: .regular, design: .serif)).foregroundColor(ink)
            let bass = Text("𝄢").font(.system(size: 36, weight: .regular, design: .serif)).foregroundColor(ink)
            context.draw(treble, at: CGPoint(x: 28, y: top + 21))
            context.draw(bass, at: CGPoint(x: 28, y: bassTop + 20))
            drawSignature(in: &context, left: left, top: top, bassTop: bassTop)
            let firstNoteOffset: CGFloat = 70
            let usable = right - left - firstNoteOffset - 3
            let step = usable / CGFloat(endMidi - startMidi)
            let activePCs = Set(tonality.scaleNotes.map { Tonality.normalized(Tonality.naturalPC[$0.letter] + $0.accidental) })
            for midi in startMidi...endMidi {
                let pitch = midi % 12
                let isActive = activePCs.contains(pitch)
                if !showOutOfScaleNotes && !isActive { continue }
                let name = tonality.spelling(for: pitch)
                let writtenOctave = tonality.writtenOctave(for: midi, spelling: name)
                let letter = name.letter
                let octave = writtenOctave
                let diatonic = octave * 7 + letter
                // E4 (treble bottom line) defines the treble staff origin.
                let e4 = 4 * 7 + 2
                let y: CGFloat
                if diatonic >= e4 {
                    y = top + 40 - CGFloat(diatonic - e4) * 5
                } else {
                    // Bass staff bottom line G2, with the ledger-line C4 in the grand-staff gap.
                    let g2 = 2 * 7 + 4
                    y = bassTop + 40 - CGFloat(diatonic - g2) * 5
                }
                let x = left + firstNoteOffset + 2 + CGFloat(midi - startMidi) * step
                let isRoot = Tonality.normalized(tonality.tonicPC) == pitch
                let color = isRoot ? Color(red: 0.92, green: 0.61, blue: 0.23) : (isActive ? accent : muted.opacity(0.50))
                let signatureAccidental = Tonality.signatureMap(count: tonality.keySignature)[name.letter]
                if name.accidental != signatureAccidental {
                    let mark = name.accidental == 0 ? "♮" : NoteName.accidentalText(name.accidental)
                    let accidental = Text(mark).font(.system(size: 8, weight: .medium, design: .serif)).foregroundColor(color)
                    context.draw(accidental, at: CGPoint(x: x - 7, y: y))
                }
                let head = Path(ellipseIn: CGRect(x: x - 4.4, y: y - 3.1, width: 8.8, height: 6.2))
                context.fill(head, with: .color(color))
                if highlightedMidi == midi && highlightOpacity > 0 {
                    let selectionRing = Path(ellipseIn: CGRect(x: x - 7.2, y: y - 5.4, width: 14.4, height: 10.8))
                    context.stroke(selectionRing, with: .color(selectionAccent.opacity(highlightOpacity)), lineWidth: 2.2)
                    let glow = Path(ellipseIn: CGRect(x: x - 9.3, y: y - 7.0, width: 18.6, height: 14))
                    context.stroke(glow, with: .color(selectionAccent.opacity(highlightOpacity * 0.30)), lineWidth: 2.8)
                }
                if (letter == 0 && octave == 2) || (letter == 2 && octave == 2)
                    || (letter == 0 && octave == 4) || (letter == 5 && octave == 5) {
                    context.stroke(Path(CGRect(x: x - 7, y: y, width: 14, height: 0.6)), with: .color(lineColor), lineWidth: 0.7)
                }
                if isActive || (highlightedMidi == midi && highlightOpacity > 0) {
                    let stemUp = y > top + 20
                    let stemX = stemUp ? x + 4 : x - 4
                    let stem = Path { p in
                        p.move(to: CGPoint(x: stemX, y: y))
                        p.addLine(to: CGPoint(x: stemX, y: y + (stemUp ? -22 : 22)))
                    }
                    context.stroke(stem, with: .color(color.opacity(0.72)), lineWidth: 0.8)
                }
            }
            let labelStyle = Font.system(size: 8, weight: .medium, design: .rounded)
            for octave in 2...5 {
                let midi = (octave + 1) * 12
                let x = left + firstNoteOffset + 2 + CGFloat(midi - startMidi) * (usable / CGFloat(endMidi - startMidi))
                context.draw(Text("C\(octave)").font(labelStyle).foregroundColor(muted), at: CGPoint(x: x, y: bassTop + 80))
            }
            context.draw(Text("B5").font(labelStyle).foregroundColor(muted), at: CGPoint(x: right - 3, y: bassTop + 80))
        }
        .accessibilityLabel("\(tonality.title) 在高低音谱表的音符位置")
    }

    private func noteLetter(pitchClass: Int, octave: Int) -> Int {
        // Prefer natural note names; black-key spelling follows the selected key signature.
        let candidates = naturalSemitones.enumerated().filter { $0.element == pitchClass }
        if let exact = candidates.first { return exact.offset }
        let pc = Tonality.normalized(pitchClass)
        if tonality.keySignature < 0 {
            let flatBase = [1: 1, 3: 2, 6: 4, 8: 5, 10: 6]
            return flatBase[pc] ?? 0
        }
        let sharpBase = [1: 0, 3: 1, 6: 3, 8: 4, 10: 5]
        return sharpBase[pc] ?? 0
    }

    private func drawSignature(in context: inout GraphicsContext, left: CGFloat, top: CGFloat, bassTop: CGFloat) {
        let count = tonality.keySignature
        guard count != 0 else { return }
        let symbols = count > 0 ? [3, 0, 4, 1, 5, 2, 6] : [6, 2, 5, 1, 4, 0, 3]
        let glyph = count > 0 ? "♯" : "♭"
        // Offsets are measured from each staff's top line, indexed C D E F G A B.
        // Sharps use F5 C5 G5 D5 A4 E5 B4 in treble and F3 C3 G3 D3 A2 E3 B2 in bass.
        // Flats use B4 E5 A4 D5 G4 C5 F4 in treble and B2 E3 A2 D3 G2 C3 F2 in bass.
        let trebleOffsets = count > 0 ? [15, 10, 5, 0, -5, 25, 20] : [15, 10, 5, 35, 30, 25, 20]
        let bassOffsets = count > 0 ? [25, 20, 15, 10, -5, 35, 30] : [25, 20, 15, 45, 40, 35, 30]
        for (index, letter) in symbols.prefix(abs(count)).enumerated() {
            let yTreble = top + CGFloat(trebleOffsets[letter])
            let yBass = bassTop + CGFloat(bassOffsets[letter])
            for y in [yTreble, yBass] {
                context.draw(Text(glyph).font(.system(size: 11, weight: .medium, design: .serif)).foregroundColor(accent),
                             at: CGPoint(x: left + 8 + CGFloat(index) * 8.5, y: y))
            }
        }
    }
}
