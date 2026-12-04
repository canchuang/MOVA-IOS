import Foundation

struct BookingIntent: Equatable {
    let movieID: String
    let day: String
    let count: Int
    let budgetCents: Int
    var earliestHour = 0
    var format = "全部"
    var cinemaID: String?
}
enum ChoiceBenefit: String, CaseIterable {
    case price = "更省钱", distance = "更近", seats = "好座优先"
}
struct SessionChoice: Identifiable {
    let intent: BookingIntent
    let screening: Screening
    let seats: [String]
    var benefits: [ChoiceBenefit]
    var id: String { intent.day + ":" + screening.id }
    var draft: BookingDraft { BookingDraft(movieID: intent.movieID, screeningID: screening.id, day: intent.day, seats: seats, couponID: nil) }
    var explanation: String {
        benefits.map { benefit in
            switch benefit {
            case .price: return "当前条件下单张票价最低，按优惠前价格比较"
            case .distance: return "当前条件下示例影院距离最近"
            case .seats: return "按中后排、靠近中央的规则优先选座，并非影厅实测评价"
            }
        }.joined(separator: "；")
    }
}
enum ScreeningPlanner {
    static func seatScore(_ seats: [String]) -> Double {
        guard !seats.isEmpty, seats.allSatisfy(BookingEngine.validSeat), let row = seats.first?.utf8.first else { return .infinity }
        let center = seats.reduce(0.0) { $0 + Double(Int($1.suffix(1)) ?? 0) } / Double(seats.count)
        return abs(Double(Int(row) - 65) - 4.5) * 2 + abs(center - 4.5)
    }
    static func choices(for intent: BookingIntent, state: AppSnapshot, now: Date) -> [SessionChoice] {
        guard (1...4).contains(intent.count), intent.budgetCents >= 0, (0...23).contains(intent.earliestHour),
            Catalog.movies.contains(where: { $0.id == intent.movieID && !$0.comingSoon }) else { return [] }
        let candidates: [SessionChoice] = Catalog.screenings.compactMap { session in
            guard session.priceCents <= intent.budgetCents,
                intent.cinemaID == nil || session.cinemaID == intent.cinemaID,
                intent.format == "全部" || session.format == intent.format,
                (Int(session.time.prefix(2)) ?? -1) >= intent.earliestHour,
                let seats = BookingJourney.available(session, movie: intent.movieID, day: intent.day, count: intent.count, state: state, now: now).first else { return nil }
            return SessionChoice(intent: intent, screening: session, seats: seats, benefits: [])
        }
        var result: [SessionChoice] = []
        for benefit in ChoiceBenefit.allCases {
            guard var best = candidates.min(by: { lhs, rhs in
                let a: Double, b: Double
                switch benefit {
                case .price: a = Double(lhs.screening.priceCents); b = Double(rhs.screening.priceCents)
                case .distance: a = lhs.screening.cinema.distance; b = rhs.screening.cinema.distance
                case .seats: a = seatScore(lhs.seats); b = seatScore(rhs.seats)
                }
                if a != b { return a < b }
                if lhs.screening.time != rhs.screening.time { return lhs.screening.time < rhs.screening.time }
                return lhs.screening.id < rhs.screening.id
            }) else { continue }
            if let index = result.firstIndex(where: { $0.id == best.id }) { result[index].benefits.append(benefit) }
            else { best.benefits = [benefit]; result.append(best) }
        }
        return result
    }
    @discardableResult static func select(_ choice: SessionChoice, state: inout AppSnapshot, now: Date) throws -> BookingDraft {
        let intent = choice.intent
        guard let session = Catalog.screenings.first(where: { $0.id == choice.screening.id }), session == choice.screening,
            session.priceCents <= intent.budgetCents, (1...4).contains(intent.count),
            intent.cinemaID == nil || session.cinemaID == intent.cinemaID,
            intent.format == "全部" || session.format == intent.format,
            (0...23).contains(intent.earliestHour), (Int(session.time.prefix(2)) ?? -1) >= intent.earliestHour,
            Catalog.movies.contains(where: { $0.id == intent.movieID && !$0.comingSoon }),
            choice.seats.count == intent.count,
            BookingJourney.available(session, movie: intent.movieID, day: intent.day, count: intent.count, state: state, now: now).contains(choice.seats) else { throw JourneyError.notAvailable }
        let draft = choice.draft
        state.draft = draft
        return draft
    }
}
