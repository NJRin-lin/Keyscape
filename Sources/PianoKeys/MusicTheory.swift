import Foundation

enum ScaleMode: String, CaseIterable, Identifiable {
    case major = "大调"
    case minor = "小调"
    var id: String { rawValue }
    var pattern: [Int] { self == .major ? [0, 2, 4, 5, 7, 9, 11] : [0, 2, 3, 5, 7, 8, 10] }
    var suffix: String { self == .major ? "大调" : "小调" }
}

struct NoteName: Hashable {
    let letter: Int // C D E F G A B
    let accidental: Int // flats to sharps
    var label: String {
        ["C", "D", "E", "F", "G", "A", "B"][letter] + Self.accidentalText(accidental)
    }
    static func accidentalText(_ value: Int) -> String {
        switch value { case -2: return "𝄫"; case -1: return "♭"; case 1: return "♯"; case 2: return "𝄪"; default: return "" }
    }
}

struct Tonality: Hashable, Identifiable {
    let tonic: NoteName
    let mode: ScaleMode
    var id: String { "\(tonic.label)-\(mode.rawValue)" }
    var title: String { tonic.label + mode.suffix }
    var tonicPC: Int { Self.naturalPC[tonic.letter] + tonic.accidental }
    var keySignature: Int { // signed accidental count, positive = sharps
        let majorLetter = mode == .major ? tonic.letter : (tonic.letter + 2) % 7
        let majorPC = Self.normalized(tonicPC + (mode == .major ? 0 : 3))
        let naturalFifths = [0, 2, 4, -1, 1, 3, 5] // C D E F G A B major
        var accidental = majorPC - Self.naturalPC[majorLetter]
        if accidental > 6 { accidental -= 12 }
        if accidental < -6 { accidental += 12 }
        return naturalFifths[majorLetter] + accidental * 7
    }
    var scaleNotes: [NoteName] {
        let letters = (0..<7).map { (tonic.letter + $0) % 7 }
        let naturalOffsets = Self.naturalPC
        return zip(letters, mode.pattern).map { letter, degree in
            let target = Self.normalized(tonicPC + degree)
            var accidental = target - naturalOffsets[letter]
            while accidental > 6 { accidental -= 12 }
            while accidental < -6 { accidental += 12 }
            if accidental > 2 { accidental -= 12 }
            if accidental < -2 { accidental += 12 }
            return NoteName(letter: letter, accidental: accidental)
        }
    }
    func noteName(for letter: Int, pitchClass: Int) -> NoteName {
        let signatureAccidental = Self.signatureMap(count: keySignature)[letter]
        let expected = Self.normalized(Self.naturalPC[letter] + signatureAccidental)
        if expected == Self.normalized(pitchClass) { return NoteName(letter: letter, accidental: signatureAccidental) }
        let natural = Self.normalized(Self.naturalPC[letter])
        var delta = Self.normalized(pitchClass - natural)
        if delta > 6 { delta -= 12 }
        return NoteName(letter: letter, accidental: delta)
    }
    func spelling(for pitchClass: Int) -> NoteName {
        let pc = Self.normalized(pitchClass)
        if let scaleNote = scaleNotes.first(where: { Self.normalized(Self.naturalPC[$0.letter] + $0.accidental) == pc }) {
            return scaleNote
        }
        let fallbackLetter: Int
        if let naturalLetter = Self.naturalPC.firstIndex(of: pc) {
            fallbackLetter = naturalLetter
        } else if keySignature < 0 {
            fallbackLetter = [1: 1, 3: 2, 6: 4, 8: 5, 10: 6][pc] ?? 0
        } else {
            fallbackLetter = [1: 0, 3: 1, 6: 3, 8: 4, 10: 5][pc] ?? 0
        }
        return noteName(for: fallbackLetter, pitchClass: pc)
    }
    func writtenOctave(for midi: Int, spelling: NoteName) -> Int {
        let soundingOctave = midi / 12 - 1
        return (max(0, soundingOctave - 1)...min(8, soundingOctave + 1)).min {
            abs((($0 + 1) * 12 + Self.naturalPC[spelling.letter] + spelling.accidental) - midi)
                < abs((($1 + 1) * 12 + Self.naturalPC[spelling.letter] + spelling.accidental) - midi)
        } ?? soundingOctave
    }
    static let naturalPC = [0, 2, 4, 5, 7, 9, 11]
    static func normalized(_ value: Int) -> Int { (value % 12 + 12) % 12 }
    static func signatureMap(count: Int) -> [Int] {
        let sharpOrder = [3, 0, 4, 1, 5, 2, 6] // F C G D A E B
        let flatOrder = [6, 2, 5, 1, 4, 0, 3] // B E A D G C F
        var result = Array(repeating: 0, count: 7)
        if count > 0 { for letter in sharpOrder.prefix(count) { result[letter] = 1 } }
        if count < 0 { for letter in flatOrder.prefix(-count) { result[letter] = -1 } }
        return result
    }
    static func all(mode: ScaleMode) -> [Tonality] {
        let names = mode == .major
            ? ["Cb", "Gb", "Db", "Ab", "Eb", "Bb", "F", "C", "G", "D", "A", "E", "B", "F♯", "C♯"]
            : ["Ab", "Eb", "Bb", "F", "C", "G", "D", "A", "E", "B", "F♯", "C♯", "G♯", "D♯", "A♯"]
        return names.compactMap { parse($0, mode: mode) }
    }
    static func parse(_ source: String, mode: ScaleMode) -> Tonality? {
        let letters = ["C", "D", "E", "F", "G", "A", "B"]
        guard let letter = letters.firstIndex(where: { source.hasPrefix($0) }) else { return nil }
        let suffix = String(source.dropFirst())
        let accidental = suffix == "b" ? -1 : (suffix == "♯" || suffix == "#" ? 1 : 0)
        return Tonality(tonic: NoteName(letter: letter, accidental: accidental), mode: mode)
    }
    static func wheelTonic(pitchClass: Int, mode: ScaleMode) -> Tonality {
        let majorNames = ["C", "C♯", "D", "E♭", "E", "F", "F♯", "G", "A♭", "A", "B♭", "B"]
        let minorNames = ["A", "B♭", "B", "C", "C♯", "D", "E♭", "E", "F", "F♯", "G", "G♯"]
        return parse((mode == .major ? majorNames : minorNames)[normalized(pitchClass)], mode: mode)!
    }
}

struct PianoNote: Identifiable {
    let midi: Int
    var id: Int { midi }
    var pitchClass: Int { midi % 12 }
    var octave: Int { midi / 12 - 1 }
    var isBlack: Bool { [1, 3, 6, 8, 10].contains(pitchClass) }
    func label(in tonality: Tonality) -> String {
        let note = tonality.spelling(for: pitchClass)
        return "\(note.label)\(tonality.writtenOctave(for: midi, spelling: note))"
    }
    static let all = Array(36...83).map(PianoNote.init(midi:)) // C2 through B5
}
