import AVFAudio

final class PianoAudioEngine {
    private let engine = AVAudioEngine()
    private let sampler = AVAudioUnitSampler()
    private var isReady = false
    private var activeNotes = Set<UInt8>()

    init() {
        engine.attach(sampler)
        engine.connect(sampler, to: engine.mainMixerNode, format: nil)
        let bankURL = URL(fileURLWithPath: "/System/Library/Components/CoreAudio.component/Contents/Resources/gs_instruments.dls")
        guard FileManager.default.fileExists(atPath: bankURL.path) else { return }
        do {
            try sampler.loadSoundBankInstrument(at: bankURL, program: 0, bankMSB: 0x79, bankLSB: 0)
            try engine.start()
            isReady = true
        } catch {
            isReady = false
        }
    }

    func play(note: Int, velocity: UInt8) {
        guard isReady, (0...127).contains(note) else { return }
        let midiNote = UInt8(note)
        sampler.startNote(midiNote, withVelocity: velocity, onChannel: 0)
        activeNotes.insert(midiNote)
    }

    func stop(note: Int) {
        guard (0...127).contains(note) else { return }
        let midiNote = UInt8(note)
        guard activeNotes.remove(midiNote) != nil else { return }
        sampler.stopNote(midiNote, onChannel: 0)
    }

    func stopAll() {
        for note in activeNotes { sampler.stopNote(note, onChannel: 0) }
        activeNotes.removeAll()
    }

    deinit {
        engine.stop()
    }
}
