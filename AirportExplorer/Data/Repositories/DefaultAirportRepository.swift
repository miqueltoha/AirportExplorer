nonisolated final class DefaultAirportRepository: AirportRepository, Sendable {
    private let apiClient: any AirportAPIClient
    private let cache: AirportSearchCache

    init(
        apiClient: any AirportAPIClient,
        cache: AirportSearchCache
    ) {
        self.apiClient = apiClient
        self.cache = cache
    }

    func searchAirports(matching query: String) async throws -> [Airport] {
        try Task.checkCancellation()

        if let cachedAirports = await cache.airports(for: query) {
            try Task.checkCancellation()
            return cachedAirports
        }

        let airportDTOs = try await apiClient.searchAirports(matching: query)
        try Task.checkCancellation()

        let airports = airportDTOs.compactMap { $0.toDomain() }
        await cache.insert(airports, for: query)

        try Task.checkCancellation()
        return airports
    }
}
