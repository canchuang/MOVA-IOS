import Foundation

@main struct CoreChecks {
    static var checks = 0
    static func expect(_ value: @autoclosure () -> Bool, _ message: String) { precondition(value(), message); checks += 1 }
    static func fails(_ error: BookingError, _ operation: () throws -> Void) { do { try operation(); fatalError("Expected \(error)") } catch let actual as BookingError { expect(actual == error, "Wrong error: \(actual)") } catch { fatalError("Unexpected error: \(error)") } }
    static func main() throws {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let today = DayKey.upcoming(now: now)[1]
        expect(DayKey.date("2026-02-30") == nil, "Invalid calendar day")
        expect(DayKey.upcoming(now: now).count == 7, "Seven dates")
        expect(Money.text(4550) == "¥45.50", "Cents formatting")
        expect(Money.text(8100) == "¥81", "Integer formatting")
        let bill = BookingEngine.bill(priceCents: 4550, count: 2, coupon: Catalog.coupons[0])
        expect(bill == Bill(subtotalCents: 9100, discountCents: 1000), "91 - 10 = 81")
        expect(bill.totalCents == 8100, "Total")
        expect(BookingEngine.bill(priceCents: 4550, count: 1, coupon: Catalog.coupons[0]).discountCents == 0, "Threshold respected")
        var state = AppSnapshot()
        let draft = BookingDraft(movieID: "resident", screeningID: "s0", day: today, seats: ["G5", "G6"])
        let o = try BookingEngine.createOrder(&state, draft: draft, now: now)
        expect(o.bill.totalCents == 8100, "Created order bill")
        expect(BookingEngine.occupied(state, draft: draft, now: now).contains("G5"), "Pending seat locked")
        fails(.seatTaken) { _ = try BookingEngine.createOrder(&state, draft: draft, now: now) }
        var otherDate = draft; otherDate.day = DayKey.upcoming(now: now)[2]
        expect(!BookingEngine.occupied(state, draft: otherDate, now: now).contains("G5"), "Date isolation")
        var otherFilm = draft; otherFilm.movieID = "detective"
        expect(!BookingEngine.occupied(state, draft: otherFilm, now: now).contains("G5"), "Film isolation")
        var otherSession = draft; otherSession.screeningID = "s1"
        expect(!BookingEngine.occupied(state, draft: otherSession, now: now).contains("G5"), "Session isolation")
        _ = try BookingEngine.pay(&state, orderID: o.id, method: .alipay, now: now.addingTimeInterval(1))
        expect(state.orders[0].status == .paid && state.usedCoupons.contains("night"), "Paid and coupon consumed")
        _ = try BookingEngine.pay(&state, orderID: o.id, method: .wechat, now: now.addingTimeInterval(2))
        expect(state.orders[0].payment == .alipay, "Payment idempotent")
        expect(BookingEngine.occupied(state, draft: draft, now: now.addingTimeInterval(700)).contains("G5"), "Paid seats retained")
        var second = draft; second.seats = ["H5", "H6"]
        fails(.couponUnavailable) { _ = try BookingEngine.createOrder(&state, draft: second, now: now) }
        // Two pending orders may reference one coupon; only one may consume it.
        var conflict = AppSnapshot(); let first = try BookingEngine.createOrder(&conflict, draft: draft, now: now)
        let next = try BookingEngine.createOrder(&conflict, draft: second, now: now)
        _ = try BookingEngine.pay(&conflict, orderID: first.id, method: .wechat, now: now)
        fails(.couponUnavailable) { _ = try BookingEngine.pay(&conflict, orderID: next.id, method: .wechat, now: now) }
        expect(conflict.orders.first { $0.id == next.id }!.bill.totalCents == 8100, "No silent repricing")
        try BookingEngine.removeCoupon(&conflict, orderID: next.id)
        expect(conflict.orders.first { $0.id == next.id }!.bill.totalCents == 9100, "Explicit repricing")
        _ = try BookingEngine.pay(&conflict, orderID: next.id, method: .wechat, now: now)
        var expired = AppSnapshot(); let exp = try BookingEngine.createOrder(&expired, draft: draft, now: now)
        fails(.paymentExpired) { _ = try BookingEngine.pay(&expired, orderID: exp.id, method: .wechat, now: now.addingTimeInterval(600)) }
        expect(expired.orders[0].status == .expired, "Expiry recorded")
        expect(!BookingEngine.occupied(expired, draft: draft, now: now.addingTimeInterval(600)).contains("G5"), "Expired seats released")
        var cancelled = AppSnapshot(); let can = try BookingEngine.createOrder(&cancelled, draft: draft, now: now)
        try BookingEngine.cancel(&cancelled, id: can.id)
        expect(cancelled.usedCoupons.isEmpty, "Cancel doesn't consume coupon")
        expect(!BookingEngine.occupied(cancelled, draft: draft, now: now).contains("G5"), "Cancelled seats released")
        fails(.orderClosed) { _ = try BookingEngine.pay(&cancelled, orderID: can.id, method: .card, now: now) }
        for seats in [[String](), ["G5", "G5"], ["Z9"], ["A0"], ["H9"], ["G5", "G6", "G7", "G8", "H8"]] {
            var invalid = draft; invalid.seats = seats; var fresh = AppSnapshot()
            fails(.invalidSeats) { _ = try BookingEngine.createOrder(&fresh, draft: invalid, now: now) }
        }
        var invalidSession = draft; invalidSession.screeningID = "unknown"; var fresh = AppSnapshot()
        fails(.invalidSession) { _ = try BookingEngine.createOrder(&fresh, draft: invalidSession, now: now) }
        var past = draft; past.day = "2000-01-01"
        fails(.invalidDay) { _ = try BookingEngine.createOrder(&fresh, draft: past, now: now) }
        for n in 1...4 {
            let seats = BookingEngine.recommend(count: n, occupied: Catalog.sold)
            expect(seats.count == n && seats.allSatisfy { !Catalog.sold.contains($0) }, "Available recommendation")
            let cols = seats.compactMap { Int($0.suffix(1)) }
            expect(!(cols.min()! <= 4 && cols.max()! > 4), "No aisle crossing")
        }
        let allSeats = Set((0..<8).flatMap { row in (1...8).map { String(UnicodeScalar(65 + row)!) + "\($0)" } })
        expect(BookingEngine.recommend(count: 2, occupied: allSeats).isEmpty, "Full hall")
        expect(BookingEngine.countdown(o, now: now.addingTimeInterval(-1)) == "10:00", "Clock clamp")
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let file = SnapshotFile(url: dir.appendingPathComponent("state.json"))
        expect(tryLoad(file) == AppSnapshot(), "Missing file empty")
        state.nickname = "颜夕和"; state.wishes.insert("dune"); state.draft = second
        state.reservations = [Reservation(movieID: "dune", cinemaID: "starlight", day: today, count: 2, budgetCents: 6000)]
        try file.save(state); let restored = try file.load()
        expect(restored == state, "All data survives restart")
        let bad = Data("broken".utf8); try bad.write(to: file.url)
        do { _ = try file.load(); fatalError("Corrupt data must throw") } catch { checks += 1 }
        expect((try? Data(contentsOf: file.url)) == bad, "Corrupt file retained")
        checks += try JourneyChecks.run()
        checks += try DiscoveryChecks.run()
        checks += try PlannerChecks.run()
        print("PASS: \(checks) Swift core checks")
    }
    static func tryLoad(_ file: SnapshotFile) -> AppSnapshot { (try? file.load()) ?? AppSnapshot() }
}
