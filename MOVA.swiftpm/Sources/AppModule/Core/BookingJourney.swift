import Foundation

enum Fulfillment: String, Codable { case issuing, issued, failed, refunding, refunded
    var label: String { switch self { case .issuing: return "出票中"; case .issued: return "待观影"; case .failed: return "出票失败"; case .refunding: return "退款处理中"; case .refunded: return "已退款" } }
}
extension TicketOrder {
    var delivery: Fulfillment { fulfillment ?? .issued }
    var hasTicket: Bool { status == .paid && delivery == .issued }
    var progressLabel: String { status == .paid ? delivery.label : status.label }
    var holdsSeats: Bool { status == .paid && delivery != .refunded }
}
extension Screening {
    func starts(day: String) -> Date? {
        guard let date = DayKey.date(day) else { return nil }
        let parts = time.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2 else { return nil }
        return DayKey.calendar.date(bySettingHour: parts[0], minute: parts[1], second: 0, of: date)
    }
    func ends(movie: Movie, day: String) -> String {
        guard let start = starts(day: day) else { return "" }
        let end = start.addingTimeInterval(Double(movie.duration * 60))
        let f = DateFormatter(); f.timeZone = DayKey.calendar.timeZone; f.dateFormat = "HH:mm"
        return (DayKey.string(end) == day ? "" : "次日 ") + f.string(from: end)
    }
    var policy: String { cinemaID == "starlight" || cinemaID == "river" || cinemaID == "park" ? "开场前1小时可退改 · 演示免手续费" : "本场不支持自助退改 · 出票失败原额退回" }
    var flexible: Bool { cinemaID == "starlight" || cinemaID == "river" || cinemaID == "park" }
}
enum JourneyError: Error, LocalizedError {
    case notAvailable, cannotRefund
    var errorDescription: String? { self == .notAvailable ? "场次或座位已变化，请重新选择。" : "当前订单不符合退改条件，请查看场次规则。" }
}
enum BookingJourney {
    static func groups(count: Int, occupied: Set<String>) -> [[String]] {
        guard (1...4).contains(count) else { return [] }
        var candidates: [(seats: [String], score: Double)] = []
        for row in 0..<8 { for col in 1...(9 - count) {
            if col <= 4 && col + count - 1 > 4 { continue }
            let seats = (0..<count).map { String(UnicodeScalar(65 + row)!) + "\(col + $0)" }
            if seats.allSatisfy({ !occupied.contains($0) }) {
                candidates.append((seats, abs(Double(row) - 4.5) * 2 + abs(Double(col) + Double(count - 1) / 2 - 4.5)))
            }
        } }
        return candidates.sorted { $0.score == $1.score ? $0.seats.joined() < $1.seats.joined() : $0.score < $1.score }.map(\.seats)
    }
    static func reason(_ seats: [String]) -> String {
        guard let first = seats.first, let row = first.utf8.first else { return "暂无推荐" }
        let columns = seats.compactMap { Int($0.suffix(1)) }.sorted()
        if columns.count != seats.count || !seats.allSatisfy({ $0.first == first.first }) || columns.last! - columns.first! + 1 != seats.count || (columns.first! <= 4 && columns.last! > 4) { return "手动选座 · 请核对是否符合同行人的位置偏好" }
        let region = row < 67 ? "前区" : row <= 70 ? "中后区" : "后区"
        return "\(region) · \(seats.count == 1 ? "单人座" : "\(seats.count)人连座") · 同排不跨过道，可手动调整"
    }
    static func available(_ session: Screening, movie: String, day: String, count: Int, state: AppSnapshot, now: Date) -> [[String]] {
        guard DayKey.upcoming(now: now).contains(day), let start = session.starts(day: day), start > now else { return [] }
        return groups(count: count, occupied: BookingEngine.occupied(state, draft: BookingDraft(movieID: movie, screeningID: session.id, day: day), now: now))
    }
    static func advance(_ state: inout AppSnapshot, now: Date) {
        for i in state.orders.indices {
            guard state.orders[i].status == .paid, let due = state.orders[i].transitionAt, due <= now else { continue }
            if state.orders[i].delivery == .issuing { state.orders[i].fulfillment = state.orders[i].simulateIssueFailure == true ? .failed : .issued }
            else if state.orders[i].delivery == .refunding { state.orders[i].fulfillment = .refunded }
            state.orders[i].transitionAt = nil
        }
    }
    static func canChange(_ order: TicketOrder, now: Date) -> Bool {
        order.hasTicket && order.screening.flexible && (order.screening.starts(day: order.day)?.timeIntervalSince(now) ?? 0) >= 3600
    }
    static func refund(_ state: inout AppSnapshot, id: UUID, now: Date) throws {
        guard let i = state.orders.firstIndex(where: { $0.id == id }), state.orders[i].status == .paid else { throw JourneyError.cannotRefund }
        if [.refunding, .refunded].contains(state.orders[i].delivery) { return }
        guard state.orders[i].delivery == .failed || canChange(state.orders[i], now: now) else { throw JourneyError.cannotRefund }
        state.orders[i].fulfillment = .refunding; state.orders[i].transitionAt = now.addingTimeInterval(2)
    }
    static func change(_ state: inout AppSnapshot, id: UUID, sessionID: String, day: String, now: Date) throws {
        guard let i = state.orders.firstIndex(where: { $0.id == id }), canChange(state.orders[i], now: now), let session = Catalog.screenings.first(where: { $0.id == sessionID }) else { throw JourneyError.cannotRefund }
        let old = state.orders[i]
        guard session.cinemaID == old.screening.cinemaID, session.priceCents == old.unitPriceCents,
            !(old.screeningID == sessionID && old.day == day), let start = session.starts(day: day), start.timeIntervalSince(now) >= 3600,
            let seats = available(session, movie: old.movieID, day: day, count: old.seats.count, state: state, now: now).first else { throw JourneyError.notAvailable }
        state.orders[i].screeningID = sessionID; state.orders[i].day = day; state.orders[i].seats = seats
    }
}
