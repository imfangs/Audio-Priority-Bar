import Foundation

/// What a wireless microphone's USB receiver reports about its transmitter(s).
/// The USB receiver stays enumerated in CoreAudio even when the transmitter is
/// powered off, so reading the receiver's status push is the only way to tell
/// whether the microphone is actually on.
public struct DJITransmitterStatus: Equatable, Sendable {
    public var isLinked: Bool
    /// The transmitter battery is actively charging.
    public var isCharging: Bool
    /// DJI Mic Mini's 7-step battery gauge: `1` is full, `7` is nearly empty.
    /// `nil` when unknown or no transmitter is linked.
    public var gauge: Int?

    public init(isLinked: Bool, isCharging: Bool = false, gauge: Int? = nil) {
        self.isLinked = isLinked
        self.isCharging = isCharging
        self.gauge = gauge
    }

    /// Rough percentage corresponding to the 7-step gauge (`1` = 100%, `7` = 5%).
    public var estimatedPercent: Int? {
        gauge.map { [100, 85, 70, 55, 40, 25, 5][min(max($0, 1), 7) - 1] }
    }

    /// The last two steps (`6` and `7`) before the transmitter powers off.
    public var isLow: Bool { (gauge ?? 1) >= 6 }
}

/// Identifies CoreAudio devices that correspond to a supported DJI USB wireless
/// microphone receiver (such as DJI Mic Mini RX).
public enum DJIMicDetection {
    public static func isDJIWirelessMicReceiver(_ device: AudioDevice) -> Bool {
        guard device.role == .input else { return false }
        let uid = device.uid
        if uid.localizedCaseInsensitiveContains("AppleUSBAudioEngine:DJI") {
            return true
        }
        return uid.localizedCaseInsensitiveContains("DJI")
            && device.name.localizedCaseInsensitiveContains("Wireless Mic")
    }
}

/// Read-only parser for DUML status push frames broadcast by a DJI Mic Mini
/// USB receiver (command set `0x5B`, command `0x03`).
///
/// Protocol layout follows open community notes (`lavdeck`, `DJI-Mic-Control`,
/// `HaloBattery`, and `racejohnson/audio-priority-menubar-app`, GPL-3.0) and
/// has been verified against live captures from a DJI Mic Mini receiver
/// (VID `0x2CA3`, PID `0x4011`, firmware `02.03.11.00`).
///
/// Any malformed frame, checksum mismatch, or unrecognized record layout is
/// ignored so an unfamiliar firmware fails open instead of blocking audio.
public struct DJIReceiverFeed: Sendable {
    private static let receiverRecordLength = 32
    private static let transmitterRecordLength = 26

    private var stream: [UInt8] = []
    private var linkedMask: UInt8?
    /// Latest status word per transmitter index (`1` or `2`).
    private var transmitterWords: [Int: UInt32] = [:]

    public init() {}

    /// Latest decoded transmitter status, or `nil` until a valid status push is
    /// received. When two transmitters are linked, reports the emptier battery.
    public var status: DJITransmitterStatus? {
        guard let linkedMask else { return nil }
        guard linkedMask != 0 else { return DJITransmitterStatus(isLinked: false) }
        let live = transmitterWords
            .filter { linkedMask & (1 << UInt8($0.key - 1)) != 0 }
            .values
        guard let word = live.max(by: { Self.gauge($0) < Self.gauge($1) }) else {
            return DJITransmitterStatus(isLinked: true)
        }
        let gauge = Self.gauge(word)
        return DJITransmitterStatus(
            isLinked: true,
            isCharging: (word & (1 << 9)) != 0,
            gauge: (1...7).contains(gauge) ? gauge : nil
        )
    }

    private static func gauge(_ word: UInt32) -> Int {
        Int((word >> 10) & 0x7)
    }

    /// Consumes the next chunk of bytes from bulk-in pipe `0x86`.
    /// Returns `true` if at least one receiver status push was decoded.
    @discardableResult
    public mutating func consume(_ bytes: some Sequence<UInt8>) -> Bool {
        stream.append(contentsOf: bytes)
        var sawStatus = false
        while let start = stream.firstIndex(of: 0x55) {
            stream.removeFirst(start)
            guard stream.count >= 4 else { break }
            let length = Int(stream[1]) | (Int(stream[2] & 0x03) << 8)
            // Upper 6 bits of byte 2 carry DUML version (1); byte 3 is CRC-8 over bytes 0..<3.
            guard (stream[2] >> 2) == 1,
                  length >= 13,
                  Self.crc8(stream[0..<3]) == stream[3] else {
                stream.removeFirst()
                continue
            }
            guard stream.count >= length else { break }
            let storedCRC = UInt16(stream[length - 2]) | (UInt16(stream[length - 1]) << 8)
            guard Self.crc16(stream[0..<(length - 2)]) == storedCRC else {
                stream.removeFirst()
                continue
            }
            let frame = Array(stream[0..<length])
            stream.removeFirst(length)
            guard frame[9] == 0x5B, frame[10] == 0x03 else { continue }
            if parseStatusPayload(frame[11..<(length - 2)]) {
                sawStatus = true
            }
        }
        if stream.count > 4096 {
            stream.removeAll()
        }
        return sawStatus
    }

    /// Payload starts with `0x03`, 2-byte little-endian body length, then TLV
    /// records: `type (1) | index (4 LE) | length (1) | value (length)`.
    private mutating func parseStatusPayload(_ payload: ArraySlice<UInt8>) -> Bool {
        let bytes = Array(payload)
        guard bytes.count >= 3,
              bytes[0] == 0x03,
              (Int(bytes[1]) | (Int(bytes[2]) << 8)) == bytes.count - 3 else {
            return false
        }
        var parsedMask: UInt8?
        var parsedWords: [Int: UInt32] = [:]
        var offset = 3
        while offset + 6 <= bytes.count {
            let type = bytes[offset]
            let index = Int(bytes[offset + 1])
            let recordLength = Int(bytes[offset + 5])
            let end = offset + 6 + recordLength
            guard end <= bytes.count,
                  bytes[(offset + 2)...(offset + 4)].allSatisfy({ $0 == 0 }) else {
                return false
            }
            let value = bytes[(offset + 6)..<end]
            switch type {
            case 0x03 where index == 0:
                guard recordLength == Self.receiverRecordLength,
                      value[value.startIndex + 24] <= 0b11 else {
                    return false
                }
                parsedMask = value[value.startIndex + 24]
            case 0x02 where (1...2).contains(index):
                guard recordLength == Self.transmitterRecordLength else {
                    return false
                }
                let start = value.startIndex
                parsedWords[index] = UInt32(value[start])
                    | (UInt32(value[start + 1]) << 8)
                    | (UInt32(value[start + 2]) << 16)
                    | (UInt32(value[start + 3]) << 24)
            default:
                break
            }
            offset = end
        }
        guard offset == bytes.count else { return false }
        transmitterWords.merge(parsedWords) { _, newer in newer }
        guard let parsedMask else { return false }
        linkedMask = parsedMask
        return true
    }

    // MARK: - DUML Checksums

    /// Reflected CRC-8 (poly `0x8C`, seed `0x77`).
    public static func crc8(_ bytes: some Sequence<UInt8>) -> UInt8 {
        var crc: UInt8 = 0x77
        for byte in bytes {
            crc ^= byte
            for _ in 0..<8 {
                crc = (crc & 1) != 0 ? (crc >> 1) ^ 0x8C : (crc >> 1)
            }
        }
        return crc
    }

    /// Reflected CRC-16 (poly `0x8408`, seed `0x3692`).
    public static func crc16(_ bytes: some Sequence<UInt8>) -> UInt16 {
        var crc: UInt16 = 0x3692
        for byte in bytes {
            crc ^= UInt16(byte)
            for _ in 0..<8 {
                crc = (crc & 1) != 0 ? (crc >> 1) ^ 0x8408 : (crc >> 1)
            }
        }
        return crc
    }
}
