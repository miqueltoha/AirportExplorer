import Foundation
import Testing
@testable import AirportExplorer

struct AirportSearchCacheTests {
    @Test
    func `Cache returns unexpired results for normalized query`() async {
        let airport = Airport.dataFixture()
        let cache = AirportSearchCache()

        await cache.insert([airport], for: "  Barcelona ")

        let result = await cache.airports(for: "barcelona")
        #expect(result == [airport])
    }

    @Test
    func `Cache discards results when TTL expires`() async {
        let clock = TestNowProvider()
        let cache = AirportSearchCache(
            timeToLive: 60,
            now: { clock.now() }
        )

        await cache.insert([Airport.dataFixture()], for: "Barcelona")
        clock.advance(by: 60)

        let result = await cache.airports(for: "Barcelona")
        #expect(result == nil)
    }

    @Test
    func `Cache keeps results separated by query`() async {
        let barcelona = Airport.dataFixture()
        let madrid = Airport.dataFixture(
            id: "LEMD",
            name: "Adolfo Suárez Madrid-Barajas Airport",
            municipality: "Madrid",
            iataCode: "MAD"
        )
        let cache = AirportSearchCache()

        await cache.insert([barcelona], for: "Barcelona")
        await cache.insert([madrid], for: "Madrid")

        #expect(await cache.airports(for: "Barcelona") == [barcelona])
        #expect(await cache.airports(for: "Madrid") == [madrid])
    }
}

// Synchronous locking keeps the injectable clock safe when tests run in parallel.
private final class TestNowProvider: @unchecked Sendable {
    private let lock = NSLock()
    private var date = Date(timeIntervalSince1970: 0)

    func now() -> Date {
        lock.withLock {
            date
        }
    }

    func advance(by interval: TimeInterval) {
        lock.withLock {
            date = date.addingTimeInterval(interval)
        }
    }
}
