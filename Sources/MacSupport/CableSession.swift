import Foundation
#if SWIFT_PACKAGE
import GamepadCore
#endif

/// Transport readiness is independent of game-output permissions and the saved input mode.
/// Output is initialized only after the phone's validated layout arrives.
public enum ConnectionReadiness {
    public static func canConnect(transport: LinkTransport, pairingCode: String,
                                  selectedPhone: String?, manualAddress: Bool, wirelessHost: String) -> Bool {
        if transport == .usb { return true }
        guard WirelessSettings.validCode(pairingCode) else { return false }
        if let selectedPhone, !selectedPhone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return true }
        return transport == .wifi && manualAddress && !wirelessHost.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

public struct HostUpdate {
    public let message: String
    public let connected: Bool
    public let state: GamepadState
    public let frames: UInt64
    public var interpretedInput = "No input"
    public var finished = false
    public var layout: ControllerSnapshot?
}

/// One serial worker owns transport and HID writes. Stop interrupts blocking reads.
public final class CableSession {
    public static var gamepadAuthorized: Bool { VirtualGamepadOutput.hasEntitlement }
    private let lock = NSLock()
    private var stopped = false
    private var suspended = false
    private var setupStage: SetupStage?
    public func setSetupStage(_ stage: SetupStage) {
        lock.lock(); setupStage = stage; lock.unlock()
    }
    private var currentSetupStage: SetupStage? {
        lock.lock(); defer { lock.unlock() }; return setupStage
    }
    private var outputPaused = false
    public func setOutputPaused(_ paused: Bool) {
        lock.lock(); outputPaused = paused; lock.unlock()
    }
    private var isOutputPaused: Bool {
        lock.lock(); defer { lock.unlock() }; return outputPaused
    }
    private var commandBytes = Data()
    public func sendLayoutCommand(_ command: LayoutCommand) throws {
        let bytes = try command.encode()
        lock.lock(); defer { lock.unlock() }
        guard commandBytes.isEmpty else { throw LinkError.message("A layout change is already sending") }
        commandBytes = bytes
    }
    private func nextCommandBytes() -> Data {
        lock.lock(); defer { lock.unlock() }
        // Keep each batch bounded; BluetoothLink fragments at the negotiated MTU.
        // Tiny 64-byte writes each waited for a BLE response even for a select command.
        let part = Data(commandBytes.prefix(512)); commandBytes.removeFirst(part.count); return part
    }
    private var socket: InputLink?
    private let queue = DispatchQueue(label: "gamepad.cable", qos: .userInteractive)
    private let transport: LinkTransport
    private let wirelessHost: String
    private let pairingCode: String
    private let mode: OutputMode
    private let serial: String?
    private var globalInput: Bool
    private var targetPID: Int32?
    private let update: (HostUpdate) -> Void
    public var diagnostics: ((UsageMetric, Double?) -> Void)?
    private var connectOverride: (() throws -> StreamSocket)?
    private var outputOverride: (() throws -> GamepadOutput)?

    public init(mode: OutputMode, transport: LinkTransport = .usb, wirelessHost: String = "", pairingCode: String = "", serial: String? = nil, targetPID: Int32? = nil, globalInput: Bool = false, update: @escaping (HostUpdate) -> Void) {
        self.transport = transport; self.wirelessHost = wirelessHost; self.pairingCode = pairingCode
        self.mode = mode; self.serial = serial; self.targetPID = targetPID; self.globalInput = globalInput; self.update = update
    }
    convenience init(transport: LinkTransport = .usb, connect: @escaping () throws -> StreamSocket, output: @escaping () throws -> GamepadOutput, update: @escaping (HostUpdate) -> Void) {
        self.init(mode: .monitor, transport: transport, update: update)
        connectOverride = connect; outputOverride = output
    }
    private var pendingTarget: (pid: Int32?, global: Bool)?
    public func setInputTarget(pid: Int32?, global: Bool) {
        lock.lock(); pendingTarget = (pid, global); lock.unlock()
    }
    private func takeInputTarget() -> (pid: Int32?, global: Bool)? {
        lock.lock(); defer { lock.unlock() }
        let value = pendingTarget; pendingTarget = nil; return value
    }
    public func start() { queue.async { self.run() } }
    public func stop() {
        lock.lock(); stopped = true; socket?.interrupt(); lock.unlock()
    }
    /// Keep the output device and connection intent across Mac sleep. Interrupting
    /// the transport releases held input; wake retries with a fresh handshake.
    public func suspend() {
        lock.lock(); suspended = true; commandBytes.removeAll(); socket?.interrupt(); lock.unlock()
    }
    public func resume() {
        lock.lock(); suspended = false; lock.unlock()
    }
    private var isSuspended: Bool { lock.lock(); defer { lock.unlock() }; return suspended }
    private var isStopped: Bool { lock.lock(); defer { lock.unlock() }; return stopped }
    private func announce(_ message: String, state: GamepadState = .neutral, frames: UInt64 = 0, connected: Bool = false, finished: Bool = false) {
        update(HostUpdate(message: message, connected: connected, state: state, frames: frames, finished: finished))
    }
    /// Local-only connection diagnostics, bounded to 64 KiB. No input values or pairing codes.
    private func traceConnection(_ message: String) {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("gamepad-connection-timing.log")
        let data = Data("\(Date()) [\(transport.rawValue)] \(message)\n".utf8)
        if let handle = try? FileHandle(forWritingTo: url) {
            defer { try? handle.close() }
            if let size = try? handle.seekToEnd(), size > 65_536 {
                try? handle.truncate(atOffset: 0); try? handle.seek(toOffset: 0)
            }
            try? handle.write(contentsOf: data)
        } else { try? data.write(to: url) }
    }
    private func run() {
        var output: GamepadOutput
        do {
            if let outputOverride { output = try outputOverride() }
            // No output is enabled until the validated phone document arrives.
            else { output = MonitorOutput() }
        }
        catch { announce(error.localizedDescription, finished: true); return }
        var activeMode = mode
        var activeGamepad = GamepadProfile()
        var activeStyle: PadStyle = .xbox
        var appliedLayout: LocalLayout?
        var outputFailure: String?
        var endMessage = "Stopped; controls released"
        defer {
            lock.lock(); stopped = true; lock.unlock()
            output.close(); diagnostics?(.connectionStopped, nil); announce(endMessage, finished: true)
        }
        var lastDisconnect: TimeInterval?
        var initialFailures = 0
        var hasConnected = false
        while !isStopped {
            if isSuspended {
                Thread.sleep(forTimeInterval: 0.1)
                continue
            }
            let attemptStart = ProcessInfo.processInfo.systemUptime
            var phase = "connecting"
            var didConnect = false
            var lastTimingSample: TimeInterval = 0
            diagnostics?(.connectionAttempt, nil)
            do {
                let stream: InputLink
                if let connectOverride { stream = try connectOverride() }
                else { stream = try connectTransport() }
                lock.lock(); socket = stream; let cancelled = stopped || suspended; lock.unlock()
                defer { stream.interrupt(); lock.lock(); socket = nil; lock.unlock() }
                if cancelled { continue }
                if let wifi = stream as? WiFiLink { try wifi.prepare() }
                if let bluetooth = stream as? BluetoothLink { try bluetooth.prepare() }
                try stream.write(StateFrame.hello)
                var sentSetupStage: SetupStage?
                var sequence = SequenceGuard()
                var count: UInt64 = 0
                var layoutReceiver = LayoutTelemetryReceiver()
                var phoneLayout: ControllerSnapshot?
                var stateDeadline = ProcessInfo.processInfo.systemUptime + 3
                var lastRumble = RumbleFrame()
                var lastRumbleSent: TimeInterval = 0
                while !isStopped {
                    guard !isSuspended else { throw LinkError.message("Mac asleep; controls released") }
                    if let target = takeInputTarget() {
                        targetPID = target.pid; globalInput = target.global
                        if activeMode == .keyboardMouse, let layout = appliedLayout {
                            try output.reset(); output.close()
                            do {
                                output = try KeyboardMouseOutput(profile: layout.keyboardProfile, targetPID: targetPID, global: globalInput)
                                outputFailure = nil
                            } catch {
                                output = MonitorOutput(); outputFailure = "Input unavailable: " + error.localizedDescription
                            }
                        }
                    }
                    let command = nextCommandBytes()
                    if !command.isEmpty { try stream.write(command) }
                    if let stage = currentSetupStage, stage != sentSetupStage, stage != .play || count > 0 {
                        try stream.write(stage.encode()); sentSetupStage = stage
                    }
                    phase = "reading controller heartbeat"
                    let remaining = stateDeadline - ProcessInfo.processInfo.systemUptime
                    guard remaining > 0 else { throw LinkError.message("Controller heartbeat timed out; controls released") }
                    let data = try stream.readExactly(StateFrame.byteCount, timeout: remaining)
                    if data[5] == 3 {
                        let bytes = Array(data)
                        let number = (0..<4).reduce(UInt32(0)) { $0 | UInt32(bytes[8 + $1]) << (8 * $1) }
                        try sequence.accept(number)
                        phase = "applying layout metadata"
                        if let snapshot = try layoutReceiver.accept(data) {
                            phoneLayout = snapshot
                            let resolved = snapshot.layout
                            if appliedLayout.map({ !resolved.hasSameOutputConfiguration(as: $0) }) ?? true {
                                try output.reset()
                                if mode != .monitor {
                                    let existingGamepad = output as? VirtualGamepadOutput
                                    let keepDevice = existingGamepad != nil && resolved.effectiveInputType == .gamepad && activeStyle == resolved.effectiveControllerStyle
                                    if !keepDevice { output.close() }
                                    activeMode = resolved.effectiveInputType == .gamepad ? .gamepad : .keyboardMouse
                                    activeGamepad = resolved.gamepadProfile
                                    activeStyle = resolved.effectiveControllerStyle
                                    do {
                                        if keepDevice, let existingGamepad { try existingGamepad.updateProfile(activeGamepad) }
                                        else if activeMode == .gamepad { output = try VirtualGamepadOutput(profile: activeGamepad, style: activeStyle) }
                                        else { output = try KeyboardMouseOutput(profile: resolved.keyboardProfile, targetPID: targetPID, global: globalInput) }
                                        outputFailure = nil
                                    } catch {
                                        output = MonitorOutput(); outputFailure = "Input unavailable: " + error.localizedDescription
                                    }
                                }
                            }
                            appliedLayout = resolved
                        }
                        continue
                    }
                    let paused = isOutputPaused
                    if data[5] == 2 {
                        let pointer = try PointerFrame(data: data)
                        try sequence.accept(pointer.sequence)
                        if paused { try output.reset() } else { try output.pointer(pointer) }
                        continue
                    }
                    let processingStart = ProcessInfo.processInfo.systemUptime
                    let frame = try StateFrame(data: data)
                    try sequence.accept(frame.sequence)
                    stateDeadline = ProcessInfo.processInfo.systemUptime + 0.25
                    phase = "submitting game output"
                    if paused || frame.state.isPaused { try output.reset() }
                    else { try output.submit(frame.state) }
                    let outputDuration = ProcessInfo.processInfo.systemUptime - processingStart
                    if outputDuration > 0.05 { traceConnection("Slow game output: \(Int(outputDuration * 1000)) ms") }
                    phase = "sending feedback"
                    let rumble = paused || frame.state.isPaused ? RumbleFrame() : (output as? VirtualGamepadOutput)?.currentRumble() ?? RumbleFrame()
                    let now = ProcessInfo.processInfo.systemUptime
                    if rumble != lastRumble || (rumble != RumbleFrame() && now - lastRumbleSent > 0.2) {
                        try stream.write(rumble.data); lastRumble = rumble; lastRumbleSent = now
                    }
                    if !didConnect {
                        traceConnection("Connected")
                        didConnect = true
                        hasConnected = true
                        initialFailures = 0
                        diagnostics?(.connectionConnected, nil)
                        diagnostics?(.connectTime, (now - attemptStart) * 1000)
                        if let disconnected = lastDisconnect { diagnostics?(.reconnectTime, (now - disconnected) * 1000) }
                        lastDisconnect = nil
                    }
                    if now - lastTimingSample >= 1 {
                        lastTimingSample = now
                        diagnostics?(.inputProcessingTime, (now - processingStart) * 1000)
                    }
                    count += 1
                    // Enter play only after authenticated controller traffic has arrived.
                    // Send the same transition to the phone before reporting success to the Mac UI.
                    if currentSetupStage == .play && sentSetupStage != .play {
                        try stream.write(SetupStage.play.encode())
                        sentSetupStage = .play
                    }
                    let status = outputFailure ?? (paused || frame.state.isPaused ? "Layout editing · output paused" :
                        (output as? KeyboardMouseOutput)?.statusDescription ?? (mode == .monitor ? "\(transport.rawValue) connected · monitor only" : "\(transport.rawValue) connected · HID output active"))
                    var event = HostUpdate(message: status, connected: true, state: frame.state, frames: count)
                    event.layout = phoneLayout
                    event.interpretedInput = paused ? "Editing · input paused" : (output as? KeyboardMouseOutput)?.interpretedInput ?? (activeMode == .gamepad ? activeGamepad.summary(frame.state) : "See controller indicators below")
                    update(event)
                }
            } catch {
                if !isStopped && !isSuspended {
                    traceConnection("Connection ended during \(phase): \(error.localizedDescription)")
                    diagnostics?(didConnect ? .connectionDisconnected : .connectionFailed, nil)
                    if didConnect { lastDisconnect = ProcessInfo.processInfo.systemUptime }
                }
                lock.lock(); commandBytes.removeAll(); lock.unlock()
                do { try output.reset() }
                catch { endMessage = "Output failed; restart required: \(error.localizedDescription)"; return }
                if !isStopped && !isSuspended && !hasConnected && transport != .usb {
                    initialFailures += 1
                    if initialFailures >= 2 {
                        endMessage = error.localizedDescription
                        return
                    }
                }
                announce(isSuspended ? "Mac asleep · reconnecting after wake" : error.localizedDescription)
            }
            // Interruptible retry backoff; never runs on the UI thread.
            for _ in 0..<10 { if isStopped { break }; Thread.sleep(forTimeInterval: 0.1) }
        }
    }
    private func connectTransport() throws -> InputLink {
        if transport == .usb { return try connectUSB() }
        guard WirelessSettings.validCode(pairingCode) else { throw LinkError.message("Enter the six-digit pairing code shown on the iPhone") }
        if transport == .bluetooth {
            guard wirelessHost.hasPrefix("ble:"), let id = UUID(uuidString: String(wirelessHost.dropFirst(4))) else { throw LinkError.message("Find and select your iPhone for Bluetooth") }
            return BluetoothLink(code: pairingCode, deviceID: id) { [weak self] message in
                guard let self, !self.isStopped, !self.isSuspended else { return }
                self.announce(message)
            }
        }
        guard !wirelessHost.trimmingCharacters(in: .whitespaces).isEmpty else { throw LinkError.message("Enter the iPhone Wi-Fi address") }
        return WiFiLink(host: wirelessHost.trimmingCharacters(in: .whitespaces), code: pairingCode)
    }
    private func connectUSB() throws -> StreamSocket {
        let devices = try USBMux.devices().filter { serial == nil || $0.serial == serial }
        guard !devices.isEmpty else { throw LinkError.message("Waiting for USB iPhone. Connect a data cable and trust this Mac.") }
        guard devices.count == 1 else { throw LinkError.message("Multiple USB devices found. Disconnect the others or use --device UDID in the CLI.") }
        return try USBMux.connect(device: devices[0], port: StateFrame.port)
    }
}
