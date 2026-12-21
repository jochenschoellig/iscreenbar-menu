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

    isolated deinit {
        close()
        inputBuffer.deallocate()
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
