// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import XCTest
@testable import Rivulet

final class MovieSuggestionTests: XCTestCase {
    private typealias Facts = MovieSuggestion.Facts

    private let dune = Facts(id: "1", title: "Dune", year: 2021, day: "2021-10-22", guid: "plex://1")
    private let second = Facts(id: "2", title: "Dune: Part Two", year: 2024, day: "2024-03-01")
    private let third = Facts(id: "3", title: "Dune: Part Three", year: 2026)

    private func pick(_ current: MovieSuggestion.Facts, collection: [MovieSuggestion.Facts] = [],
                      similar: [MovieSuggestion.Facts] = []) -> MovieSuggestion.Pick<MovieSuggestion.Facts>? {
        MovieSuggestion.pick(after: current, collections: [.init(name: "Dune", members: collection)], similar: similar, facts: { $0 })
    }

    func testNextOfTheCollectionByReleaseInAnyOrder() {
        let found = pick(dune, collection: [third, second], similar: [Facts(id: "9", title: "Arrival", year: 2016)])
        XCTAssertEqual(found?.item, second)
        XCTAssertEqual(found?.reason, .collection)
    }

    func testWatchedMoviesAreSkipped() {
        var watched = second
        watched.isWatched = true
        XCTAssertEqual(pick(dune, collection: [watched, third])?.item, third)
    }

    func testLastOfTheCollectionOffersASimilarMovie() {
        let show = Facts(id: "7", isMovie: false, title: "Foundation", year: 2021)
        let arrival = Facts(id: "9", title: "Arrival", year: 2016)
        let found = pick(third, collection: [dune, second], similar: [show, arrival])
        XCTAssertEqual(found?.item, arrival)
        XCTAssertEqual(found?.reason, .similar)
    }

    func testAnotherEditionIsTheSameMovie() {
        let edition = Facts(id: "5", title: "Dune (IMAX)", year: 2021, day: "2021-11-01", guid: "plex://1")
        let copy = Facts(id: "6", title: "dune", year: 2021)
        XCTAssertNil(pick(dune, collection: [edition], similar: [edition, copy]))
    }

    private func isSeries(_ name: String, _ titles: [String]) -> Bool {
        let movies = titles.enumerated().map { Facts(id: "\($0.offset)", title: $0.element) }
        return MovieSuggestion.isSeries(name: name, members: Array(movies.dropFirst()), current: movies[0])
    }

    func testSeriesInAnyLanguage() {
        XCTAssertTrue(isSeries("Duna: Coleção", ["Duna", "Duna: Parte Dois"]))
        // The name is in another language than the titles.
        XCTAssertTrue(isSeries("Dune Collection", ["Duna", "Duna: Parte Dois"]))
        XCTAssertTrue(isSeries("O Senhor dos Anéis: Coleção", ["O Senhor dos Anéis: As Duas Torres", "O Senhor dos Anéis: O Regresso do Rei"]))
        // This movie does not carry the name, but most do.
        XCTAssertTrue(isSeries("The Dark Knight Collection", ["Batman Begins", "The Dark Knight", "The Dark Knight Rises"]))
    }

    func testListsAreNotSeries() {
        XCTAssertFalse(isSeries("Nomeados aos Óscares", ["Duna: Parte Dois", "Anora", "O Brutalista", "Conclave"]))
        XCTAssertFalse(isSeries("Tendências", ["Duna", "Duna: Parte Dois", "Anora", "Conclave", "Wicked"]))
        XCTAssertFalse(isSeries("Os Melhores Filmes", ["O Padrinho", "Os Condenados de Shawshank"]))
        // In doubt it is a list.
        XCTAssertFalse(isSeries("James Bond Collection", ["Goldfinger", "Skyfall", "Spectre"]))
        XCTAssertFalse(isSeries("Duna: Coleção", ["Duna"]))
    }

    func testAListNeverHidesTheSeries() {
        let anora = Facts(id: "8", title: "Anora", year: 2023), conclave = Facts(id: "9", title: "Conclave", year: 2022)
        let found = MovieSuggestion.pick(
            after: dune, collections: [.init(name: "Oscars", members: [conclave, anora, second]), .init(name: "Dune", members: [second, third])],
            similar: [anora], facts: { $0 })
        XCTAssertEqual(found?.item, second)
        XCTAssertEqual(found?.reason, .collection)
        XCTAssertEqual(MovieSuggestion.pick(after: dune, collections: [.init(name: "Oscars", members: [conclave, anora])],
                                            similar: [conclave], facts: { $0 })?.reason, .similar)
    }

    func testMostSharedGenresLead_andNoneIsLeftOut() {
        let movies: [(name: String, genres: Set<String>)] = [
            ("Drama", ["Drama"]), ("Horror", ["Horror"]), ("Both", ["Drama", "Crime"]), ("Crime", ["Crime", "War"])]
        XCTAssertEqual(MovieSuggestion.sharing(["Crime", "Drama"], in: movies, genresOf: \.genres).map(\.name), ["Both", "Drama", "Crime"])
    }

    func testNothingToOffer() {
        XCTAssertNil(pick(dune))
    }
}
