nonisolated enum AirportSearchState: Equatable, Sendable {
    case idle
    case loading(previousResults: [Airport])
    case results([Airport])
    case empty
    case failure(AirportSearchError, previousResults: [Airport])

    var airports: [Airport] {
        switch self {
        case .loading(let airports), .results(let airports), .failure(_, let airports):
            airports
        case .idle, .empty:
            []
        }
    }
}
