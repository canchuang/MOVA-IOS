import Foundation

enum BookingError: Error, LocalizedError, Equatable {
    case invalidSession, invalidDay, invalidSeats, seatTaken, couponUnavailable, missingOrder, orderClosed, paymentExpired
    var errorDescription: String? {
        switch self {
        case .invalidSession: return "这个场次已不可用，请重新选择。"
        case .invalidDay: return "观影日期已失效，请重新选择。"
        case .invalidSeats: return "请选择1到4个有效座位。"
        case .seatTaken: return "座位已被占用，请重新选座。"
        case .couponUnavailable: return "优惠券已不可用，请返回订单重新确认金额。"
        case .missingOrder: return "未找到这个订单。"
        case .orderClosed: return "订单已关闭，座位已释放。"
        case .paymentExpired: return "支付已超时，座位已释放。"
        }
    }
}
enum BookingEngine {
    static func bill(priceCents: Int, count: Int, coupon: Coupon?) -> Bill {
        let subtotal = max(0, priceCents) * max(0, count)
        let discount = coupon.map { subtotal >= $0.minimumCents ? min($0.valueCents, subtotal) : 0 } ?? 0
        return Bill(subtotalCents: subtotal, discountCents: discount)
    }
    static func expire(_ state: inout AppSnapshot, now: Date) {
        for i in state.orders.indices where state.orders[i].status == .pending && state.orders[i].expiresAt <= now {
            state.orders[i].status = .expired
        }
    }
    static func occupied(_ state: AppSnapshot, draft: BookingDraft, now: Date) -> Set<String> {
        var result = Catalog.sold
        for o in state.orders where o.movieID == draft.movieID && o.screeningID == draft.screeningID && o.day == draft.day {
            if o.holdsSeats || (o.status == .pending && o.expiresAt > now) { result.formUnion(o.seats) }
        }
        return result
    }
    static func recommend(count: Int, occupied: Set<String>) -> [String] {
        guard (1...4).contains(count) else { return [] }
        var best: [String] = []; var bestScore = Double.infinity
        for row in 2..<8 {
            for col in 1...(9 - count) {
                if col <= 4 && col + count - 1 > 4 { continue }
                let seats = (0..<count).map { String(UnicodeScalar(65 + row)!) + "\(col + $0)" }
                let score = abs(Double(row) - 4.5) * 2 + abs(Double(col) + Double(count - 1) / 2 - 4.5)
                if seats.allSatisfy({ !occupied.contains($0) }) && score < bestScore { best = seats; bestScore = score }
            }
        }
        return best
    }
    static func validSeat(_ seat: String) -> Bool {
        let bytes = Array(seat.utf8)
        return bytes.count == 2 && (65...72).contains(bytes[0]) && (49...56).contains(bytes[1])
    }
    static func createOrder(_ state: inout AppSnapshot, draft: BookingDraft, now: Date) throws -> TicketOrder {
        expire(&state, now: now)
        guard let movie = Catalog.movies.first(where: { $0.id == draft.movieID }), !movie.comingSoon,
              let session = Catalog.screenings.first(where: { $0.id == draft.screeningID }) else { throw BookingError.invalidSession }
        guard DayKey.upcoming(now: now).contains(draft.day) else { throw BookingError.invalidDay }
        guard let start = session.starts(day: draft.day), start > now else { throw BookingError.invalidSession }
        guard (1...4).contains(draft.seats.count), Set(draft.seats).count == draft.seats.count,
              draft.seats.allSatisfy(validSeat) else { throw BookingError.invalidSeats }
        let occupied = occupied(state, draft: draft, now: now)
        guard draft.seats.allSatisfy({ !occupied.contains($0) }) else { throw BookingError.seatTaken }
        let coupon = Catalog.coupons.first { $0.id == draft.couponID }
        if let id = draft.couponID {
            guard let c = coupon, !state.usedCoupons.contains(id), session.priceCents * draft.seats.count >= c.minimumCents else { throw BookingError.couponUnavailable }
        }
        let order = TicketOrder(movieID: draft.movieID, screeningID: draft.screeningID, day: draft.day,
            seats: draft.seats.sorted(), unitPriceCents: session.priceCents, couponID: draft.couponID,
            bill: bill(priceCents: session.priceCents, count: draft.seats.count, coupon: coupon),
            createdAt: now, expiresAt: min(now.addingTimeInterval(600), start), payment: state.preferences.payment)
        state.orders.insert(order, at: 0); state.draft = nil
        return order
    }
    @discardableResult static func pay(_ state: inout AppSnapshot, orderID: UUID, method: PaymentMethod, now: Date) throws -> TicketOrder {
        expire(&state, now: now)
        guard let i = state.orders.firstIndex(where: { $0.id == orderID }) else { throw BookingError.missingOrder }
        if state.orders[i].status == .paid { return state.orders[i] } // duplicate tap is idempotent
        if state.orders[i].status == .expired { throw BookingError.paymentExpired }
        guard state.orders[i].status == .pending else { throw BookingError.orderClosed }
        let o = state.orders[i]
        if let couponID = o.couponID, state.usedCoupons.contains(couponID) { throw BookingError.couponUnavailable }
        state.orders[i].status = .paid; state.orders[i].paidAt = now; state.orders[i].payment = method
        state.preferences.payment = method
        return state.orders[i]
    }
    static func removeCoupon(_ state: inout AppSnapshot, orderID: UUID) throws {
        guard let i = state.orders.firstIndex(where: { $0.id == orderID }), state.orders[i].status == .pending else { throw BookingError.orderClosed }
        state.orders[i].couponID = nil
        state.orders[i].bill = bill(priceCents: state.orders[i].unitPriceCents, count: state.orders[i].seats.count, coupon: nil)
    }
    static func cancel(_ state: inout AppSnapshot, id: UUID) throws {
        guard let i = state.orders.firstIndex(where: { $0.id == id }) else { throw BookingError.missingOrder }
        guard state.orders[i].status == .pending else { throw BookingError.orderClosed }
        state.orders[i].status = .cancelled
    }
    static func countdown(_ order: TicketOrder, now: Date) -> String {
        let seconds = min(600, max(0, Int(ceil(order.expiresAt.timeIntervalSince(now)))))
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }
}
