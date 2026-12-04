import Foundation

enum JourneyChecks {
    static func run() throws -> Int {
        var count = 0
        func check(_ value: Bool, _ message: String) { precondition(value, message); count += 1 }
        let now = DayKey.date("2026-12-04")!.addingTimeInterval(8 * 3600)
        let day = "2026-12-05"
        let session = Catalog.screening("s0")
        for n in 1...4 {
            let groups = BookingJourney.groups(count: n, occupied: Catalog.sold)
            check(!groups.isEmpty, "Recommendations available")
            check(Set(groups.map { $0.joined() }).count == groups.count, "Rotation has no duplicate groups")
            for seats in groups {
                check(seats.count == n && seats.allSatisfy { !Catalog.sold.contains($0) && BookingEngine.validSeat($0) }, "Valid available seats")
                let c = seats.compactMap { Int($0.suffix(1)) }.sorted()
                check(c.last! - c.first! + 1 == n && !(c.first! <= 4 && c.last! > 4), "Adjacent, no aisle crossing")
            }
        }
        check(session.ends(movie: Catalog.movie("resident"), day: day) == "14:14", "End time uses duration")
        check(BookingJourney.available(session, movie: "resident", day: "2026-12-04", count: 2, state: AppSnapshot(), now: now.addingTimeInterval(8 * 3600)).isEmpty, "Past sessions filtered")
        var state = AppSnapshot()
        let draft = BookingDraft(movieID: "resident", screeningID: "s0", day: day, seats: ["G5", "G6"])
        let order = try BookingEngine.createOrder(&state, draft: draft, now: now)
        _ = try BookingEngine.pay(&state, orderID: order.id, method: .alipay, now: now)
        check(state.orders[0].hasTicket, "Legacy paid orders still have tickets")
        var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(state)) as! [String: Any]
        var orders = json["orders"] as! [[String: Any]]
        for key in ["fulfillment", "transitionAt", "simulateIssueFailure"] { orders[0].removeValue(forKey: key) }
        json["orders"] = orders
        let legacy = try JSONDecoder().decode(AppSnapshot.self, from: JSONSerialization.data(withJSONObject: json))
        check(legacy.orders[0].hasTicket, "Old JSON compatibility")
        state.orders[0].fulfillment = .issuing; state.orders[0].simulateIssueFailure = true; state.orders[0].transitionAt = now.addingTimeInterval(2)
        check(!state.orders[0].hasTicket, "No barcode while issuing")
        BookingJourney.advance(&state, now: now.addingTimeInterval(3))
        check(state.orders[0].delivery == .failed && !state.orders[0].hasTicket, "Issuing failure")
        check(state.usedCoupons.contains("night"), "Coupon held until refund completes")
        try BookingJourney.refund(&state, id: order.id, now: now.addingTimeInterval(3))
        try BookingJourney.refund(&state, id: order.id, now: now.addingTimeInterval(3))
        check(state.orders[0].delivery == .refunding, "Refund idempotent")
        BookingJourney.advance(&state, now: now.addingTimeInterval(6))
        check(state.orders[0].delivery == .refunded && !state.orders[0].hasTicket, "Refund completed, barcode unavailable")
        check(!state.usedCoupons.contains("night"), "Coupon restored")
        check(!BookingEngine.occupied(state, draft: draft, now: now).contains("G5"), "Refund releases seats")
        var changed = AppSnapshot()
        let second = try BookingEngine.createOrder(&changed, draft: draft, now: now)
        _ = try BookingEngine.pay(&changed, orderID: second.id, method: .wechat, now: now)
        try BookingJourney.change(&changed, id: second.id, sessionID: "s5", day: day, now: now)
        check(changed.orders[0].screeningID == "s5" && changed.orders[0].bill == second.bill, "Reschedule retains price")
        check(!BookingEngine.occupied(changed, draft: draft, now: now).contains("G5"), "Reschedule releases old seats")
        let saved = changed
        do { try BookingJourney.change(&changed, id: second.id, sessionID: "s1", day: day, now: now); preconditionFailure("Different cinema must fail") } catch { check(changed == saved, "Failed reschedule is atomic") }
        let persisted = try JSONDecoder().decode(AppSnapshot.self, from: JSONEncoder().encode(state))
        check(persisted == state, "New lifecycle survives restart")
        return count
    }
}
