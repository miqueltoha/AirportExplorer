nonisolated enum AirportSearchError: Error, Equatable, Sendable {
    case connectivity
    case serviceUnavailable
    case invalidData
    case unknown
}
