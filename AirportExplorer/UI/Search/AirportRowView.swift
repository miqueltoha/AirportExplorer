import SwiftUI

struct AirportRowView: View {
    let airport: Airport

    var body: some View {
        HStack(spacing: 16) {
            Text(airport.iataCode ?? "—")
                .font(.headline.monospaced())
                .frame(minWidth: 44)

            VStack(alignment: .leading, spacing: 4) {
                Text(airport.name)
                    .font(.headline)

                Text("\(airport.municipality), \(airport.countryCode)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
