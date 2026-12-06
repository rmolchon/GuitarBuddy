import Foundation

/// Minimal mono WAV reader/writer for real-audio test fixtures. Writes 16-bit PCM; reads 16-bit PCM
/// or 32-bit IEEE float, taking the first channel of multi-channel files. Pure — no AVFoundation.
enum WAVCodec {
    private static let headerSize = 44
    private static let pcmFormat: UInt16 = 1
    private static let floatFormat: UInt16 = 3
    private static let int16Scale = Float(Int16.max)

    static func encode(samples: [Float], sampleRate: Double) -> Data {
        let rate = UInt32(sampleRate.rounded())
        let payloadSize = UInt32(samples.count * 2)
        let header = [
            Data("RIFF".utf8), littleEndian(UInt32(36) + payloadSize), Data("WAVEfmt ".utf8),
            littleEndian(UInt32(16)), littleEndian(pcmFormat), littleEndian(UInt16(1)),
            littleEndian(rate), littleEndian(rate * 2), littleEndian(UInt16(2)), littleEndian(UInt16(16)),
            Data("data".utf8), littleEndian(payloadSize)
        ].reduce(Data(), +)
        let payload = samples.reduce(into: Data(capacity: samples.count * 2)) { data, sample in
            let clamped = min(max(sample, -1), 1)
            data.append(littleEndian(Int16((clamped * int16Scale).rounded())))
        }
        return header + payload
    }

    static func decode(_ data: Data) -> AudioFrame? {
        let bytes = [UInt8](data)
        guard bytes.count >= headerSize,
              ascii(bytes, 0, 4) == "RIFF", ascii(bytes, 8, 4) == "WAVE",
              let format = chunk("fmt ", in: bytes), format.size >= 16,
              let payload = chunk("data", in: bytes) else { return nil }

        let audioFormat = readUInt16(bytes, format.offset)
        let channels = Int(readUInt16(bytes, format.offset + 2))
        let sampleRate = Double(readUInt32(bytes, format.offset + 4))
        let bitsPerSample = Int(readUInt16(bytes, format.offset + 14))
        guard channels > 0, sampleRate > 0 else { return nil }

        let bytesPerSample = bitsPerSample / 8
        let stride = bytesPerSample * channels
        let end = min(payload.offset + payload.size, bytes.count)
        let starts = Swift.stride(from: payload.offset, to: end - stride + 1, by: stride)

        switch (audioFormat, bitsPerSample) {
        case (pcmFormat, 16):
            let samples = starts.map { Float(Int16(bitPattern: readUInt16(bytes, $0))) / int16Scale }
            return AudioFrame(samples: samples, sampleRate: sampleRate)
        case (floatFormat, 32):
            let samples = starts.map { Float(bitPattern: readUInt32(bytes, $0)) }
            return AudioFrame(samples: samples, sampleRate: sampleRate)
        default:
            return nil
        }
    }

    // MARK: - Byte helpers

    private static func chunk(_ id: String, in bytes: [UInt8]) -> (offset: Int, size: Int)? {
        var cursor = 12
        while cursor + 8 <= bytes.count {
            let size = Int(readUInt32(bytes, cursor + 4))
            if ascii(bytes, cursor, 4) == id { return (cursor + 8, size) }
            cursor += 8 + size + (size % 2)
        }
        return nil
    }

    private static func ascii(_ bytes: [UInt8], _ offset: Int, _ length: Int) -> String {
        String(bytes: bytes[offset..<offset + length], encoding: .ascii) ?? ""
    }

    private static func readUInt16(_ bytes: [UInt8], _ offset: Int) -> UInt16 {
        UInt16(bytes[offset]) | UInt16(bytes[offset + 1]) << 8
    }

    private static func readUInt32(_ bytes: [UInt8], _ offset: Int) -> UInt32 {
        (0..<4).reduce(UInt32(0)) { $0 | UInt32(bytes[offset + $1]) << (8 * UInt32($1)) }
    }

    private static func littleEndian<T: FixedWidthInteger>(_ value: T) -> Data {
        withUnsafeBytes(of: value.littleEndian) { Data($0) }
    }
}
