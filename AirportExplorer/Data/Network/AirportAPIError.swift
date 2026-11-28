nonisolated enum AirportAPIError: Error, Equatable, Sendable {
    case invalidURL
    case invalidResponse
    case httpStatus(Int)
    case transport
    case decoding
}
