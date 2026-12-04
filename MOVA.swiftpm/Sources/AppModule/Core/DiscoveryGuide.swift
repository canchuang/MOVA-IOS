import Foundation

enum DiscoveryGuide {
    static func nextTicket(_ state: AppSnapshot, now: Date) -> TicketOrder? {
        state.orders.filter { $0.hasTicket && ($0.screening.starts(day: $0.day) ?? .distantPast) > now }
            .sorted { ($0.screening.starts(day: $0.day) ?? .distantFuture) < ($1.screening.starts(day: $1.day) ?? .distantFuture) }.first
    }
    static func pending(_ state: AppSnapshot, now: Date) -> TicketOrder? {
        state.orders.first { $0.status == .pending && $0.expiresAt > now && ($0.screening.starts(day: $0.day) ?? .distantPast) > now }
    }
    static func recentCinemas(_ state: AppSnapshot) -> [Cinema] {
        var ids = Set<String>()
        return Array(state.orders.filter(\.hasTicket).sorted { $0.createdAt > $1.createdAt }
            .compactMap { order in ids.insert(order.screening.cinemaID).inserted ? order.screening.cinema : nil }.prefix(3))
    }
    static func recommendationReason(for movie: Movie, state: AppSnapshot) -> String? {
        guard state.preferences.recommendations else { return nil }
        if state.wishes.contains(movie.id) { return "你已将这部影片加入想看" }
        let genres = Set(movie.genre.components(separatedBy: " · "))
        if let reference = Catalog.movies.first(where: { $0.id != movie.id && state.wishes.contains($0.id) && !genres.isDisjoint(with: $0.genre.components(separatedBy: " · ")) }) {
            return "与你想看的《\(reference.title)》有相同类型，依据本机收藏推荐"
        }
        return nil
    }
    static func featured(_ state: AppSnapshot) -> Movie {
        let hot = Catalog.movies.filter { !$0.comingSoon }
        return hot.first { !state.seen.contains($0.id) && recommendationReason(for: $0, state: state) != nil } ?? hot.first ?? Catalog.movies[0]
    }
    static func localScores(movieID: String, state: AppSnapshot) -> [Double] {
        state.reviews.filter { $0.movieID == movieID && (1...10).contains($0.score) }.map(\.score)
    }
    static func mapSearchURL(cinema: Cinema) -> URL? {
        var url = URLComponents(); url.scheme = "https"; url.host = "maps.apple.com"; url.path = "/"
        url.queryItems = [URLQueryItem(name: "q", value: "杭州 " + cinema.name + " " + cinema.address)]
        return url.url
    }
}
