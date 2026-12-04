import Foundation

enum PlannerChecks {
    static func run() throws -> Int {
        var checks = 0
        func check(_ condition: Bool, _ reason: String) { precondition(condition, reason); checks += 1 }
        let now = DayKey.date("2026-12-04")!.addingTimeInterval(8 * 3600)
        let intent = BookingIntent(movieID: "resident", day: "2026-12-05", count: 2, budgetCents: 5000)
        var state = AppSnapshot()
        let plans = ScreeningPlanner.choices(for: intent, state: state, now: now)
        check((1...3).contains(plans.count), "At most three comparable plans")
        check(Set(plans.map(\.id)).count == plans.count, "No duplicate screening cards")
        check(plans.flatMap(\.benefits).count == 3, "All comparison directions are represented")
        check(plans.first(where: { $0.benefits.contains(.price) })?.screening.id == "s2", "Cheapest eligible screening")
        check(plans.first(where: { $0.benefits.contains(.distance) })?.screening.cinemaID == "starlight", "Nearest eligible cinema")
        for plan in plans {
            check(plan.seats.count == 2 && plan.screening.priceCents <= 5000, "Party and budget constraints")
            check(BookingJourney.groups(count: 2, occupied: Catalog.sold).contains(plan.seats), "Only eligible adjacent seats")
        }
        var oneCinema = intent; oneCinema.cinemaID = "river"
        let merged = ScreeningPlanner.choices(for: oneCinema, state: state, now: now)
        check(merged.count == 1 && merged[0].benefits.count == 3, "Same winner merges reasons instead of inventing alternatives")
        var evening = intent; evening.earliestHour = 18
        let eveningPlans = ScreeningPlanner.choices(for: evening, state: state, now: now)
        check(!eveningPlans.isEmpty && eveningPlans.allSatisfy { $0.screening.time >= "18:00" && $0.screening.priceCents <= 5000 }, "Evening budget never silently relaxed")
        var incompatible = oneCinema; incompatible.format = "IMAX"
        check(ScreeningPlanner.choices(for: incompatible, state: state, now: now).isEmpty, "Cinema and format constraints both apply")
        let tight = BookingIntent(movieID: "resident", day: intent.day, count: 2, budgetCents: 1000)
        check(ScreeningPlanner.choices(for: tight, state: state, now: now).isEmpty, "No fabricated plan above budget")
        let invalid = BookingIntent(movieID: "resident", day: intent.day, count: 0, budgetCents: 5000)
        check(ScreeningPlanner.choices(for: invalid, state: state, now: now).isEmpty, "Invalid party rejected")
        let future = BookingIntent(movieID: "dune", day: intent.day, count: 2, budgetCents: 5000)
        check(ScreeningPlanner.choices(for: future, state: state, now: now).isEmpty, "Unreleased movie cannot produce bookings")
        let choice = plans[0]
        let selected = try ScreeningPlanner.select(choice, state: &state, now: now)
        check(state.draft == selected && selected == choice.draft && state.orders.isEmpty, "Selecting plan only saves a draft, never charges or creates order")
        let old = BookingDraft(movieID: "detective", screeningID: "s5", day: intent.day, seats: ["G5"])
        _ = try BookingEngine.createOrder(&state, draft: choice.draft, now: now)
        state.draft = old
        let lockedState = state
        do { _ = try ScreeningPlanner.select(choice, state: &state, now: now); preconditionFailure("Stale seats must be rejected") }
        catch { check(state == lockedState, "Seat race preserves original draft and orders") }
        var fresh = AppSnapshot(); fresh.draft = old
        let tooLate = choice.screening.starts(day: intent.day)!.addingTimeInterval(1)
        do { _ = try ScreeningPlanner.select(choice, state: &fresh, now: tooLate); preconditionFailure("Started show must fail") }
        catch { check(fresh.draft == old, "Time rechecked at selection") }
        let fakeSession = Screening(id: choice.screening.id, time: choice.screening.time, cinemaID: choice.screening.cinemaID, format: choice.screening.format, hall: choice.screening.hall, priceCents: choice.screening.priceCents + 100)
        let fake = SessionChoice(intent: intent, screening: fakeSession, seats: choice.seats, benefits: [.price])
        do { _ = try ScreeningPlanner.select(fake, state: &fresh, now: now); preconditionFailure("Changed price snapshot must fail") }
        catch { check(fresh.draft == old, "Changed quote does not silently replace selection") }
        // Occupy the cheapest show's best seats: the seat-quality winner should move elsewhere.
        var qualityState = AppSnapshot()
        let occupied = BookingDraft(movieID: "resident", screeningID: "s2", day: intent.day, seats: ["F4", "F5", "E3", "E4"], couponID: nil)
        _ = try BookingEngine.createOrder(&qualityState, draft: occupied, now: now)
        let adjusted = ScreeningPlanner.choices(for: intent, state: qualityState, now: now)
        check(adjusted.first(where: { $0.benefits.contains(.seats) })?.screening.id != "s2", "Seat quality responds to actual occupancy")
        let freeSeats = (0..<8).flatMap { row in (1...8).map { String(UnicodeScalar(65 + row)!) + "\($0)" } }.filter { !Catalog.sold.contains($0) }
        var full = AppSnapshot()
        for session in Catalog.screenings {
            for offset in stride(from: 0, to: freeSeats.count, by: 4) {
                let seats = Array(freeSeats[offset..<min(offset + 4, freeSeats.count)])
                _ = try BookingEngine.createOrder(&full, draft: BookingDraft(movieID: "resident", screeningID: session.id, day: intent.day, seats: seats, couponID: nil), now: now)
            }
        }
        check(ScreeningPlanner.choices(for: intent, state: full, now: now).isEmpty, "Sold-out shows never produce plans")
        return checks
    }
}
