import Testing
@testable import AirportExplorer

@MainActor
struct AirportSearchViewModelTests {
    @Test
    func `Successful search transitions from loading to results`() async throws {
        let repository = ControlledAirportRepository()
        let sut = makeViewModel(repository: repository)
        let airport = Airport.dataFixture()

        sut.query = "Barcelona"
        await repository.waitUntilRequested("Barcelona")

        #expect(sut.state == .loading(previousResults: []))
        #expect(await repository.succeed([airport], for: "Barcelona"))

        try await waitUntil {
            sut.state == .results([airport])
        }
    }

    @Test
    func `Empty response transitions to empty state`() async throws {
        let repository = ControlledAirportRepository()
        let sut = makeViewModel(repository: repository)

        sut.query = "Unknown"
        await repository.waitUntilRequested("Unknown")
        #expect(await repository.succeed([], for: "Unknown"))

        try await waitUntil {
            sut.state == .empty
        }
    }

    @Test
    func `Repository error transitions to failure state`() async throws {
        let repository = ControlledAirportRepository()
        let sut = makeViewModel(repository: repository)

        sut.query = "Barcelona"
        await repository.waitUntilRequested("Barcelona")
        #expect(await repository.fail(.unavailable, for: "Barcelona"))

        try await waitUntil {
            sut.state == .failure(.unknown, previousResults: [])
        }
    }

    @Test
    func `New query cancels pending debounce`() async throws {
        let repository = ControlledAirportRepository()
        let sut = makeViewModel(
            repository: repository,
            debounceDuration: .seconds(60)
        )
        let airport = Airport.dataFixture()

        sut.query = "Madrid"
        sut.query = "Barcelona"
        sut.retry()

        await repository.waitUntilRequested("Barcelona")
        #expect(await repository.receivedQueries == ["Barcelona"])
        #expect(await repository.succeed([airport], for: "Barcelona"))

        try await waitUntil {
            sut.state == .results([airport])
        }
    }

    @Test
    func `Older response cannot replace latest search results`() async throws {
        let repository = ControlledAirportRepository()
        let sut = makeViewModel(repository: repository)
        let madrid = Airport.dataFixture(
            id: "LEMD",
            name: "Adolfo Suárez Madrid-Barajas Airport",
            municipality: "Madrid",
            iataCode: "MAD"
        )
        let barcelona = Airport.dataFixture()

        sut.query = "Madrid"
        await repository.waitUntilRequested("Madrid")

        sut.query = "Barcelona"
        await repository.waitUntilRequested("Barcelona")

        #expect(await repository.succeed([barcelona], for: "Barcelona"))
        try await waitUntil {
            sut.state == .results([barcelona])
        }

        #expect(await repository.succeed([madrid], for: "Madrid"))

        for _ in 0..<10 {
            await Task.yield()
        }

        #expect(sut.state == .results([barcelona]))
    }

    @Test
    func `New search keeps previous results while loading`() async throws {
        let repository = ControlledAirportRepository()
        let sut = makeViewModel(repository: repository)
        let barcelona = Airport.dataFixture()

        sut.query = "Barcelona"
        await repository.waitUntilRequested("Barcelona")
        #expect(await repository.succeed([barcelona], for: "Barcelona"))
        try await waitUntil {
            sut.state == .results([barcelona])
        }

        sut.query = "Madrid"
        await repository.waitUntilRequested("Madrid")

        #expect(sut.state == .loading(previousResults: [barcelona]))
    }

    private func makeViewModel(
        repository: ControlledAirportRepository,
        debounceDuration: Duration = .zero
    ) -> AirportSearchViewModel {
        AirportSearchViewModel(
            searchAirportsUseCase: SearchAirportsUseCase(
                repository: repository
            ),
            debounceDuration: debounceDuration
        )
    }

    private func waitUntil(
        _ condition: @MainActor () -> Bool
    ) async throws {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: .seconds(1))

        while !condition() {
            guard clock.now < deadline else {
                throw WaitError.timedOut
            }

            await Task.yield()
        }
    }
}

private enum WaitError: Error {
    case timedOut
}

private actor ControlledAirportRepository: AirportRepository {
    enum StubError: Error {
        case unavailable
    }

    private(set) var receivedQueries: [String] = []
    private var responseContinuations: [
        String: CheckedContinuation<[Airport], any Error>
    ] = [:]
    private var requestWaiters: [
        String: [CheckedContinuation<Void, Never>]
    ] = [:]

    func searchAirports(matching query: String) async throws -> [Airport] {
        receivedQueries.append(query)

        requestWaiters.removeValue(forKey: query)?.forEach {
            $0.resume()
        }

        return try await withCheckedThrowingContinuation {
            responseContinuations[query] = $0
        }
    }

    func waitUntilRequested(_ query: String) async {
        guard !receivedQueries.contains(query) else {
            return
        }

        await withCheckedContinuation {
            requestWaiters[query, default: []].append($0)
        }
    }

    @discardableResult
    func succeed(_ airports: [Airport], for query: String) -> Bool {
        guard let continuation = responseContinuations.removeValue(
            forKey: query
        ) else {
            return false
        }

        continuation.resume(returning: airports)
        return true
    }

    @discardableResult
    func fail(_ error: StubError, for query: String) -> Bool {
        guard let continuation = responseContinuations.removeValue(
            forKey: query
        ) else {
            return false
        }

        continuation.resume(throwing: error)
        return true
    }
}
