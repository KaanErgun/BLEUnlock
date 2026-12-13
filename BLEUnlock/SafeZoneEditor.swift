import Cocoa
import Combine
import CoreLocation
import SwiftUI

extension AppDelegate {
    @objc func showZoneEditor() {
        guard #available(macOS 12, *) else { return }
        NSApp.activate(ignoringOtherApps: true)
        if let window = zoneWindow {
            window.makeKeyAndOrderFront(nil)
            return
        }
        let editor = ZoneEditorModel(app: self)
        let controller = NSHostingController(rootView: SafeZoneEditor(model: editor))
        let window = NSWindow(contentViewController: controller)
        window.title = t("zone_title")
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.isReleasedWhenClosed = false
        window.delegate = editor
        window.setContentSize(controller.view.fittingSize)
        window.center()
        zoneWindow = window
        safeZone.editorChanged = { [weak editor] in editor?.objectWillChange.send() }
        window.makeKeyAndOrderFront(nil)
    }
}

extension SafeZoneMonitor {
    var summary: String {
        if zone?.lockInside == true { return t("zone_normal") }
        switch status {
        case .unconfigured: return t("zone_setup")
        case .inside: return keepsUnlocked ? t("zone_keep_active") : t("zone_paused")
        case .outside: return t("zone_outside")
        case .checking: return t("zone_checking")
        case .denied, .timedOut, .invalid, .unavailable, .uncertain: return t("zone_uncertain")
        }
    }
}

@available(macOS 12, *)
private final class ZoneEditorModel: NSObject, ObservableObject, NSWindowDelegate {
    unowned let app: AppDelegate
    @Published var center: SafeZone?
    @Published var radius: Double
    @Published var lockInside: Bool {
        didSet {
            if lockInside {
                keepUnlocked = false
                keepDisplayAwake = false
            }
        }
    }
    @Published var keepUnlocked: Bool
    @Published var keepDisplayAwake: Bool
    @Published var locating = false
    @Published var errorMessage: String?
    var monitor: SafeZoneMonitor { app.safeZone }

    init(app: AppDelegate) {
        self.app = app
        center = app.safeZone.zone
        radius = app.safeZone.zone?.radius ?? 200
        lockInside = app.safeZone.zone?.lockInside ?? false
        // Only a new draft starts with location access selected. Saving requires consent.
        keepUnlocked = app.safeZone.zone?.keepUnlocked ?? !app.safeZone.invalidRecord
        keepDisplayAwake = app.safeZone.zone?.keepDisplayAwake ?? false
        super.init()
    }

    var draft: SafeZone? {
        guard let center = center else { return nil }
        return SafeZone(latitude: center.latitude, longitude: center.longitude, accuracy: center.accuracy,
                        radius: radius, lockInside: lockInside, keepUnlocked: !lockInside && keepUnlocked,
                        keepDisplayAwake: !lockInside && keepDisplayAwake)
    }

    var keepWarning: String {
        let warning = t("zone_keep_warning")
        if app.ble.unlockRSSI == app.ble.UNLOCK_DISABLED || app.prefs.bool(forKey: "wakeWithoutUnlocking") {
            return t("zone_keep_blocked") + "\n\n" + warning
        }
        return warning
    }

    var message: String? {
        if let errorMessage = errorMessage { return errorMessage }
        if let draft = draft, !draft.isValid { return t("zone_precise") }
        if center == nil && monitor.invalidRecord { return t("zone_invalid") }
        if monitor.zone != nil && !lockInside && !locating {
            if monitor.status == .timedOut { return t("zone_timeout") }
            if monitor.status == .denied { return t("zone_denied") }
            if monitor.status == .unavailable && monitor.zone?.lockInside == false { return t("zone_unavailable") }
        }
        return nil
    }

    func locate() {
        errorMessage = nil
        locating = true
        monitor.useCurrentLocation { [weak self] sample, status in
            guard let self = self else { return }
            self.locating = false
            guard let sample = sample else {
                // A failed retry must not let Save commit a previous center by mistake.
                self.center = nil
                switch status {
                case .denied: self.errorMessage = t("zone_denied")
                case .timedOut: self.errorMessage = t("zone_timeout")
                default: self.errorMessage = t("zone_unavailable")
                }
                return
            }
            self.center = SafeZone(latitude: sample.coordinate.latitude, longitude: sample.coordinate.longitude,
                                   accuracy: sample.horizontalAccuracy)
        }
    }

    func save(_ zone: SafeZone?) {
        do {
            try monitor.save(zone)
            app.zoneWindow?.close()
        } catch {
            errorMessage = t("zone_invalid")
        }
    }

    func windowWillClose(_ notification: Notification) {
        monitor.editorChanged = nil
        monitor.cancelCapture()
        app.zoneWindow = nil
    }
}

@available(macOS 12, *)
private struct SafeZoneEditor: View {
    @ObservedObject var model: ZoneEditorModel
    @State private var confirmRemoval = false
    @State private var confirmKeepUnlocked = false
    private var monitor: SafeZoneMonitor { model.monitor }

    private var keepUnlockedOption: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle(isOn: $model.keepUnlocked) {
                Text(t("zone_keep")).font(.headline).frame(maxWidth: .infinity, alignment: .leading)
            }
            .toggleStyle(.switch)
            .accessibilityLabel(t("zone_keep"))
            if model.keepUnlocked {
                Label {
                    Text(model.keepWarning).fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundColor(.orange)
                }
            } else {
                Text(t("zone_keep_off")).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                Image(systemName: "location.circle.fill")
                    .font(.system(size: 38)).foregroundColor(.accentColor).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(t("zone_center")).font(.headline)
                    if let center = model.center {
                        Text(verbatim: String(format: "%.5f°, %.5f°", center.latitude, center.longitude))
                            .monospacedDigit().textSelection(.enabled)
                        (Text(t("zone_accuracy")) + Text(verbatim: String(format: "  ±%.0f m", ceil(center.accuracy))))
                            .foregroundColor(.secondary).font(.callout)
                    }
                }
                Spacer()
                if model.locating { ProgressView().controlSize(.small) }
                let locate = Button(model.locating ? t("zone_checking") : t("zone_use"), action: model.locate)
                    .disabled(model.locating).controlSize(.large)
                if model.center == nil {
                    locate.buttonStyle(.borderedProminent)
                } else {
                    locate.buttonStyle(.bordered)
                }
            }
            .frame(minHeight: 58)
            if let message = model.message {
                Label(message, systemImage: "exclamationmark.triangle")
                    .foregroundColor(.orange).fixedSize(horizontal: false, vertical: true)
            }
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label(t("zone_radius"), systemImage: "scope").font(.headline)
                    Spacer()
                    Text(verbatim: "\(Int(model.radius)) m").font(.headline.monospacedDigit())
                    Stepper(t("zone_radius"), value: $model.radius, in: 50...2000, step: 50).labelsHidden()
                }
                HStack {
                    Text(verbatim: "50 m")
                    Slider(value: $model.radius, in: 50...2000, step: 50) { Text(t("zone_radius")) }
                        .labelsHidden()
                    Text(verbatim: "2 km")
                }
                .font(.caption).foregroundColor(.secondary)
                Divider()
                Toggle(isOn: $model.lockInside) {
                    Text(t("zone_lock")).font(.headline).frame(maxWidth: .infinity, alignment: .leading)
                }.toggleStyle(.switch).accessibilityLabel(t("zone_lock"))
                Text(t("zone_help")).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
                if !model.lockInside {
                    Divider()
                    keepUnlockedOption
                    Divider()
                    Toggle(isOn: $model.keepDisplayAwake) {
                        Text(t("zone_display")).font(.headline).frame(maxWidth: .infinity, alignment: .leading)
                    }.toggleStyle(.switch).accessibilityLabel(t("zone_display"))
                    Text(model.keepDisplayAwake ? t("zone_display_on") : t("zone_display_help"))
                        .foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(16)
            .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
            if monitor.zone != nil || monitor.invalidRecord {
                HStack {
                    Image(systemName: "location").foregroundColor(.accentColor)
                    if monitor.status == .inside {
                        Text(t("zone_inside")).fontWeight(.semibold)
                    } else {
                        Text(monitor.summary)
                    }
                    Spacer()
                    if let distance = monitor.distance, distance.isFinite,
                       let location = monitor.location, monitor.status != .unavailable {
                        Text(t("zone_distance")) + Text(verbatim: String(format: "  %.0f ± %.0f m", distance, location.horizontalAccuracy))
                    }
                }
                .font(.callout).monospacedDigit()
                if model.app.deferredDeparture != nil {
                    Text(t("zone_warning")).foregroundColor(.orange).fixedSize(horizontal: false, vertical: true)
                }
            }
            Label(t("zone_privacy"), systemImage: "lock.shield")
                .foregroundColor(.secondary).font(.callout).fixedSize(horizontal: false, vertical: true)
            Divider()
            HStack {
                if monitor.zone != nil || monitor.invalidRecord {
                    Button(t("zone_remove"), role: .destructive) { confirmRemoval = true }
                        .disabled(model.locating)
                        .alert(t("zone_confirm"), isPresented: $confirmRemoval) {
                            Button(t("cancel"), role: .cancel) {}
                            Button(t("zone_remove"), role: .destructive) { model.save(nil) }
                        } message: { Text(t("zone_warning")) }
                }
                Spacer()
                Button(t("cancel")) { model.app.zoneWindow?.close() }.keyboardShortcut(.cancelAction)
                Button(t("rule_save")) {
                    guard let draft = model.draft, draft.isValid else { return }
                    if draft.requiresUnlockConfirmation(replacing: monitor.zone) {
                        confirmKeepUnlocked = true
                    } else {
                        model.save(draft)
                    }
                }
                .disabled(model.locating || model.draft?.isValid != true || model.draft == monitor.zone)
                .keyboardShortcut(.defaultAction)
                .alert(t("zone_keep_confirm"), isPresented: $confirmKeepUnlocked) {
                    Button(t("cancel"), role: .cancel) {}
                    Button(t("zone_keep"), role: .destructive) {
                        guard let draft = model.draft, draft.isValid else { return }
                        model.save(draft)
                    }
                } message: { Text(model.keepWarning) }
            }
        }
        .padding(20)
        .frame(width: 540)
        .fixedSize(horizontal: false, vertical: true)
    }
}
