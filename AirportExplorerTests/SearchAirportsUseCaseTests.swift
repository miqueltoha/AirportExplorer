import Testing
@testable import AirportExplorer

struct SearchAirportsUseCaseTests {
    @Test
    func `Execute trims query and returns repository results`() async throws {
        let airports = [Airport.fixture()]
        let repository = MockAirportRepository(result: .success(airports))
        let sut = SearchAirportsUseCase(repository: repository)

        let result = try await sut.execute(query: "  Barcelona  ")

        #expect(result == airports)
        #expect(await repository.receivedQueries == ["Barcelona"])
    }

    @Test
    func `Execute with blank query returns empty results without searching`() async throws {
        let repository = MockAirportRepository(result: .success([Airport.fixture()]))
        let sut = SearchAirportsUseCase(repository: repository)

        let result = try await sut.execute(query: "   \n  ")

        #expect(result.isEmpty)
        #expect(await repository.receivedQueries.isEmpty)
    }

    @Test
    func `Execute propagates repository errors`() async {
        let repository = MockAirportRepository(result: .failure(.unavailable))
        let sut = SearchAirportsUseCase(repository: repository)

        await #expect(throws: MockAirportRepository.Error.unavailable) {
            try await sut.execute(query: "Madrid")
        }
    }
}

private actor MockAirportRepository: AirportRepository {
    enum Error: Swift.Error {
        case unavailable
    }

    enum Result: Sendable {
        case success([Airport])
        case failure(Error)
    }

    private(set) var receivedQueries: [String] = []
    private let result: Result

    init(result: Result) {
        self.result = result
    }

    func searchAirports(matching query: String) async throws -> [Airport] {
        receivedQueries.append(query)

        switch result {
        case .success(let airports):
            return airports
        case .failure(let error):
            throw error
        }
    }
}

private extension Airport {
    nonisolated static func fixture(
        id: String = "LEBL",
        name: String = "Josep Tarradellas Barcelona-El Prat Airport",
        municipality: String = "Barcelona",
        countryCode: String = "ES",
        iataCode: String? = "BCN",
        latitude: Double = 41.2971,
        longitude: Double = 2.0785
    ) -> Airport {
        Airport(
            id: id,
            name: name,
            municipality: municipality,
            countryCode: countryCode,
            iataCode: iataCode,
            latitude: latitude,
            longitude: longitude
        )
    }
}
