import CoreMediaIO
import Foundation

/// Tells whether any camera is in use, and when that changes. ``CameraActivity`` provides it;
/// tests use a fake.
@MainActor
public protocol CameraActivityMonitoring: AnyObject {
    /// Whether any app is using a camera right now.
    var isCameraInUse: Bool { get }
    /// Called on the main thread when ``isCameraInUse`` changes.
    var onChange: ((Bool) -> Void)? { get set }
}

/// Watches whether any camera is in use, by any app, through CoreMediaIO's public property
/// `kCMIODevicePropertyDeviceIsRunningSomewhere`.
///
/// It reads only whether a video device is running, never a picture, so it needs no camera
/// permission. Event-driven, without polling: it listens for that property on every video device
/// and for changes of the device list (cameras plugged in or out, an iPhone camera appearing).
@MainActor
public final class CameraActivity: CameraActivityMonitoring {
    public private(set) var isCameraInUse = false {
        didSet { if isCameraInUse != oldValue { onChange?(isCameraInUse) } }
    }
    public var onChange: ((Bool) -> Void)?

    private var listeners: [CMIOObjectID: CMIOObjectPropertyListenerBlock] = [:]
    private var deviceListListener: CMIOObjectPropertyListenerBlock?

    /// Starts watching.
    public init() {
        let listener: CMIOObjectPropertyListenerBlock = { [weak self] _, _ in
            MainActor.assumeIsolated { self?.devicesChanged() }
        }
        var address = Self.address(kCMIOHardwarePropertyDevices)
        if CMIOObjectAddPropertyListenerBlock(CMIOObjectID(kCMIOObjectSystemObject), &address, .main, listener) == 0 {
            deviceListListener = listener
        }
        devicesChanged()
    }

    isolated deinit {
        for (device, listener) in listeners {
            var address = Self.address(kCMIODevicePropertyDeviceIsRunningSomewhere)
            CMIOObjectRemovePropertyListenerBlock(device, &address, .main, listener)
        }
        if let deviceListListener {
            var address = Self.address(kCMIOHardwarePropertyDevices)
            CMIOObjectRemovePropertyListenerBlock(CMIOObjectID(kCMIOObjectSystemObject), &address, .main, deviceListListener)
        }
    }

    /// Listens on devices that appeared, forgets the ones that are gone, and updates the state.
    private func devicesChanged() {
        let devices = Set(Self.videoDevices())
        for gone in Set(listeners.keys).subtracting(devices) {
            var address = Self.address(kCMIODevicePropertyDeviceIsRunningSomewhere)
            if let listener = listeners.removeValue(forKey: gone) {
                CMIOObjectRemovePropertyListenerBlock(gone, &address, .main, listener)
            }
        }
        for new in devices.subtracting(listeners.keys) {
            let listener: CMIOObjectPropertyListenerBlock = { [weak self] _, _ in
                MainActor.assumeIsolated { self?.update() }
            }
            var address = Self.address(kCMIODevicePropertyDeviceIsRunningSomewhere)
            if CMIOObjectAddPropertyListenerBlock(new, &address, .main, listener) == 0 {
                listeners[new] = listener
            }
        }
        update()
    }

    private func update() {
        isCameraInUse = listeners.keys.contains(where: Self.isRunning)
    }

    // MARK: CoreMediaIO

    private nonisolated static func address(_ selector: Int) -> CMIOObjectPropertyAddress {
        CMIOObjectPropertyAddress(mSelector: CMIOObjectPropertySelector(selector),
                                  mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
                                  mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain))
    }

    private nonisolated static func videoDevices() -> [CMIOObjectID] {
        var address = address(kCMIOHardwarePropertyDevices)
        let system = CMIOObjectID(kCMIOObjectSystemObject)
        var size: UInt32 = 0
        guard CMIOObjectGetPropertyDataSize(system, &address, 0, nil, &size) == 0, size > 0 else { return [] }
        var devices = [CMIOObjectID](repeating: 0, count: Int(size) / MemoryLayout<CMIOObjectID>.size)
        var used: UInt32 = 0
        guard CMIOObjectGetPropertyData(system, &address, 0, nil, size, &used, &devices) == 0 else { return [] }
        return Array(devices.prefix(Int(used) / MemoryLayout<CMIOObjectID>.size))
    }

    private nonisolated static func isRunning(_ device: CMIOObjectID) -> Bool {
        var address = address(kCMIODevicePropertyDeviceIsRunningSomewhere)
        var running: UInt32 = 0
        var used: UInt32 = 0
        let result = CMIOObjectGetPropertyData(device, &address, 0, nil, UInt32(MemoryLayout<UInt32>.size), &used, &running)
        return result == 0 && running != 0
    }
}
