import SwiftUI

struct AirportSearchView: View {
    @State private var viewModel: AirportSearchViewModel

    init(viewModel: AirportSearchViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        @Bindable var viewModel = viewModel

        NavigationStack {
            content
                .navigationTitle("Airport Explorer")
                .searchable(
                    text: $viewModel.query,
                    prompt: "Search by city, airport, or IATA code"
                )
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .idle:
            ContentUnavailableView(
                "Find an airport",
                systemImage: "airplane.departure",
                description: Text(
                    "Search by city, airport name, or IATA code."
                )
            )
        case .loading:
            ProgressView("Searching airports…")
        case .results(let airports):
            List(airports) { airport in
                NavigationLink {
                    AirportDetailView(airport: airport)
                } label: {
                    AirportRowView(airport: airport)
                }
            }
        case .empty:
            ContentUnavailableView(
                "No airports found",
                systemImage: "magnifyingglass",
                description: Text(
                    "Try a different city, airport name, or IATA code."
                )
            )
        case .failure:
            ContentUnavailableView {
                Label("Unable to load airports", systemImage: "wifi.exclamationmark")
            } description: {
                Text("Check your connection and try again.")
            } actions: {
                Button("Try Again") {
                    viewModel.retry()
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }
}
