func acceptedRSSI(raw: Int, error: Error?) -> Int? {
    // Unavailable or failed measurements must not look like a nearby device.
    guard error == nil, raw < 0 else { return nil }
    return raw
}
