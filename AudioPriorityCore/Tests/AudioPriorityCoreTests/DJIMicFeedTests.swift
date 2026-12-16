import Foundation
import Testing
@testable import AudioPriorityCore

@Suite struct DJIMicFeedTests {
    /// Captured DJI Mic Mini RX frame (TX2 linked, charging, gauge step 1 = full).
    private static let linkedChargingFrame: [UInt8] = bytes("""
        55 56 04 67 5a 02 00 00 00 5b 03 03 46 00 03 00 00 00 00 20 20 01 00 00 00 00 00 00 00 00 00 00
        00 00 00 00 00 00 00 00 00 00 00 00 02 00 00 00 3e 00 00 00 02 02 00 00 00 1a 92 27 00 00 00 00
        00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 e1 6e
        """)

    /// Captured live on this Mac from DJI Mic Mini RX with transmitter off (`linkMask == 0`).
    private static let liveUnlinkedFrame: [UInt8] = {
        var payload: [UInt8] = bytes("""
            03 26 00 03 00 00 00 00 20 00 01 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
            00 00 00 00 00 3e 00 00 00
            """)
        let length = 11 + payload.count + 2
        var header: [UInt8] = [0x55, UInt8(length & 0xFF), 0x04 | UInt8(length >> 8)]
        header.append(DJIReceiverFeed.crc8(header))
        var frame = header + [0x5A, 0x02, 0x00, 0x00, 0x00, 0x5B, 0x03] + payload
        let crc = DJIReceiverFeed.crc16(frame)
        frame.append(UInt8(crc & 0xFF))
        frame.append(UInt8(crc >> 8))
        return frame
    }()

    private static let levelFrame: [UInt8] = bytes("55 17 04 38 5a 02 00 00 00 5b 03 03 07 00 05 02 00 00 00 01 01 92 c6")

    private static let maskOffset = 44
    private static let wordOffset = 58

    private static func bytes(_ hex: String) -> [UInt8] {
        hex.split(whereSeparator: \.isWhitespace).compactMap { UInt8($0, radix: 16) }
    }

    private static func mutatedFrame(_ changes: [Int: UInt8]) -> [UInt8] {
        var frame = linkedChargingFrame
        for (offset, byte) in changes { frame[offset] = byte }
        let crc = DJIReceiverFeed.crc16(frame.dropLast(2))
        frame[frame.count - 2] = UInt8(crc & 0xFF)
        frame[frame.count - 1] = UInt8(crc >> 8)
        return frame
    }

    @Test func decodesLinkedChargingAndUnlinkedFrames() {
        var feed = DJIReceiverFeed()
        #expect(feed.status == nil)

        let sawLinked = feed.consume(Self.linkedChargingFrame)
        #expect(sawLinked)
        #expect(feed.status == DJITransmitterStatus(isLinked: true, isCharging: true, gauge: 1))
        #expect(feed.status?.estimatedPercent == 100)
        #expect(feed.status?.isLow == false)

        let sawUnlinked = feed.consume(Self.liveUnlinkedFrame)
        #expect(sawUnlinked)
        #expect(feed.status == DJITransmitterStatus(isLinked: false))
        #expect(feed.status?.estimatedPercent == nil)
    }

    @Test func decodesLowBatteryStepAndBadge() {
        var feed = DJIReceiverFeed()
        // Step 6 (bits 10..12 = 6), charging bit 9 clear.
        let sawLow = feed.consume(Self.mutatedFrame([Self.wordOffset: 0x92, Self.wordOffset + 1: 0x19]))
        #expect(sawLow)
        #expect(feed.status == DJITransmitterStatus(isLinked: true, isCharging: false, gauge: 6))
        #expect(feed.status?.estimatedPercent == 25)
        #expect(feed.status?.isLow == true)

        let levels = BatteryLevels(microphone: 25, isMicrophoneCharging: false, isMicrophoneLow: true)
        #expect(levels.badges.count == 1)
        #expect(levels.badges[0].text == "Low")
        #expect(levels.badges[0].isLow == true)
    }

    @Test func handlesFragmentedChunksAmongAccessoryNoise() {
        var feed = DJIReceiverFeed()
        let noise: [UInt8] = [0xFF, 0x55, 0x02, 0x00, 0xEE, 0x10]
        let combined = noise + Self.levelFrame + noise + Self.linkedChargingFrame
        var sawStatus = false
        for start in stride(from: 0, to: combined.count, by: 5) {
            if feed.consume(combined[start..<min(start + 5, combined.count)]) {
                sawStatus = true
            }
        }
        #expect(sawStatus)
        #expect(feed.status?.isLinked == true)
    }

    @Test func rejectsBadChecksumAndUnknownLinkMask() {
        var feed = DJIReceiverFeed()
        var damaged = Self.linkedChargingFrame
        damaged[Self.maskOffset] = 0x00
        let sawDamaged = feed.consume(damaged)
        #expect(!sawDamaged)
        #expect(feed.status == nil)

        let sawUnknownMask = feed.consume(Self.mutatedFrame([Self.maskOffset: 0x7C]))
        #expect(!sawUnknownMask)
        #expect(feed.status == nil)
    }

    @Test func detectsDJIWirelessMicReceiverByUIDAndRole() {
        let djiMic = AudioDevice(
            platformID: 1,
            uid: "AppleUSBAudioEngine:DJI Technology Co., Ltd.:Wireless Mic Rx:XSP12345678B:3",
            name: "Wireless Mic Rx",
            role: .input
        )
        let djiOutput = AudioDevice(
            platformID: 2,
            uid: "AppleUSBAudioEngine:DJI Technology Co., Ltd.:Wireless Mic Rx:XSP12345678B:3",
            name: "Wireless Mic Rx",
            role: .output
        )
        let builtInMic = AudioDevice(
            platformID: 3,
            uid: "BuiltInMicrophoneDevice",
            name: "MacBook Pro麦克风",
            role: .input
        )
        #expect(DJIMicDetection.isDJIWirelessMicReceiver(djiMic))
        #expect(!DJIMicDetection.isDJIWirelessMicReceiver(djiOutput))
        #expect(!DJIMicDetection.isDJIWirelessMicReceiver(builtInMic))
    }
}
