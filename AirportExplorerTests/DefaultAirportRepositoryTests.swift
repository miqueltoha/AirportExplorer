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

        #expect(firstResult == [dto.toDomain()])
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
