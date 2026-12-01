import Testing
@testable import AirportExplorer

struct DefaultAirportRepositoryTests {
    @Test
    func `Repository fetches maps and caches results on cache miss`() async throws {
        let dto = AirportDTO.fixture()
        let client = MockAirportAPIClient(result: .success([dto]))
        let cache = AirportSearchCache()
        let sut = DefaultAirportRepository(
            apiClient: client,
            cache: cache
        )

        let firstResult = try await sut.searchAirports(matching: "Barcelona")
        let secondResult = try await sut.searchAirports(matching: "barcelona")

        #expect(firstResult == [dto.toDomain()].compactMap { $0 })
        #expect(secondResult == firstResult)
        #expect(await client.receivedQueries == ["Barcelona"])
    }

    @Test
    func `Repository returns cached results without calling API`() async throws {
        let cachedAirport = Airport.dataFixture()
        let client = MockAirportAPIClient(result: .failure(.unexpectedRequest))
        let cache = AirportSearchCache()
        await cache.insert([cachedAirport], for: "Madrid")
        let sut = DefaultAirportRepository(
            apiClient: client,
            cache: cache
        )

        let result = try await sut.searchAirports(matching: "Madrid")

        #expect(result == [cachedAirport])
        #expect(await client.receivedQueries.isEmpty)
    }

    @Test
    func `Repository maps transport error to connectivity`() async {
        let sut = makeRepository(error: .transport)

        await #expect(throws: AirportSearchError.connectivity) {
            try await sut.searchAirports(matching: "London")
        }
    }

    @Test
    func `Repository maps HTTP error to unavailable service`() async {
        let sut = makeRepository(error: .httpStatus(503))

        await #expect(throws: AirportSearchError.serviceUnavailable) {
            try await sut.searchAirports(matching: "London")
        }
    }

    @Test
    func `Repository maps decoding error to invalid data`() async {
        let sut = makeRepository(error: .decoding)

        await #expect(throws: AirportSearchError.invalidData) {
            try await sut.searchAirports(matching: "London")
        }
    }

    private func makeRepository(
        error: AirportAPIError
    ) -> DefaultAirportRepository {
        DefaultAirportRepository(
            apiClient: FailingAirportAPIClient(error: error),
            cache: AirportSearchCache()
        )
    }
}

private struct FailingAirportAPIClient: AirportAPIClient {
    let error: AirportAPIError

    func searchAirports(matching query: String) async throws -> [AirportDTO] {
        throw error
    }
}

private actor MockAirportAPIClient: AirportAPIClient {
    enum Error: Swift.Error {
        case unexpectedRequest
    }

    enum Result: Sendable {
        case success([AirportDTO])
        case failure(Error)
    }

    private(set) var receivedQueries: [String] = []
    private let result: Result

    init(result: Result) {
        self.result = result
    }

    func searchAirports(matching query: String) async throws -> [AirportDTO] {
        receivedQueries.append(query)

        switch result {
        case .success(let airportDTOs):
            return airportDTOs
        case .failure(let error):
            throw error
        }
    }
}
