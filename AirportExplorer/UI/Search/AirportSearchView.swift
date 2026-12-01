import SwiftUI

struct AirportSearchView: View {
    let viewModel: AirportSearchViewModel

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
        case .loading(let previousResults):
            if previousResults.isEmpty {
                ProgressView("Searching airports…")
            } else {
                airportList(previousResults)
                    .overlay(alignment: .top) {
                        ProgressView("Updating…")
                            .padding(8)
                            .background(.regularMaterial, in: Capsule())
                            .padding(.top, 8)
                    }
            }
        case .results(let airports):
            airportList(airports)
        case .empty:
            ContentUnavailableView(
                "No airports found",
                systemImage: "magnifyingglass",
                description: Text(
                    "Try a different city, airport name, or IATA code."
                )
            )
        case .failure(let error, let previousResults):
            if previousResults.isEmpty {
                failureView(for: error)
            } else {
                VStack(spacing: 0) {
                    failureBanner(for: error)
                    airportList(previousResults)
                }
            }
        }
    }

    private func airportList(_ airports: [Airport]) -> some View {
        List(airports) { airport in
            NavigationLink {
                AirportDetailView(airport: airport)
            } label: {
                AirportRowView(airport: airport)
            }
        }
    }

    private func failureView(for error: AirportSearchError) -> some View {
        ContentUnavailableView {
            Label("Unable to load airports", systemImage: "exclamationmark.triangle")
        } description: {
            errorDescription(for: error)
        } actions: {
            retryButton
                .buttonStyle(.borderedProminent)
        }
    }

    private func failureBanner(for error: AirportSearchError) -> some View {
        HStack {
            errorDescription(for: error)
                .font(.callout)
            Spacer()
            retryButton
        }
        .padding()
        .background(.regularMaterial)
    }

    private var retryButton: some View {
        Button("Try Again") {
            viewModel.retry()
        }
    }

    @ViewBuilder
    private func errorDescription(for error: AirportSearchError) -> some View {
        switch error {
        case .connectivity:
            Text("Check your internet connection and try again.")
        case .serviceUnavailable:
            Text("The airport service is temporarily unavailable.")
        case .invalidData:
            Text("The server response could not be processed.")
        case .unknown:
            Text("Something went wrong. Please try again.")
        }
    }
}
