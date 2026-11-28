@testable import AirportExplorer

nonisolated extension Airport {
    static func dataFixture(
        id: String = "LEBL",
        name: String = "Barcelona-El Prat Airport",
        municipality: String = "Barcelona",
        countryCode: String = "ES",
        iataCode: String? = "BCN",
        latitude: Double = 41.3879,
        longitude: Double = 2.1699
    ) -> Airport {
        Airport(
            id: id,
            name: name,
            municipality: municipality,
            countryCode: countryCode,
            iataCode: iataCode,
            latitude: latitude,
            longitude: longitude
        )
    }
}

nonisolated extension AirportDTO {
    static func fixture(
        id: String = "LEBL",
        type: String = "airport",
        code: String = "BCN",
        name: String = "Barcelona-El Prat Airport",
        countryCode: String = "ES",
        cityName: String? = "Barcelona",
        mainAirportName: String? = nil,
        longitude: Double = 2.1699,
        latitude: Double = 41.3879
    ) -> AirportDTO {
        AirportDTO(
            id: id,
            type: type,
            code: code,
            name: name,
            countryCode: countryCode,
            cityName: cityName,
            mainAirportName: mainAirportName,
            coordinates: CoordinatesDTO(
                longitude: longitude,
                latitude: latitude
            )
        )
    }
}
