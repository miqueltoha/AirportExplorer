import Foundation

nonisolated struct SearchAirportsUseCase: Sendable {
    private let repository: any AirportRepository

    init(repository: any AirportRepository) {
        self.repository = repository
    }

    func execute(query: String) async throws -> [Airport] {
        let normalizedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !normalizedQuery.isEmpty else {
            return []
        }

        return try await repository.searchAirports(matching: normalizedQuery)
    }
}
