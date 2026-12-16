import AudioPriorityCore
import Foundation
import IOKit
import IOUSBHost

/// Read-only USB status monitor for DJI Mic Mini receivers (VID `0x2CA3`,
/// PID `0x4011`).
///
/// The USB receiver stays enumerated in CoreAudio even when the wireless
/// transmitter is powered off. This monitor opens vendor interface 6 without
/// seizing it from macOS's `accessoryd`, listens on bulk-in pipe `0x86`, and
/// decodes DUML status pushes via `DJIReceiverFeed`. Nothing is ever written to
/// the receiver.
@MainActor
final class DJIMicMonitor {
    var onStatusChange: (() -> Void)?

    private(set) var status: DJITransmitterStatus?
    private let worker: Worker

    init() {
        var publish: (@MainActor @Sendable (DJITransmitterStatus?) -> Void)?
        worker = Worker { status in
            publish?(status)
        }
        publish = { [weak self] newStatus in
            guard let self, self.status != newStatus else { return }
            self.status = newStatus
            if let newStatus {
                let detail = newStatus.isLinked
                    ? "linked (gauge: \(newStatus.gauge.map(String.init) ?? "?"), charging: \(newStatus.isCharging))"
                    : "unlinked (mic off)"
                DebugLog.shared.write("DJI receiver status: \(detail)")
            } else {
                DebugLog.shared.write("DJI receiver status: unknown (failing open)")
            }
            self.onStatusChange?()
        }
    }

    func updateWanted(for devices: [AudioDevice]) {
        let hasReceiver = devices.contains { $0.isConnected && DJIMicDetection.isDJIWirelessMicReceiver($0) }
        worker.setWanted(hasReceiver)
        if !hasReceiver, status != nil {
            status = nil
            onStatusChange?()
        }
    }

    func stop() {
        worker.setWanted(false)
        status = nil
    }

    func isUsable(_ device: AudioDevice) -> Bool {
        guard DJIMicDetection.isDJIWirelessMicReceiver(device) else { return true }
        // Fail open when status is unknown (e.g. unfamiliar firmware or pipe unavailable).
        return status?.isLinked != false
    }

    func monitoredState(for device: AudioDevice) -> LinkState? {
        guard DJIMicDetection.isDJIWirelessMicReceiver(device), let status else { return nil }
        return status.isLinked ? .up : .down
    }

    func batteryLevels(for device: AudioDevice) -> BatteryLevels? {
        guard DJIMicDetection.isDJIWirelessMicReceiver(device),
              let status,
              status.isLinked,
              let percent = status.estimatedPercent else {
            return nil
        }
        return BatteryLevels(
            microphone: percent,
            isMicrophoneCharging: status.isCharging,
            isMicrophoneLow: status.isLow
        )
    }

    // MARK: - Background USB reader

    private final class Worker: @unchecked Sendable {
        private static let vendorID = 0x2CA3
        private static let productID = 0x4011
        private static let interfaceNumber = 6
        private static let pipeAddress = 0x86
        /// Brief RF drops shorter than this keep the microphone active.
        private static let offGrace: TimeInterval = 3
        /// Without status packets for this long, fail open to unknown.
        private static let staleAfter: TimeInterval = 3

        private let onChange: @MainActor @Sendable (DJITransmitterStatus?) -> Void
        private let lock = NSLock()
        private var isWanted = false
        private var thread: Thread?
        private var published: DJITransmitterStatus??

        init(onChange: @escaping @MainActor @Sendable (DJITransmitterStatus?) -> Void) {
            self.onChange = onChange
        }

        func setWanted(_ wanted: Bool) {
            lock.lock()
            defer { lock.unlock() }
            isWanted = wanted
            guard wanted, thread == nil else { return }
            let thread = Thread { [self] in run() }
            thread.name = "DJI Mic USB monitor"
            thread.qualityOfService = .utility
            self.thread = thread
            thread.start()
        }

        private func shouldContinue() -> Bool {
            lock.lock()
            defer { lock.unlock() }
            guard thread === Thread.current else { return false }
            if !isWanted {
                thread = nil
                published = nil
            }
            return isWanted
        }

        private func publish(_ status: DJITransmitterStatus?) {
            lock.lock()
            let changed = thread === Thread.current && published != .some(status)
            if changed { published = .some(status) }
            lock.unlock()
            guard changed else { return }
            Task { @MainActor [onChange] in onChange(status) }
        }

        private var lastPublishedIsOff: Bool {
            lock.lock()
            defer { lock.unlock() }
            if case .some(.some(let status)) = published { return !status.isLinked }
            return false
        }

        private func run() {
            var isFirstSession = true
            var silentSessions = 0
            while shouldContinue() {
                let heardStatus = listen(isFirstSession: isFirstSession)
                isFirstSession = false
                silentSessions = heardStatus ? 0 : silentSessions + 1
                if silentSessions >= 3 { publish(nil) }
                if shouldContinue() { Thread.sleep(forTimeInterval: 2) }
            }
        }

        private func listen(isFirstSession: Bool) -> Bool {
            let matching = IOUSBHostInterface.__createMatchingDictionary(
                withVendorID: Self.vendorID as NSNumber,
                productID: Self.productID as NSNumber,
                bcdDevice: nil,
                interfaceNumber: Self.interfaceNumber as NSNumber,
                configurationValue: 1,
                interfaceClass: nil,
                interfaceSubclass: nil,
                interfaceProtocol: nil,
                speed: nil,
                productIDArray: nil
            ).takeRetainedValue()
            let service = IOServiceGetMatchingService(kIOMainPortDefault, matching)
            guard service != 0 else { return false }
            defer { IOObjectRelease(service) }
            // Non-seizing open so macOS accessoryd continues sharing interface 6.
            guard let interface = try? IOUSBHostInterface(
                __ioService: service,
                options: [],
                queue: nil,
                interestHandler: nil
            ) else { return false }
            defer { interface.destroy() }
            guard let pipe = try? interface.copyPipe(withAddress: Self.pipeAddress),
                  let buffer = NSMutableData(length: 1024) else {
                return false
            }

            var feed = DJIReceiverFeed()
            var heardStatus = false
            var lastStatusAt = Date()
            // Report an already-off transmitter immediately on startup; only
            // debounce drops from a live linked transmitter.
            var offSince: Date? = (isFirstSession || lastPublishedIsOff) ? .distantPast : nil

            while shouldContinue() {
                var count = 0
                do {
                    try pipe.__sendIORequest(with: buffer, bytesTransferred: &count, completionTimeout: 1)
                } catch {
                    // kIOReturnTimeout (0xE00002D6) on a quiet second is normal.
                    guard UInt32(truncatingIfNeeded: (error as NSError).code) == 0xE000_02D6 else {
                        return heardStatus
                    }
                }
                let now = Date()
                if count > 0, feed.consume(Data(referencing: buffer).prefix(count)) {
                    heardStatus = true
                    lastStatusAt = now
                    if feed.status?.isLinked == false {
                        offSince = offSince ?? now
                        if now.timeIntervalSince(offSince ?? now) >= Self.offGrace {
                            publish(feed.status)
                        }
                    } else {
                        offSince = nil
                        publish(feed.status)
                    }
                } else if now.timeIntervalSince(lastStatusAt) > Self.staleAfter {
                    publish(nil)
                }
            }
            return heardStatus
        }
    }
}
