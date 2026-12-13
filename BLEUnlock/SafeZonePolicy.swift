struct SafeZone: Codable, Equatable {
    let latitude: Double
    let longitude: Double
    let accuracy: Double
    let radius: Double
    let lockInside: Bool
    let keepUnlocked: Bool

    init(latitude: Double, longitude: Double, accuracy: Double, radius: Double = 200,
         lockInside: Bool = false, keepUnlocked: Bool = false) {
        self.latitude = latitude
        self.longitude = longitude
        self.accuracy = accuracy
        self.radius = radius
        self.lockInside = lockInside
        self.keepUnlocked = keepUnlocked
    }

    init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        latitude = try fields.decode(Double.self, forKey: .latitude)
        longitude = try fields.decode(Double.self, forKey: .longitude)
        accuracy = try fields.decode(Double.self, forKey: .accuracy)
        radius = try fields.decode(Double.self, forKey: .radius)
        lockInside = try fields.decode(Bool.self, forKey: .lockInside)
        // Original v1 records lack this opt-in. Explicit null and wrong types are invalid.
        keepUnlocked = fields.contains(.keepUnlocked) ? try fields.decode(Bool.self, forKey: .keepUnlocked) : false
    }

    var isValid: Bool {
        (-90...90).contains(latitude) && (-180...180).contains(longitude)
            && (50...2000).contains(radius) && accuracy >= 0 && accuracy <= radius
            && !(lockInside && keepUnlocked)
    }
}

enum ZoneStatus: Equatable {
    case unconfigured, checking, denied, timedOut, unavailable, uncertain, inside, outside, invalid
}

enum SafeZonePolicy {
    static let maxAge: Double = 120

    static func fresh(timestamp: Double, now: Double) -> Bool {
        let age = now - timestamp
        return age.isFinite && age >= 0 && age < maxAge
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
}
