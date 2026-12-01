import Foundation
import Testing
@testable import AirportExplorer

@MainActor
struct AirportSearchViewModelTests {
    @Test
    func `Successful search transitions from loading to results`() async {
        let repository = ControlledAirportRepository()
        let sut = makeViewModel(repository: repository)
        let airport = Airport.dataFixture()

        sut.query = "Barcelona"
        await repository.waitUntilRequested("Barcelona")

        #expect(sut.state == .loading(previousResults: []))
        #expect(await repository.succeed([airport], for: "Barcelona"))
        await sut.waitForCurrentSearch()

        #expect(sut.state == .results([airport]))
    }

    @Test
    func `Empty response transitions to empty state`() async {
        let repository = ControlledAirportRepository()
        let sut = makeViewModel(repository: repository)

        sut.query = "Unknown"
        await repository.waitUntilRequested("Unknown")
        #expect(await repository.succeed([], for: "Unknown"))
        await sut.waitForCurrentSearch()

        #expect(sut.state == .empty)
    }

    @Test
    func `Repository error transitions to failure state`() async {
        let repository = ControlledAirportRepository()
        let sut = makeViewModel(repository: repository)

        sut.query = "Barcelona"
        await repository.waitUntilRequested("Barcelona")
        #expect(await repository.fail(.unavailable, for: "Barcelona"))
        await sut.waitForCurrentSearch()

        #expect(sut.state == .failure(.unknown, previousResults: []))
    }

    @Test
    func `New query cancels pending debounce`() async {
        let repository = ControlledAirportRepository()
        let sleeper = ControlledSleeper()
        let sut = makeViewModel(
            repository: repository,
            debounceDuration: .milliseconds(350),
            sleep: { duration in
                try await sleeper.sleep(for: duration)
            }
        )
        let airport = Airport.dataFixture()

        sut.query = "Madrid"
        await sleeper.waitUntilRequestCount(1)

        sut.query = "Barcelona"
        await sleeper.waitUntilRequestCount(2)

        #expect(await repository.receivedQueries.isEmpty)
        #expect(
            await sleeper.requestedDurations == [
                .milliseconds(350),
                .milliseconds(350)
            ]
        )

        await sleeper.resumeLatest()

        await repository.waitUntilRequested("Barcelona")
        #expect(await repository.receivedQueries == ["Barcelona"])
        #expect(await repository.succeed([airport], for: "Barcelona"))
        await sut.waitForCurrentSearch()

        #expect(sut.state == .results([airport]))
    }

    @Test
    func `Older response cannot replace latest search results`() async {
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
        await sut.waitForCurrentSearch()
        #expect(sut.state == .results([barcelona]))

        #expect(await repository.succeed([madrid], for: "Madrid"))

        for _ in 0..<10 {
            await Task.yield()
        }

        #expect(sut.state == .results([barcelona]))
    }

    @Test
    func `New search keeps previous results while loading`() async {
        let repository = ControlledAirportRepository()
        let sut = makeViewModel(repository: repository)
        let barcelona = Airport.dataFixture()

        sut.query = "Barcelona"
        await repository.waitUntilRequested("Barcelona")
        #expect(await repository.succeed([barcelona], for: "Barcelona"))
        await sut.waitForCurrentSearch()
        #expect(sut.state == .results([barcelona]))

        sut.query = "Madrid"
        await repository.waitUntilRequested("Madrid")

        #expect(sut.state == .loading(previousResults: [barcelona]))
    }

    private func makeViewModel(
        repository: ControlledAirportRepository,
        debounceDuration: Duration = .zero,
        sleep: @escaping AirportSearchViewModel.Sleep = { _ in }
    ) -> AirportSearchViewModel {
        AirportSearchViewModel(
            searchAirportsUseCase: SearchAirportsUseCase(
                repository: repository
            ),
            debounceDuration: debounceDuration,
            sleep: sleep
        )
    }
}

private actor ControlledSleeper {
    private(set) var requestedDurations: [Duration] = []
    private var continuations: [
        UUID: CheckedContinuation<Void, any Error>
    ] = [:]
    private var requestOrder: [UUID] = []
    private var countWaiters: [
        Int: [CheckedContinuation<Void, Never>]
    ] = [:]

    func sleep(for duration: Duration) async throws {
        let id = UUID()

        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation {
                (continuation: CheckedContinuation<Void, any Error>) in
                guard !Task.isCancelled else {
                    continuation.resume(throwing: CancellationError())
                    return
                }

                requestedDurations.append(duration)
                continuations[id] = continuation
                requestOrder.append(id)
                resumeSatisfiedCountWaiters()
            }
        } onCancel: {
            Task {
                await self.cancel(id: id)
            }
        }
    }

    func waitUntilRequestCount(_ count: Int) async {
        guard requestedDurations.count < count else {
            return
        }

        await withCheckedContinuation { continuation in
            countWaiters[count, default: []].append(continuation)
        }
    }

    func resumeLatest() {
        guard let id = requestOrder.last,
              let continuation = continuations.removeValue(forKey: id) else {
            return
        }

        continuation.resume()
    }

    private func cancel(id: UUID) {
        guard let continuation = continuations.removeValue(forKey: id) else {
            return
        }

        continuation.resume(throwing: CancellationError())
    }

    private func resumeSatisfiedCountWaiters() {
        let satisfiedCounts = countWaiters.keys.filter {
            $0 <= requestedDurations.count
        }

        for count in satisfiedCounts {
            countWaiters.removeValue(forKey: count)?.forEach {
                $0.resume()
            }
        }
    }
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
