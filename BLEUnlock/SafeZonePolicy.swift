struct SafeZone: Codable, Equatable {
    let latitude: Double
    let longitude: Double
    let accuracy: Double
    let radius: Double
    let lockInside: Bool
    let keepUnlocked: Bool
    let keepDisplayAwake: Bool

    init(latitude: Double, longitude: Double, accuracy: Double, radius: Double = 200,
         lockInside: Bool = false, keepUnlocked: Bool = false, keepDisplayAwake: Bool = false) {
        self.latitude = latitude
        self.longitude = longitude
        self.accuracy = accuracy
        self.radius = radius
        self.lockInside = lockInside
        self.keepUnlocked = keepUnlocked
        self.keepDisplayAwake = keepDisplayAwake
    }

    init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        latitude = try fields.decode(Double.self, forKey: .latitude)
        longitude = try fields.decode(Double.self, forKey: .longitude)
        accuracy = try fields.decode(Double.self, forKey: .accuracy)
        radius = try fields.decode(Double.self, forKey: .radius)
        lockInside = try fields.decode(Bool.self, forKey: .lockInside)
        // Missing opt-ins default to off for older v1 records. Explicit null and wrong types are invalid.
        keepUnlocked = fields.contains(.keepUnlocked) ? try fields.decode(Bool.self, forKey: .keepUnlocked) : false
        keepDisplayAwake = fields.contains(.keepDisplayAwake)
            ? try fields.decode(Bool.self, forKey: .keepDisplayAwake) : false
    }

    func requiresUnlockConfirmation(replacing saved: SafeZone?) -> Bool {
        guard keepUnlocked else { return false }
        guard let saved = saved, saved.isValid, saved.keepUnlocked else { return true }
        return latitude != saved.latitude || longitude != saved.longitude || radius != saved.radius
    }

    var isValid: Bool {
        (-90...90).contains(latitude) && (-180...180).contains(longitude)
            && (50...2000).contains(radius) && accuracy >= 0 && accuracy <= radius
            && !(lockInside && (keepUnlocked || keepDisplayAwake))
    }
}

enum ZoneStatus: Equatable {
    case unconfigured, checking, denied, timedOut, unavailable, uncertain, inside, outside, invalid
}

enum SafeZonePolicy {
    static let maxAge: Double = 120
    static let maxActionAge: Double = 10
    static let displayIdleLimit: Double = 2 * 60

    static func fresh(timestamp: Double, now: Double) -> Bool {
        let age = now - timestamp
        return age.isFinite && age >= 0 && age < maxAge
    }

    // Choosing a new center and opening a session require a more recent measurement.
    static func freshForAction(age: Double, after delay: Double = 0) -> Bool {
        age >= 0 && delay >= 0 && age + delay <= maxActionAge
    }

    static func status(zone: SafeZone, distance: Double, accuracy: Double,
                       timestamp: Double, now: Double) -> ZoneStatus {
        guard zone.isValid else { return .invalid }
        guard distance.isFinite, distance >= 0, accuracy.isFinite, accuracy >= 0,
              fresh(timestamp: timestamp, now: now) else { return .unavailable }
        // The entire horizontal accuracy circle must fit to suppress locking.
        if distance + accuracy <= zone.radius { return .inside }
        if distance - accuracy > zone.radius { return .outside }
        return .uncertain
    }

    static func suppressesLock(zone: SafeZone?, status: ZoneStatus) -> Bool {
        guard let zone = zone, zone.isValid else { return false }
        return status == .inside && !zone.lockInside
    }

    static func keepsUnlocked(zone: SafeZone?, status: ZoneStatus) -> Bool {
        zone?.keepUnlocked == true && suppressesLock(zone: zone, status: status)
    }

    static func keepsDisplayAwake(zone: SafeZone?, status: ZoneStatus) -> Bool {
        zone?.keepDisplayAwake == true && suppressesLock(zone: zone, status: status)
    }
}
