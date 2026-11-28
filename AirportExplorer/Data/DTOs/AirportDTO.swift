nonisolated struct AirportDTO: Decodable, Sendable {
    let id: String
    let type: String
    let code: String
    let name: String
    let countryCode: String
    let cityName: String?
    let mainAirportName: String?
    let coordinates: CoordinatesDTO

    enum CodingKeys: String, CodingKey {
        case id
        case type
        case code
        case name
        case countryCode = "country_code"
        case cityName = "city_name"
        case mainAirportName = "main_airport_name"
        case coordinates
    }
}

nonisolated struct CoordinatesDTO: Decodable, Sendable {
    let longitude: Double
    let latitude: Double

    enum CodingKeys: String, CodingKey {
        case longitude = "lon"
        case latitude = "lat"
    }
}
