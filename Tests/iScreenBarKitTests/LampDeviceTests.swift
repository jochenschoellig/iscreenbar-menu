import Testing
@testable import iScreenBarKit

/// A lamp that exists only in memory: records written reports, can fail writes and can be
/// unplugged.
@MainActor
private final class FakeConnection: LampConnection {
    var isLampAttached = true
    var failingWrites = 0
    /// Delivered shortly after each status request, as the real lamp answers; nil for no answer.
    var statusReply: [UInt8]?
    private(set) var writtenReports: [[UInt8]] = []
    private(set) var openCount = 0
    private var onReport: (@MainActor ([UInt8]) -> Void)?
    private var onAttachmentChange: (@MainActor (Bool) -> Void)?

    func open(onReport: @escaping @MainActor ([UInt8]) -> Void) -> Bool {
        openCount += 1
        guard isLampAttached else { return false }
        self.onReport = onReport
        return true
    }

    func close() {
        onReport = nil
    }

    func write(_ report: [UInt8]) -> Bool {
        guard onReport != nil, isLampAttached else { return false }
        if failingWrites > 0 {
            failingWrites -= 1
            return false
        }
        writtenReports.append(report)
        if report == LampProtocol.outputReport(for: .requestStatus), let statusReply {
            Task { @MainActor in self.deliver(statusReply) }
        }
        return true
    }

    func deliver(_ report: [UInt8]) {
        onReport?(report)
    }

    func watchAttachment(_ onChange: @escaping @MainActor (Bool) -> Void) {
        onAttachmentChange = onChange
    }

    /// Plugs the lamp in or out and reports it, as IOKit does.
    func simulateAttachment(_ isAttached: Bool) {
        isLampAttached = isAttached
        if !isAttached { onReport = nil }
        onAttachmentChange?(isAttached)
    }
}

/// A made-up status report with the given brightness.
private func statusReport(brightness: UInt8) -> [UInt8] {
    [0x02, 0xE1, 0x20, 0x0D, 0x00, 0x00, 0x01, 0x00, 0x0F, 0xA0, brightness, 0x0F, 0xA0, 0x00, 0x00]
}

@MainActor
struct LampDeviceTests {
    @Test func connectsWhenCreated() {
        let connection = FakeConnection()
        let lamp = LampDevice(connection: connection)
        #expect(lamp.isConnected)
        #expect(connection.openCount == 1)
    }

    @Test func sendWritesTheEncodedReport() {
        let connection = FakeConnection()
        let lamp = LampDevice(connection: connection)
        #expect(lamp.send(.brightness(percent: 50)))
        #expect(connection.writtenReports == [LampProtocol.outputReport(for: .brightness(percent: 50))])
    }

    @Test func aFailedWriteIsRetriedOnceAfterReconnecting() {
        let connection = FakeConnection()
        let lamp = LampDevice(connection: connection)
        connection.failingWrites = 1
        #expect(lamp.send(.power(on: true)))
        #expect(connection.openCount == 2)
        #expect(connection.writtenReports.count == 1)
    }

    @Test func givesUpAfterOneRetry() {
        let connection = FakeConnection()
        let lamp = LampDevice(connection: connection)
        connection.failingWrites = 2
        #expect(!lamp.send(.power(on: true)))
        #expect(connection.openCount == 2)
        #expect(connection.writtenReports.isEmpty)
    }

    @Test func withoutALampNothingIsSent() {
        let connection = FakeConnection()
        connection.isLampAttached = false
        let lamp = LampDevice(connection: connection)
        #expect(!lamp.isConnected)
        #expect(!lamp.send(.power(on: true)))
        #expect(connection.writtenReports.isEmpty)
    }

    @Test func connectsWhenTheLampIsPluggedInLater() {
        let connection = FakeConnection()
        connection.isLampAttached = false
        let lamp = LampDevice(connection: connection)
        connection.isLampAttached = true
        #expect(lamp.send(.videoMode(on: true)))
        #expect(lamp.isConnected)
    }

    @Test func statusReportsUpdateTheStatusOnlyWhenItChanges() {
        let connection = FakeConnection()
        let lamp = LampDevice(connection: connection)
        var received: [LampStatus] = []
        lamp.onStatusChange = { received.append($0) }

        connection.deliver(statusReport(brightness: 40))
        connection.deliver(statusReport(brightness: 40))
        connection.deliver(statusReport(brightness: 41))

        #expect(received.map(\.brightness) == [40, 41])
        #expect(lamp.status?.brightness == 41)
    }

    @Test func otherInputReportsAreIgnored() {
        let connection = FakeConnection()
        let lamp = LampDevice(connection: connection)
        connection.deliver([0x02, 0xE1, 0x21, 0x0D, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
        #expect(lamp.status == nil)
    }

    @Test func unpluggingClearsTheStatus() {
        let connection = FakeConnection()
        let lamp = LampDevice(connection: connection)
        connection.deliver(statusReport(brightness: 40))
        connection.isLampAttached = false
        #expect(!lamp.reconnect())
        #expect(lamp.status == nil)
        #expect(!lamp.isConnected)
    }

    @Test func fetchStatusReturnsTheLampsAnswer() async {
        let connection = FakeConnection()
        connection.statusReply = statusReport(brightness: 55)
        let lamp = LampDevice(connection: connection)
        let status = await lamp.fetchStatus()
        #expect(status?.brightness == 55)
        #expect(lamp.status?.brightness == 55)
    }

    @Test func fetchStatusReturnsAnUnchangedStatusToo() async {
        let connection = FakeConnection()
        connection.statusReply = statusReport(brightness: 55)
        let lamp = LampDevice(connection: connection)
        _ = await lamp.fetchStatus()
        var changes = 0
        lamp.onStatusChange = { _ in changes += 1 }
        let status = await lamp.fetchStatus()
        #expect(status?.brightness == 55)
        #expect(changes == 0)
    }

    @Test func fetchStatusGivesUpWhenTheLampDoesNotAnswer() async {
        let connection = FakeConnection()
        let lamp = LampDevice(connection: connection)
        #expect(await lamp.fetchStatus(timeout: .milliseconds(20)) == nil)
    }

    @Test func fetchStatusFailsAtOnceWithoutALamp() async {
        let connection = FakeConnection()
        connection.isLampAttached = false
        let lamp = LampDevice(connection: connection)
        #expect(await lamp.fetchStatus(timeout: .seconds(10)) == nil)
    }

    @Test func unpluggingIsReportedAndClearsTheStatus() {
        let connection = FakeConnection()
        let lamp = LampDevice(connection: connection)
        connection.deliver(statusReport(brightness: 40))
        var changes: [Bool] = []
        lamp.onConnectionChange = { changes.append($0) }
        connection.simulateAttachment(false)
        #expect(changes == [false])
        #expect(!lamp.isConnected)
        #expect(lamp.status == nil)
    }

    @Test func pluggingInConnectsAndIsReported() {
        let connection = FakeConnection()
        connection.isLampAttached = false
        let lamp = LampDevice(connection: connection)
        var changes: [Bool] = []
        lamp.onConnectionChange = { changes.append($0) }
        connection.simulateAttachment(true)
        #expect(changes == [true])
        #expect(lamp.isConnected)
        #expect(lamp.send(.power(on: true)))
    }

    @Test func anAttachEventWhileConnectedChangesNothing() {
        let connection = FakeConnection()
        let lamp = LampDevice(connection: connection)
        var changes: [Bool] = []
        lamp.onConnectionChange = { changes.append($0) }
        connection.simulateAttachment(true)
        #expect(changes.isEmpty)
        #expect(connection.openCount == 1)
    }

    @Test func aFailedSendAfterUnpluggingIsReportedOnce() {
        let connection = FakeConnection()
        let lamp = LampDevice(connection: connection)
        var changes: [Bool] = []
        lamp.onConnectionChange = { changes.append($0) }
        connection.isLampAttached = false
        #expect(!lamp.send(.power(on: true)))
        #expect(!lamp.send(.power(on: true)))
        #expect(changes == [false])
    }
}
