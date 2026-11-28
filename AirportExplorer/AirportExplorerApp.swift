//
//  AirportExplorerApp.swift
//  AirportExplorer
//
//  Created by Miquel Toha Perera on 27/11/2026.
//

import SwiftUI

@main
struct AirportExplorerApp: App {
    private let searchViewModel: AirportSearchViewModel

    init() {
        let apiClient = TravelpayoutsAirportAPIClient()
        let cache = AirportSearchCache()
        let repository = DefaultAirportRepository(
            apiClient: apiClient,
            cache: cache
        )
        let searchAirportsUseCase = SearchAirportsUseCase(repository: repository)

        searchViewModel = AirportSearchViewModel(
            searchAirportsUseCase: searchAirportsUseCase
        )
    }

    var body: some Scene {
        WindowGroup {
            AirportSearchView(viewModel: searchViewModel)
        }
    }
}
