nonisolated protocol AirportRepository: Sendable {
    func searchAirports(matching query: String) async throws -> [Airport]
}
