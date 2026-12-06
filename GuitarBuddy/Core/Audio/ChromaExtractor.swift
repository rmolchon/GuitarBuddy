import Foundation

/// Detects which pitch classes are simultaneously sounding in a buffer (e.g. a strummed chord),
/// unlike `PitchDetector`'s YIN algorithm which finds a single fundamental. Guitar chords live in
/// a known, bounded set of candidate frequencies (12 pitch classes across a few octaves), so this
/// uses the Goertzel algorithm — efficient for detecting energy at a small set of known target
/// frequencies (the same reason it's used for DTMF/telephony tone detection) — rather than a full FFT.
enum ChromaExtractor {
    static let octaveRange = 2...5
    /// A pitch class counts as active when its loudest note reaches this fraction of the overall loudest.
    static let defaultEnergyThresholdRatio = 0.3
    private static let minimumRMS = SignalEnergy.defaultMinimumRMS

    /// Semitone offsets of the 3rd and 5th harmonics above a fundamental. These land on a *different*
    /// pitch class (a fifth and a major third, two octaves up), so a low string's overtones can pose as
    /// chord tones — e.g. an F barre's C3 rings a G4 and its A3 rings an E5.
    private static let crossClassHarmonicOffsets = [19, 28]
    /// A bin no louder than this fraction of a lower note's level (at a harmonic offset) is treated as
    /// that note's overtone and dropped. Tuned on `SyntheticInstrumentDSPTests`; re-check against
    /// recorded fixtures.
    static let harmonicGateRatio = 0.5
    /// ...unless its own pitch class sounds an octave below at this fraction of its level, which
    /// means it is (also) a played note's 2nd harmonic rather than only an overtone.
    static let ownOctaveSupportRatio = 0.3
    /// A weak fundamental still counts as sounding at this fraction of its octave; below it, the
    /// octave is a note of its own and must not imply a fundamental that isn't there.
    static let fundamentalPresenceRatio = 0.2
    private static let semitonesPerOctave = 12

    static func activePitchClasses(
        from samples: [Float],
        sampleRate: Double,
        referencePitch: Double = FrequencyToNote.standardReferencePitch,
        energyThresholdRatio: Double = defaultEnergyThresholdRatio
    ) -> Set<PitchClass> {
        guard SignalEnergy.hasSufficientEnergy(samples, minimumRMS: minimumRMS) else { return [] }

        let measured = noteMagnitudes(samples: samples, sampleRate: sampleRate, referencePitch: referencePitch)
        let resolution = sampleRate / Double(samples.count)
        let magnitudes = gatingHarmonics(gatingLeakage(measured, referencePitch: referencePitch, resolution: resolution))

        // Each pitch class is scored by its single loudest note, not the sum across octaves.
        // Summing let a doubled root (C3 + C4 + C5 in an open C chord) swamp the lone G or the
        // lone third of an E major, so those chord tones fell under the threshold.
        let chroma = PitchClass.allCases.map { pitchClass in
            stride(from: pitchClass.rawValue, to: magnitudes.count, by: semitonesPerOctave).map { magnitudes[$0] }.max() ?? 0
        }
        guard let maxMagnitude = chroma.max(), maxMagnitude > 0 else { return [] }
        let threshold = maxMagnitude * energyThresholdRatio

        return Set(
            chroma.enumerated()
                .filter { $0.element >= threshold }
                .compactMap { PitchClass(rawValue: $0.offset) }
        )
    }

    /// Goertzel magnitude (amplitude-like, not squared energy) at every candidate note, indexed by
    /// semitones above C of the lowest octave in `octaveRange`.
    private static func noteMagnitudes(samples: [Float], sampleRate: Double, referencePitch: Double) -> [Double] {
        octaveRange.flatMap { octave in
            PitchClass.allCases.map { pitchClass in
                let frequency = FrequencyToNote.frequency(forPitchClass: pitchClass, octave: octave, referencePitch: referencePitch)
                guard frequency < sampleRate / 2 else { return 0 }
                return goertzelEnergy(samples: samples, targetFrequency: frequency, sampleRate: sampleRate).squareRoot()
            }
        }
    }

    /// Where neighbouring semitones are closer than the buffer's frequency resolution (the low
    /// register: ~5 Hz apart at F2 vs ~10.8 Hz resolution for 4096 samples at 44.1 kHz), one note
    /// bleeds into the bins beside it. There, a bin only counts if it is a local peak.
    static func gatingLeakage(_ magnitudes: [Double], referencePitch: Double, resolution: Double) -> [Double] {
        let lowestC = FrequencyToNote.frequency(forPitchClass: .c, octave: octaveRange.lowerBound, referencePitch: referencePitch)
        let semitoneRatio = pow(2.0, 1.0 / Double(semitonesPerOctave))
        return magnitudes.indices.map { index in
            let spacing = lowestC * pow(semitoneRatio, Double(index)) * (semitoneRatio - 1)
            guard spacing < resolution else { return magnitudes[index] }
            let below = index > 0 ? magnitudes[index - 1] : 0
            let above = index + 1 < magnitudes.count ? magnitudes[index + 1] : 0
            return magnitudes[index] >= max(below, above) ? magnitudes[index] : 0
        }
    }

    /// Drops bins fully explained as a cross-class harmonic of a lower note. A gate rather than a
    /// subtraction: subtracting eroded real chord tones that share a bin with an overtone. A sounding
    /// note's level is the louder of itself and its octave, since wound strings have a weak fundamental.
    static func gatingHarmonics(_ magnitudes: [Double]) -> [Double] {
        let level: (Int) -> Double = { index in
            let octaveAbove = index + semitonesPerOctave
            let octave = octaveAbove < magnitudes.count ? magnitudes[octaveAbove] : 0
            return magnitudes[index] >= fundamentalPresenceRatio * octave ? max(magnitudes[index], octave) : magnitudes[index]
        }
        return magnitudes.indices.map { index in
            let octaveBelow = index - semitonesPerOctave
            let hasOwnSupport = octaveBelow >= 0 && magnitudes[octaveBelow] >= ownOctaveSupportRatio * magnitudes[index]
            let isOvertone = !hasOwnSupport && crossClassHarmonicOffsets.contains { offset in
                index >= offset && magnitudes[index] <= harmonicGateRatio * level(index - offset)
            }
            return isOvertone ? 0 : magnitudes[index]
        }
    }

    private static func goertzelEnergy(samples: [Float], targetFrequency: Double, sampleRate: Double) -> Double {
        let omega = 2 * Double.pi * targetFrequency / sampleRate
        let coefficient = 2 * cos(omega)
        var s0 = 0.0
        var s1 = 0.0
        var s2 = 0.0
        for sample in samples {
            s0 = Double(sample) + coefficient * s1 - s2
            s2 = s1
            s1 = s0
        }
        let real = s1 - s2 * cos(omega)
        let imaginary = s2 * sin(omega)
        return real * real + imaginary * imaginary
    }
}
