nonisolated enum AirportSearchState: Equatable, Sendable {
    case idle
    case loading
    case results([Airport])
    case empty
    case failure
}
