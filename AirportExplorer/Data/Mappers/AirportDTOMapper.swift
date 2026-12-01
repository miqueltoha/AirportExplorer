nonisolated extension AirportDTO {
    func toDomain() -> Airport? {
        guard type == "airport" else {
            return nil
        }

        return Airport(
            id: id,
            name: name,
            municipality: cityName ?? name,
            countryCode: countryCode,
            iataCode: code,
            latitude: coordinates.latitude,
            longitude: coordinates.longitude
        )
    }

    func mainAirportToDomain() -> Airport? {
        guard type == "city", let mainAirportName else {
            return nil
        }

        return Airport(
            id: id,
            name: mainAirportName,
            municipality: name,
            countryCode: countryCode,
            iataCode: code,
            latitude: coordinates.latitude,
            longitude: coordinates.longitude
        )
    }
}
