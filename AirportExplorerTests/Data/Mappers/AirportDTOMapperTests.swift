import Testing
@testable import AirportExplorer

struct AirportDTOMapperTests {
    @Test
    func `Airport DTO maps every domain field`() throws {
        let dto = AirportDTO.fixture()

        let airport = try #require(dto.toDomain())

        #expect(airport == Airport.dataFixture())
    }

    @Test
    func `Airport without city uses its name as municipality`() throws {
        let dto = AirportDTO.fixture(cityName: nil)

        let airport = try #require(dto.toDomain())

        #expect(airport.municipality == dto.name)
    }

    @Test
    func `City DTO is not mapped as an airport`() {
        let city = AirportDTO.fixture(
            id: "LON",
            type: "city",
            code: "LON",
            name: "London",
            countryCode: "GB",
            cityName: "London",
            mainAirportName: "Heathrow Airport",
            longitude: -0.1278,
            latitude: 51.5074
        )

        #expect(city.toDomain() == nil)
    }
}
