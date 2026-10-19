func acceptedRSSI(raw: Int, error: Error?) -> Int? {
    return raw > 0 ? 0 : raw
}
