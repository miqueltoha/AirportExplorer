import SwiftUI

struct AirportRowView: View {
    let airport: Airport

    var body: some View {
        HStack(spacing: 16) {
            Text(airport.iataCode ?? "—")
                .font(.headline.monospaced())
                .frame(minWidth: 44)
                .accessibilityLabel(iataAccessibilityLabel)

            VStack(alignment: .leading, spacing: 4) {
                Text(airport.name)
                    .font(.headline)

                Text("\(airport.municipality), \(airport.countryCode)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private var iataAccessibilityLabel: String {
        guard let iataCode = airport.iataCode else {
            return "IATA code unavailable"
        }

        return "IATA code \(iataCode)"
    }
}
