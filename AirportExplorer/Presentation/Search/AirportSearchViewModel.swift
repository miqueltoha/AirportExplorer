import Observation

@Observable
@MainActor
final class AirportSearchViewModel {
    var query = ""
    private(set) var state: AirportSearchState = .idle

    @ObservationIgnored
    private let searchAirportsUseCase: SearchAirportsUseCase

    init(searchAirportsUseCase: SearchAirportsUseCase) {
        self.searchAirportsUseCase = searchAirportsUseCase
    }

    func search() async {
        state = .loading

        do {
            let airports = try await searchAirportsUseCase.execute(query: query)
            state = airports.isEmpty ? .empty : .results(airports)
        } catch {
            state = .failure
        }
    }
}
