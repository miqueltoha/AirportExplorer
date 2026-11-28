import MapKit
import SwiftUI

struct AirportDetailView: View {
    let airport: Airport

    var body: some View {
        List {
            Section {
                Map(initialPosition: .region(region), interactionModes: [.pan, .zoom]) {
                    Marker(airport.name, coordinate: coordinate)
                }
                .frame(height: 240)
                .listRowInsets(EdgeInsets())
                .accessibilityLabel("Map showing \(airport.name)")
            }

            Section("Airport information") {
                LabeledContent("IATA code", value: airport.iataCode ?? "Not available")
                LabeledContent("City", value: airport.municipality)
                LabeledContent("Country", value: airport.countryCode)
            }

            Section("Coordinates") {
                LabeledContent("Latitude") {
                    Text(
                        airport.latitude,
                        format: .number.precision(.fractionLength(4))
                    )
                }
                LabeledContent("Longitude") {
                    Text(
                        airport.longitude,
                        format: .number.precision(.fractionLength(4))
                    )
                }
            }
        }
        .navigationTitle(airport.iataCode ?? airport.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(
            latitude: airport.latitude,
            longitude: airport.longitude
        )
    }

    private var region: MKCoordinateRegion {
        MKCoordinateRegion(
            center: coordinate,
            latitudinalMeters: 50_000,
            longitudinalMeters: 50_000
        )
    }
}
