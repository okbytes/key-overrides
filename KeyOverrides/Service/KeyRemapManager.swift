import AppKit
import IOKit
import IOKit.hidsystem
import Observation
import ServiceManagement
import XPC
import os

/// Keeps the keyboard helper configured and reports its health. See docs/key-remap.md#the-helper.
@MainActor
@Observable
final class KeyRemapManager {
    enum Status: Equatable {
        case off
        case driverMissing
        case needsApproval
        case helperUnreachable
        case driverNotRunning
        case driverUnsupported
        case noBuiltInKeyboard
        case keyboardInUse
        case needsInputMonitoring
        case starting
        case active
    }

    private typealias HelperReply = Result<KeyRemapHelperInterface.Status, any Error>

    /// Consecutive failed exchanges before the helper counts as unreachable rather than starting.
    private static let unreachableAfter = 3

    private(set) var status: Status = .off

    @ObservationIgnored private var overrides = KeyOverrides()
    /// Runs only while a key is overridden.
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var session: XPCSession?
    /// Bumped per session, so a late reply or cancellation from an old one can't touch the new one.
    @ObservationIgnored private var sessionGeneration = 0
    @ObservationIgnored private var awaitingSince: ContinuousClock.Instant?
    @ObservationIgnored private var failedExchanges = 0
    /// False while fast user switching has another account at the keyboard.
    @ObservationIgnored private var userSessionActive = true
    /// Whether the last apply took Caps Lock over, so a latched one is cleared once, not each time.
    @ObservationIgnored private var hadCapsLock = false
    @ObservationIgnored private let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "com.okbytes.key-overrides", category: "key-remap")

    private let label = KeyRemapHelperInterface.label(
        appBundleIdentifier: Bundle.main.bundleIdentifier ?? "com.okbytes.key-overrides")
    private var service: SMAppService {
        .daemon(plistName: label + ".plist")
    }

    /// Login Items & Extensions holds both approvals: the helper, and the driver extension.
    static func openLoginItemsSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }

    static func showHelperInInputMonitoring() {
        let helper = Bundle.main.bundleURL.appending(path: "Contents/Helpers/KeyOverridesHelper")
        NSWorkspace.shared.activateFileViewerSelecting([helper])
        NSWorkspace.shared.open(
            URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent")!)
    }

    static func openDriverDownload() {
        NSWorkspace.shared.open(
            URL(string: "https://github.com/pqrs-org/Karabiner-DriverKit-VirtualHIDDevice/releases")!)
    }

    func start(_ overrides: KeyOverrides) {
        observeUserSession()
        update(overrides)
    }

    func update(_ overrides: KeyOverrides) {
        self.overrides = overrides
        apply()
    }

    /// Hands the keyboard back: the helper releases it as soon as the session closes.
    func stop() {
        stopTimer()
        closeSession()
    }

    /// The helper serves every account, so the keyboard goes back while another one is at it.
    private func observeUserSession() {
        let changes = [
            (NSWorkspace.sessionDidResignActiveNotification, false),
            (NSWorkspace.sessionDidBecomeActiveNotification, true)
        ]
        for (name, active) in changes {
            // Never removed: the manager lives as long as the app does.
            NSWorkspace.shared.notificationCenter.addObserver(
                forName: name, object: nil, queue: .main
            ) { [weak self] _ in
                Task { @MainActor in self?.userSessionChanged(active: active) }
            }
        }
    }

    private func userSessionChanged(active: Bool) {
        userSessionActive = active
        apply()
    }

    private var configuration: KeyRemapConfiguration {
        // Read per tick, so flipping it in System Settings reaches the helper within a second.
        overrides.configuration(
            functionKeysAreStandard: UserDefaults.standard.bool(forKey: "com.apple.keyboard.fnState"))
    }

    /// Turning every override off only closes the session; the helper then releases and exits.
    private func apply() {
        let configuration = configuration
        let hasCapsLock = userSessionActive && configuration.capsLockModifiers != nil
        if hasCapsLock, !hadCapsLock { Self.clearCapsLockLatch() }
        hadCapsLock = hasCapsLock
        guard userSessionActive, !configuration.isOff else {
            stopTimer()
            closeSession()
            status = .off
            return
        }
        startTimer()
        healthCheck()
    }

    private func startTimer() {
        guard timer == nil else { return }
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.healthCheck() }
        }
        // Recovery, not latency: tolerance lets the kernel coalesce the idle wakeup.
        timer.tolerance = 0.2
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    /// Drops an active Caps Lock latch once when seizing Caps Lock so typing isn't stuck uppercase.
    private static func clearCapsLockLatch() {
        let service = IOServiceGetMatchingService(
            kIOMainPortDefault, IOServiceMatching("IOHIDSystem"))
        guard service != 0 else { return }
        defer { IOObjectRelease(service) }
        var connection: io_connect_t = 0
        guard
            IOServiceOpen(
                service, mach_task_self_, UInt32(kIOHIDParamConnectType), &connection)
                == KERN_SUCCESS
        else { return }
        defer { IOServiceClose(connection) }
        var latched = false
        guard
            IOHIDGetModifierLockState(connection, Int32(kIOHIDCapsLockState), &latched)
                == KERN_SUCCESS, latched
        else { return }
        _ = IOHIDSetModifierLockState(connection, Int32(kIOHIDCapsLockState), false)
    }

    /// One-second watchdog while a key is bound: registers, connects, re-sends, refreshes status.
    private func healthCheck() {
        let configuration = configuration
        guard userSessionActive, !configuration.isOff else { return }
        guard FileManager.default.isExecutableFile(atPath: KeyRemapHelperInterface.driverDaemonPath)
        else {
            closeSession()
            status = .driverMissing
            return
        }
        switch service.status {
        case .enabled:
            break
        case .requiresApproval:
            closeSession()
            status = .needsApproval
            return
        default:
            register()
            return
        }
        if status == .needsApproval || status == .off { status = .starting }
        if let awaitingSince {
            guard ContinuousClock.now - awaitingSince >= .seconds(3) else { return }
            closeSession()
            exchangeFailed()
        }
        guard let session = session ?? openSession() else {
            exchangeFailed()
            return
        }
        // Sent every tick, not once: a helper launchd restarted starts with nothing applied.
        send(configuration, on: session)
    }

    private func register() {
        do {
            try service.register()
        } catch {
            // Expected until the user approves it: the registration stands and awaits that.
            logger.info("helper registration pending: \(error.localizedDescription)")
        }
        status = service.status == .requiresApproval ? .needsApproval : .starting
    }

    // MARK: - Session

    private func openSession() -> XPCSession? {
        sessionGeneration += 1
        let generation = sessionGeneration
        do {
            let session = try XPCSession(
                machService: label, options: .privileged,
                requirement: .isFromSameTeam(andMatchesSigningIdentifier: label)
            ) { [weak self] _ in
                Task { @MainActor in self?.sessionEnded(generation) }
            }
            self.session = session
            return session
        } catch {
            logger.error("helper connection failed: \(error.localizedDescription)")
            return nil
        }
    }

    private func send(_ configuration: KeyRemapConfiguration, on session: XPCSession) {
        let generation = sessionGeneration
        let reply: @Sendable (HelperReply) -> Void = { [weak self] result in
            Task { @MainActor in self?.received(result, generation: generation) }
        }
        do {
            awaitingSince = .now
            try session.send(configuration, replyHandler: reply)
        } catch {
            closeSession()
            exchangeFailed()
        }
    }

    private func received(_ result: HelperReply, generation: Int) {
        guard generation == sessionGeneration, session != nil else { return }
        awaitingSince = nil
        switch result {
        case .success(let helperStatus):
            failedExchanges = 0
            status = Self.status(from: helperStatus)
        case .failure(let error):
            logger.error("helper exchange failed: \(error.localizedDescription)")
            closeSession()
            exchangeFailed()
        }
    }

    /// Only a run of failures means unreachable; one is a helper launchd is still starting.
    private func exchangeFailed() {
        failedExchanges += 1
        status = failedExchanges >= Self.unreachableAfter ? .helperUnreachable : .starting
    }

    private static func status(from helper: KeyRemapHelperInterface.Status) -> Status {
        if !helper.driverInstalled { return .driverMissing }
        if helper.driverVersionMismatched || helper.clientProtocolRejected { return .driverUnsupported }
        if !helper.daemonReachable || !helper.driverActivated || !helper.driverConnected {
            return .driverNotRunning
        }
        if helper.seizedKeyboards > 0 { return .active }
        if !helper.virtualKeyboardReady { return .starting }
        switch helper.seizeFailure {
        case KeyRemapHelperInterface.seizeNotPermitted: return .needsInputMonitoring
        case KeyRemapHelperInterface.seizeExclusiveAccess: return .keyboardInUse
        default: return helper.builtInKeyboards == 0 ? .noBuiltInKeyboard : .starting
        }
    }

    private func sessionEnded(_ generation: Int) {
        guard generation == sessionGeneration else { return }
        awaitingSince = nil
        session = nil
    }

    private func closeSession() {
        awaitingSince = nil
        sessionGeneration += 1
        session?.cancel(reason: "Key Overrides no longer needs the keyboard")
        session = nil
    }
}
