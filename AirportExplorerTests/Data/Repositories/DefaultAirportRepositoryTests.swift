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
    func `Repository uses city main airport when API returns no airports`() async throws {
        let city = AirportDTO.fixture(
            id: "barcelona",
            type: "city",
            code: "BCN",
            name: "Barcelona",
            cityName: nil,
            mainAirportName: "Barcelona-El Prat Airport"
        )
        let client = MockAirportAPIClient(result: .success([city]))
        let sut = DefaultAirportRepository(
            apiClient: client,
            cache: AirportSearchCache()
        )

        let result = try await sut.searchAirports(matching: "Barcelona")

        #expect(result == [city.mainAirportToDomain()].compactMap { $0 })
    }

    @Test
    func `Repository prefers real airports over city fallback`() async throws {
        let airport = AirportDTO.fixture()
        let city = AirportDTO.fixture(
            id: "barcelona",
            type: "city",
            code: "BCN",
            name: "Barcelona",
            cityName: nil,
            mainAirportName: "Barcelona-El Prat Airport"
        )
        let client = MockAirportAPIClient(result: .success([city, airport]))
        let sut = DefaultAirportRepository(
            apiClient: client,
            cache: AirportSearchCache()
        )

        let result = try await sut.searchAirports(matching: "Barcelona")

        #expect(result == [airport.toDomain()].compactMap { $0 })
    }

    @Test
    func `Repository keeps city fallback beside airports from other cities`() async throws {
        let barcelona = AirportDTO.fixture(
            id: "barcelona",
            type: "city",
            code: "BCN",
            name: "Barcelona",
            cityName: nil,
            mainAirportName: "Barcelona-El Prat Airport"
        )
        let istanbul = AirportDTO.fixture(
            id: "LTFM",
            code: "IST",
            name: "Istanbul New Airport",
            countryCode: "TR",
            cityName: "Istanbul",
            longitude: 28.7427,
            latitude: 41.2608
        )
        let client = MockAirportAPIClient(
            result: .success([barcelona, istanbul])
        )
        let sut = DefaultAirportRepository(
            apiClient: client,
            cache: AirportSearchCache()
        )

        let result = try await sut.searchAirports(matching: "Prat")

        #expect(result.first == barcelona.mainAirportToDomain())
        #expect(result.last == istanbul.toDomain())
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
