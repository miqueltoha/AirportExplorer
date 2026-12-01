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

        let airportDTOs: [AirportDTO]

        do {
            airportDTOs = try await apiClient.searchAirports(matching: query)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as AirportAPIError {
            throw map(error)
        } catch {
            throw AirportSearchError.unknown
        }

        try Task.checkCancellation()

        let airports = airportDTOs.compactMap { $0.toDomain() }
        await cache.insert(airports, for: query)

        try Task.checkCancellation()
        return airports
    }

    private func map(_ error: AirportAPIError) -> AirportSearchError {
        switch error {
        case .transport:
            .connectivity
        case .httpStatus:
            .serviceUnavailable
        case .invalidResponse, .decoding:
            .invalidData
        case .invalidURL:
            .unknown
        }
    }
}
