nonisolated extension AirportDTO {
    func toDomain() -> Airport {
        Airport(
            id: id,
            name: type == "city" ? mainAirportName ?? name : name,
            municipality: cityName ?? name,
            countryCode: countryCode,
            iataCode: code,
            latitude: coordinates.latitude,
            longitude: coordinates.longitude
        )
    }
}
