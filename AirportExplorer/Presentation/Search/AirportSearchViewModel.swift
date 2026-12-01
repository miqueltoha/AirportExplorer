import Foundation
import Observation

@Observable
@MainActor
final class AirportSearchViewModel {
    var query = "" {
        didSet {
            scheduleSearch()
        }
    }

    private(set) var state: AirportSearchState = .idle

    @ObservationIgnored
    private let searchAirportsUseCase: SearchAirportsUseCase

    @ObservationIgnored
    private let debounceDuration: Duration

    @ObservationIgnored
    private var searchTask: Task<Void, Never>?

    init(
        searchAirportsUseCase: SearchAirportsUseCase,
        debounceDuration: Duration = .milliseconds(350)
    ) {
        self.searchAirportsUseCase = searchAirportsUseCase
        self.debounceDuration = debounceDuration
    }

    deinit {
        searchTask?.cancel()
    }

    func retry() {
        scheduleSearch(shouldDebounce: false)
    }

    private func scheduleSearch(shouldDebounce: Bool = true) {
        searchTask?.cancel()

        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !query.isEmpty else {
            state = .idle
            searchTask = nil
            return
        }

        let searchAirportsUseCase = searchAirportsUseCase
        let debounceDuration = debounceDuration
        let previousResults = state.airports

        searchTask = Task { [weak self] in
            do {
                if shouldDebounce {
                    try await Task.sleep(for: debounceDuration)
                }

                try Task.checkCancellation()
                self?.state = .loading(previousResults: previousResults)

                let airports = try await searchAirportsUseCase.execute(query: query)
                try Task.checkCancellation()

                guard let self, self.currentQuery == query else {
                    return
                }

                state = airports.isEmpty ? .empty : .results(airports)
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled,
                      let self,
                      self.currentQuery == query else {
                    return
                }

                let searchError = error as? AirportSearchError ?? .unknown
                state = .failure(searchError, previousResults: previousResults)
            }
        }
    }

    private var currentQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
