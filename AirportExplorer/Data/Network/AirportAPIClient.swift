import Foundation

nonisolated protocol AirportAPIClient: Sendable {
    func searchAirports(matching query: String) async throws -> [AirportDTO]
}

nonisolated final class TravelpayoutsAirportAPIClient: AirportAPIClient, Sendable {
    typealias DataProvider = @Sendable (URL) async throws -> (Data, URLResponse)

    private let dataProvider: DataProvider
    private let decoder: JSONDecoder
    private let baseURL: URL?

    init(
        session: URLSession = .shared,
        decoder: JSONDecoder = JSONDecoder(),
        baseURL: URL? = URL(string: "https://autocomplete.travelpayouts.com/places2")
    ) {
        dataProvider = { url in
            try await session.data(from: url)
        }
        self.decoder = decoder
        self.baseURL = baseURL
    }

    init(
        decoder: JSONDecoder = JSONDecoder(),
        baseURL: URL? = URL(string: "https://autocomplete.travelpayouts.com/places2"),
        dataProvider: @escaping DataProvider
    ) {
        self.dataProvider = dataProvider
        self.decoder = decoder
        self.baseURL = baseURL
    }

    func searchAirports(matching query: String) async throws -> [AirportDTO] {
        let url = try makeSearchURL(query: query)
        let data: Data
        let response: URLResponse

        do {
            (data, response) = try await dataProvider(url)
        } catch {
            try Task.checkCancellation()
            throw AirportAPIError.transport
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AirportAPIError.invalidResponse
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            throw AirportAPIError.httpStatus(httpResponse.statusCode)
        }

        do {
            return try decoder.decode([AirportDTO].self, from: data)
        } catch {
            throw AirportAPIError.decoding
        }
    }

    private func makeSearchURL(query: String) throws -> URL {
        guard let baseURL,
              var components = URLComponents(
                url: baseURL,
                resolvingAgainstBaseURL: false
              ) else {
            throw AirportAPIError.invalidURL
        }

        components.queryItems = [
            URLQueryItem(name: "term", value: query),
            URLQueryItem(name: "locale", value: "en"),
            URLQueryItem(name: "types[]", value: "airport")
        ]

        guard let url = components.url else {
            throw AirportAPIError.invalidURL
        }

        return url
    }
}
