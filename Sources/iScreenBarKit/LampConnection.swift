import Foundation
import IOKit.hid

/// The transport underneath ``LampDevice``: opens the lamp's HID interface, writes output reports
/// and delivers input reports. Separated from ``LampDevice`` so that tests can replace the
/// hardware with a fake.
@MainActor
protocol LampConnection: AnyObject {
    /// Looks for an attached lamp and opens it. Returns false when no lamp is attached or it
    /// cannot be opened. `onReport` receives every input report on the main thread until
    /// ``close()`` is called.
    func open(onReport: @escaping @MainActor ([UInt8]) -> Void) -> Bool

    /// Closes the connection. Safe to call when it is not open.
    func close()

    /// Writes one complete output report, report ID included. Returns false when the write fails
    /// or the connection is not open.
    func write(_ report: [UInt8]) -> Bool

    /// Starts reporting when a lamp is attached (`true`) or removed (`false`), on the main thread.
    /// Lamps attached before the call are not reported. Event-driven; nothing is polled.
    func watchAttachment(_ onChange: @escaping @MainActor (Bool) -> Void)
}

/// ``LampConnection`` over IOKit's HID manager, matching the lamp by USB vendor and product ID.
/// Input reports arrive through the main run loop.
@MainActor
final class IOKitLampConnection: LampConnection {
    private static let inputBufferSize = 64

    private var manager: IOHIDManager?
    private var device: IOHIDDevice?
    private var onReport: (@MainActor ([UInt8]) -> Void)?
    private let inputBuffer = UnsafeMutablePointer<UInt8>.allocate(capacity: inputBufferSize)

    private var notificationPort: IONotificationPortRef?
    private var attachedIterator: io_iterator_t = 0
    private var removedIterator: io_iterator_t = 0
    private var onAttachmentChange: (@MainActor (Bool) -> Void)?

    isolated deinit {
        close()
        stopWatchingAttachment()
        inputBuffer.deallocate()
    }

    func watchAttachment(_ onChange: @escaping @MainActor (Bool) -> Void) {
        stopWatchingAttachment()
        onAttachmentChange = onChange
        guard let port = IONotificationPortCreate(kIOMainPortDefault) else { return }
        notificationPort = port
        CFRunLoopAddSource(CFRunLoopGetMain(), IONotificationPortGetRunLoopSource(port).takeUnretainedValue(),
                           .commonModes)
        let context = Unmanaged.passUnretained(self).toOpaque()
        // IOKit delivers these through the main run loop. Each iterator must be drained to arm it.
        IOServiceAddMatchingNotification(port, kIOFirstMatchNotification, Self.lampMatching(), { context, iterator in
            drainIterator(iterator)
            guard let context else { return }
            let connection = Unmanaged<IOKitLampConnection>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { connection.onAttachmentChange?(true) }
        }, context, &attachedIterator)
        drainIterator(attachedIterator)
        IOServiceAddMatchingNotification(port, kIOTerminatedNotification, Self.lampMatching(), { context, iterator in
            drainIterator(iterator)
            guard let context else { return }
            let connection = Unmanaged<IOKitLampConnection>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { connection.onAttachmentChange?(false) }
        }, context, &removedIterator)
        drainIterator(removedIterator)
    }

    private func stopWatchingAttachment() {
        for iterator in [attachedIterator, removedIterator] where iterator != 0 {
            IOObjectRelease(iterator)
        }
        attachedIterator = 0
        removedIterator = 0
        if let notificationPort { IONotificationPortDestroy(notificationPort) }
        notificationPort = nil
        onAttachmentChange = nil
    }

    /// Matches the lamp's HID service in the IORegistry.
    private nonisolated static func lampMatching() -> CFMutableDictionary {
        let matching = IOServiceMatching(kIOHIDDeviceKey) as NSMutableDictionary
        matching[kIOHIDVendorIDKey] = LampProtocol.vendorID
        matching[kIOHIDProductIDKey] = LampProtocol.productID
        return matching
    }

    func open(onReport: @escaping @MainActor ([UInt8]) -> Void) -> Bool {
        close()
        let manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        let matching: [String: Any] = [
            kIOHIDVendorIDKey as String: LampProtocol.vendorID,
            kIOHIDProductIDKey as String: LampProtocol.productID
        ]
        IOHIDManagerSetDeviceMatching(manager, matching as CFDictionary)
        guard IOHIDManagerOpen(manager, IOOptionBits(kIOHIDOptionsTypeNone)) == kIOReturnSuccess else { return false }
        self.manager = manager
        guard let devices = IOHIDManagerCopyDevices(manager) as? Set<IOHIDDevice>,
              let device = devices.first else {
            close()
            return false
        }
        self.device = device
        self.onReport = onReport
        IOHIDDeviceScheduleWithRunLoop(device, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)
        IOHIDDeviceRegisterInputReportCallback(
            device, inputBuffer, Self.inputBufferSize,
            { context, _, _, _, _, report, length in
                guard let context else { return }
                let bytes = Array(UnsafeBufferPointer(start: report, count: length))
                let connection = Unmanaged<IOKitLampConnection>.fromOpaque(context).takeUnretainedValue()
                // The device is scheduled on the main run loop, so this runs on the main thread.
                MainActor.assumeIsolated { connection.onReport?(bytes) }
            },
            Unmanaged.passUnretained(self).toOpaque())
        return true
    }

    func close() {
        if let device {
            IOHIDDeviceUnscheduleFromRunLoop(device, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)
        }
        if let manager {
            IOHIDManagerClose(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        }
        device = nil
        manager = nil
        onReport = nil
    }

    func write(_ report: [UInt8]) -> Bool {
        guard let device, let reportID = report.first else { return false }
        let result = report.withUnsafeBufferPointer { bytes in
            IOHIDDeviceSetReport(device, kIOHIDReportTypeOutput, CFIndex(reportID), bytes.baseAddress!, bytes.count)
        }
        return result == kIOReturnSuccess
    }
}

/// Releases every service an IOKit iterator holds, which also arms it for the next notification.
private func drainIterator(_ iterator: io_iterator_t) {
    while case let service = IOIteratorNext(iterator), service != 0 {
        IOObjectRelease(service)
    }
}
