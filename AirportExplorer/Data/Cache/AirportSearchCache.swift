import Foundation

actor AirportSearchCache {
    typealias NowProvider = @Sendable () -> Date

    private struct Entry: Sendable {
        let airports: [Airport]
        let expirationDate: Date
    }

    private var entries: [String: Entry] = [:]
    private let timeToLive: TimeInterval
    private let now: NowProvider

    init(
        timeToLive: TimeInterval = 180,
        now: @escaping NowProvider = { Date() }
    ) {
        self.timeToLive = timeToLive
        self.now = now
    }

    func airports(for query: String) -> [Airport]? {
        let key = normalizedKey(for: query)

        guard let entry = entries[key] else {
            return nil
        }

        guard entry.expirationDate > now() else {
            entries.removeValue(forKey: key)
            return nil
        }

        return entry.airports
    }

    func insert(_ airports: [Airport], for query: String) {
        let key = normalizedKey(for: query)

        guard !key.isEmpty else {
            return
        }

        entries[key] = Entry(
            airports: airports,
            expirationDate: now().addingTimeInterval(timeToLive)
        )
    }

    func removeAll() {
        entries.removeAll()
    }

    private func normalizedKey(for query: String) -> String {
        query
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
    }
}
