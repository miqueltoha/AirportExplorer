import Foundation
import Testing
@testable import AirportExplorer

struct AirportAPIClientTests {
    @Test
    func `Search builds airport-only request and decodes response`() async throws {
        let data = Data(
            """
            [
              {
                "id": "LHR",
                "type": "airport",
                "code": "LHR",
                "name": "Heathrow Airport",
                "country_code": "GB",
                "city_name": "London",
                "main_airport_name": null,
                "coordinates": { "lon": -0.4543, "lat": 51.4700 }
              }
            ]
            """.utf8
        )
        let provider = StubDataProvider(response: .success(data, statusCode: 200))
        let sut = makeClient(provider: provider)

        let result = try await sut.searchAirports(matching: "London")

        let dto = try #require(result.first)
        #expect(dto.type == "airport")
        #expect(dto.code == "LHR")

        let url = try #require(await provider.receivedURLs.first)
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        let queryItems = try #require(components.queryItems)

        #expect(queryItems.contains(URLQueryItem(name: "term", value: "London")))
        #expect(queryItems.contains(URLQueryItem(name: "locale", value: "en")))
        #expect(queryItems.filter { $0.name == "types[]" }.map(\.value) == ["airport"])
    }

    @Test
    func `Search rejects unsuccessful HTTP response`() async {
        let provider = StubDataProvider(
            response: .success(Data(), statusCode: 503)
        )
        let sut = makeClient(provider: provider)

        await #expect(throws: AirportAPIError.httpStatus(503)) {
            try await sut.searchAirports(matching: "London")
        }
    }

    @Test
    func `Search reports decoding error for malformed payload`() async {
        let provider = StubDataProvider(
            response: .success(Data("invalid".utf8), statusCode: 200)
        )
        let sut = makeClient(provider: provider)

        await #expect(throws: AirportAPIError.decoding) {
            try await sut.searchAirports(matching: "London")
        }
    }

    @Test
    func `Search reports transport error`() async {
        let provider = StubDataProvider(response: .failure(.unavailable))
        let sut = makeClient(provider: provider)

        await #expect(throws: AirportAPIError.transport) {
            try await sut.searchAirports(matching: "London")
        }
    }

    private func makeClient(
        provider: StubDataProvider
    ) -> TravelpayoutsAirportAPIClient {
        TravelpayoutsAirportAPIClient { url in
            try await provider.data(for: url)
        }
    }
}

private actor StubDataProvider {
    enum StubError: Error, Sendable {
        case unavailable
    }

    enum Response: Sendable {
        case success(Data, statusCode: Int)
        case failure(StubError)
    }

    private let response: Response
    private(set) var receivedURLs: [URL] = []

    init(response: Response) {
        self.response = response
    }

    func data(for url: URL) throws -> (Data, URLResponse) {
        receivedURLs.append(url)

        switch response {
        case .success(let data, let statusCode):
            guard let response = HTTPURLResponse(
                url: url,
                statusCode: statusCode,
                httpVersion: nil,
                headerFields: nil
            ) else {
                throw StubError.unavailable
            }
            return (data, response)
        case .failure(let error):
            throw error
        }
    }
}
