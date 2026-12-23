/// Invented titles for screenshots, previews and tests. No Plex account is involved.
public enum SampleCatalog {
    public static let movies: [MediaSummary] = [
        MediaSummary(
            id: "sample-movie-1", kind: .movie, title: "The Last Lighthouse", year: 2024,
            summary: "A keeper on a drowned coast finds the lamp has been answering someone."
        ),
        MediaSummary(
            id: "sample-movie-2", kind: .movie, title: "Paper Moons", year: 2019,
            summary: "Two rival set painters are locked in a theatre for one long night."
        ),
        MediaSummary(
            id: "sample-movie-3", kind: .movie, title: "Northbound", year: 2022,
            summary: "A night train loses a carriage, and nobody else remembers it."
        ),
        MediaSummary(
            id: "sample-movie-4", kind: .movie, title: "Glass Orchard", year: 2021,
            summary: "A family of glassblowers inherits a garden that rings in the wind."
        ),
        MediaSummary(
            id: "sample-movie-5", kind: .movie, title: "Ember Season", year: 2025,
            summary: "A lookout and a pilot race the first dry storm of the summer."
        ),
        MediaSummary(
            id: "sample-movie-6", kind: .movie, title: "Quiet Orbit", year: 2023,
            summary: "The only crew member awake on a long voyage starts receiving letters."
        ),
    ]

    public static let shows: [MediaSummary] = [
        MediaSummary(
            id: "sample-show-1", kind: .show, title: "Harbour Street", year: 2020,
            summary: "One street, five kitchens, and a ferry that is always late."
        ),
        MediaSummary(
            id: "sample-show-2", kind: .show, title: "The Cartographers", year: 2023,
            summary: "Rival mapmakers chart an island that keeps moving."
        ),
        MediaSummary(
            id: "sample-show-3", kind: .show, title: "Signal Hill", year: 2022,
            summary: "A small-town radio station picks up tomorrow's news."
        ),
        MediaSummary(
            id: "sample-show-4", kind: .show, title: "Understudies", year: 2024,
            summary: "Backstage at a theatre where the leads keep disappearing."
        ),
    ]
}
