nonisolated struct Airport: Equatable, Identifiable, Sendable {
    let id: String
    let name: String
    let municipality: String
    let countryCode: String
    let iataCode: String?
    let latitude: Double
    let longitude: Double
}
