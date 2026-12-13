import CoreLocation
import Foundation

// Keep permission prompts confined to an explicit request from the editor.
protocol ZoneSource: AnyObject {
    var authorized: Bool { get }
    var received: ((CLLocation?) -> Void)? { get set }
    var authorizationChanged: (() -> Void)? { get set }
    func request(mayPrompt: Bool)
    func stop()
}

final class MacZoneSource: NSObject, ZoneSource, CLLocationManagerDelegate {
    private var manager: CLLocationManager?
    private var requesting = false
    private var pendingPermission = false
    var received: ((CLLocation?) -> Void)?
    var authorizationChanged: (() -> Void)?

    var authorized: Bool {
        if #available(macOS 11, *) { return manager?.authorizationStatus == .authorized }
        return false
    }

    func request(mayPrompt: Bool) {
        guard #available(macOS 12, *) else { return }
        if manager == nil {
            let source = CLLocationManager()
            manager = source
            source.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
            source.delegate = self
        }
        guard let manager = manager, !requesting, !pendingPermission else { return }
        switch manager.authorizationStatus {
        case .authorized:
            requesting = true
            manager.requestLocation()
        case .notDetermined where mayPrompt:
            pendingPermission = true
            manager.requestWhenInUseAuthorization()
        default:
            received?(nil)
        }
    }

    func stop() {
        requesting = false
        pendingPermission = false
        manager?.delegate = nil
        manager?.stopUpdatingLocation()
        manager = nil
    }

    @available(macOS 11, *)
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard self.manager === manager else { return }
        if manager.authorizationStatus == .notDetermined && pendingPermission { return }
        pendingPermission = false
        if !authorized {
            requesting = false
            manager.stopUpdatingLocation()
        }
        authorizationChanged?()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard self.manager === manager, requesting else { return }
        requesting = false
        received?(locations.last)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        guard self.manager === manager, requesting else { return }
        requesting = false
        received?(nil)
    }
}

final class SafeZoneMonitor {
    enum CaptureResult: Equatable {
        case located(CLLocation), denied, timedOut, unavailable
    }

    private let prefs: UserDefaults
    private let source: ZoneSource
    private let now: () -> Date
    private let requestTimeout: TimeInterval
    private var requestTimer: Timer?
    private var refreshTimer: Timer?
    private var expiryTimer: Timer?
    private var capture: ((CaptureResult) -> Void)?
    private var suspended = true
    private var sampleCutoff = Date.distantPast
    private var failure: ZoneStatus?
    private(set) var invalidRecord = false
    private(set) var zone: SafeZone?
    private(set) var location: CLLocation?
    var changed: (() -> Void)?
    var editorChanged: (() -> Void)?

    init(prefs: UserDefaults = .standard, source: ZoneSource = MacZoneSource(),
         requestTimeout: TimeInterval = 30,
         now: @escaping () -> Date = Date.init) {
        self.prefs = prefs
        self.source = source
        self.requestTimeout = requestTimeout
        self.now = now
        do { zone = try SafeZoneStore.load(from: prefs) }
        catch { invalidRecord = true }
        source.received = { [weak self] sample in self?.receive(sample) }
        source.authorizationChanged = { [weak self] in
            guard let self = self, self.tracking || self.capture != nil else { return }
            if self.source.authorized {
                if self.failure == .denied {
                    // A cached fix obtained while permission was absent is not a new grant.
                    self.sampleCutoff = max(self.sampleCutoff, self.now())
                }
                self.failure = nil
                self.request(mayPrompt: false)
            } else {
                self.receive(nil)
            }
        }
    }

    private var tracking: Bool { !suspended && zone?.lockInside == false }

    var distance: Double? {
        guard let zone = zone, let location = location else { return nil }
        return location.distance(from: CLLocation(latitude: zone.latitude, longitude: zone.longitude))
    }

    var status: ZoneStatus {
        if invalidRecord { return .invalid }
        guard let zone = zone else { return .unconfigured }
        guard tracking else { return .unavailable }
        if failure == .timedOut { return .timedOut }
        guard source.authorized else { return .denied }
        guard let sample = location, let distance = distance else { return failure ?? .checking }
        return SafeZonePolicy.status(zone: zone, distance: distance, accuracy: sample.horizontalAccuracy,
                                     timestamp: sample.timestamp.timeIntervalSince1970,
                                     now: now().timeIntervalSince1970)
    }

    var suppressesLock: Bool { SafeZonePolicy.suppressesLock(zone: zone, status: status) }
    var keepsUnlocked: Bool { SafeZonePolicy.keepsUnlocked(zone: zone, status: status) }
    var keepsDisplayAwake: Bool { SafeZonePolicy.keepsDisplayAwake(zone: zone, status: status) }

    var canUnlockHere: Bool { canUnlockHere(after: 0) }

    func canUnlockHere(after delay: TimeInterval) -> Bool {
        guard keepsUnlocked, let sample = location else { return false }
        return SafeZonePolicy.freshForAction(age: now().timeIntervalSince(sample.timestamp), after: delay)
    }

    func refreshForUnlock() {
        guard tracking, zone?.keepUnlocked == true, requestTimer == nil, capture == nil else { return }
        request(mayPrompt: false)
    }

    var keepAwakeSeconds: TimeInterval {
        guard keepsDisplayAwake, let sample = location else { return 0 }
        let timestamp = sample.timestamp.timeIntervalSince1970
        let instant = now().timeIntervalSince1970
        guard SafeZonePolicy.fresh(timestamp: timestamp, now: instant) else { return 0 }
        return SafeZonePolicy.maxAge - (instant - timestamp)
    }

    func resume() {
        guard suspended else { return }
        if sampleCutoff != .distantPast { sampleCutoff = max(sampleCutoff, now()) }
        suspended = false
        configure()
    }

    func suspend() {
        sampleCutoff = max(sampleCutoff, now())
        suspended = true
        stop()
        let waiting = capture
        capture = nil
        waiting?(.unavailable)
        publish()
    }

    func useCurrentLocation(_ completion: @escaping (CaptureResult) -> Void) {
        guard !suspended else { completion(.unavailable); return }
        capture = completion
        request(mayPrompt: true)
    }

    private func request(mayPrompt: Bool) {
        // The initial authorization callback can remain undetermined indefinitely.
        // A delegate notification or scheduled refresh must not extend the deadline.
        if requestTimer == nil || mayPrompt {
            requestTimer?.invalidate()
            let timer = Timer(timeInterval: requestTimeout, repeats: false) { [weak self] timer in
                guard let self = self, self.requestTimer === timer else { return }
                // Drop the manager and its pending flags so a retry starts cleanly.
                self.source.stop()
                self.receive(nil, timedOut: true)
            }
            requestTimer = timer
            RunLoop.main.add(timer, forMode: .common)
        }
        source.request(mayPrompt: mayPrompt)
    }

    func cancelCapture() {
        capture = nil
        if !tracking { stop() }
    }

    func save(_ value: SafeZone?) throws {
        try SafeZoneStore.save(value, to: prefs)
        guard try SafeZoneStore.load(from: prefs) == value else { throw CocoaError(.fileWriteUnknown) }
        zone = value
        invalidRecord = false
        configure()
    }

    private func configure() {
        refreshTimer?.invalidate()
        refreshTimer = nil
        if tracking {
            // A one-shot request each minute leaves room for a retry before expiry.
            let timer = Timer(timeInterval: 60, repeats: true) { [weak self] _ in
                self?.request(mayPrompt: false)
            }
            refreshTimer = timer
            RunLoop.main.add(timer, forMode: .common)
            request(mayPrompt: false)
        } else {
            stop()
        }
        publish()
    }

    private func stop() {
        requestTimer?.invalidate()
        requestTimer = nil
        refreshTimer?.invalidate()
        refreshTimer = nil
        expiryTimer?.invalidate()
        expiryTimer = nil
        source.stop()
        location = nil
        failure = nil
    }

    private func accepts(_ sample: CLLocation, at instant: Date, forCapture: Bool) -> Bool {
        guard source.authorized, CLLocationCoordinate2DIsValid(sample.coordinate),
              sample.horizontalAccuracy.isFinite, sample.horizontalAccuracy >= 0,
              SafeZonePolicy.fresh(timestamp: sample.timestamp.timeIntervalSince1970,
                                   now: instant.timeIntervalSince1970),
              !forCapture || SafeZonePolicy.freshForAction(age: instant.timeIntervalSince(sample.timestamp))
        else { return false }

        if sample.timestamp > sampleCutoff { return true }
        // Equal timestamps are safe only for a repeat of the same live measurement.
        guard sample.timestamp == sampleCutoff, let current = location else { return false }
        return sample.coordinate.latitude == current.coordinate.latitude
            && sample.coordinate.longitude == current.coordinate.longitude
            && sample.horizontalAccuracy == current.horizontalAccuracy
    }

    private func receive(_ sample: CLLocation?, timedOut: Bool = false) {
        guard !suspended, tracking || capture != nil else { return }
        requestTimer?.invalidate()
        requestTimer = nil
        let waiting = capture
        capture = nil
        let instant = now()
        if let sample = sample, accepts(sample, at: instant, forCapture: waiting != nil) {
            // A duplicate must never move the original expiry deadline.
            if sample.timestamp > sampleCutoff {
                sampleCutoff = sample.timestamp
                location = sample
                failure = nil
                expiryTimer?.invalidate()
                let remaining = SafeZonePolicy.maxAge - instant.timeIntervalSince(sample.timestamp)
                let timer = Timer(timeInterval: remaining, repeats: false) { [weak self] timer in
                    guard let self = self, self.expiryTimer === timer else { return }
                    self.expiryTimer = nil
                    self.location = nil
                    self.failure = .unavailable
                    self.publish()
                }
                expiryTimer = timer
                RunLoop.main.add(timer, forMode: .common)
            }
            waiting?(.located(sample))
        } else {
            // Neither a failed request nor a contradictory fix may revive cached authority.
            sampleCutoff = max(sampleCutoff, instant)
            expiryTimer?.invalidate()
            expiryTimer = nil
            location = nil
            if timedOut {
                failure = .timedOut
                waiting?(.timedOut)
            } else if !source.authorized {
                failure = .denied
                waiting?(.denied)
            } else {
                failure = .unavailable
                waiting?(.unavailable)
            }
        }
        publish()
    }

    private func publish() {
        changed?()
        editorChanged?()
    }

    deinit {
        requestTimer?.invalidate()
        refreshTimer?.invalidate()
        expiryTimer?.invalidate()
        source.stop()
    }
}
