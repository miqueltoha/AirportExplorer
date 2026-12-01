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
}
