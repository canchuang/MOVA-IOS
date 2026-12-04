import SwiftUI
@MainActor final class MOVAStore: ObservableObject {
    @Published private(set) var snapshot = AppSnapshot()
    @Published var message: String?
    private var file: SnapshotFile?
    private var storageBlocked = false
    init() {
        do { let f = try SnapshotFile.applicationFile(); file = f; snapshot = try f.load() }
        catch { storageBlocked = true; message = "未能读取本地数据。原文件已保留，请在设置中重试读取。" }
        refresh()
    }
    func commit(_ operation: (inout AppSnapshot) throws -> Void) {
        guard !storageBlocked else { message = "本地数据尚未读取成功，请先在设置中重试。"; return }
        var updated = snapshot
        do {
            try operation(&updated)
            guard let file else { throw CocoaError(.fileWriteUnknown) }
            try file.save(updated)
            snapshot = updated
        } catch { message = error.localizedDescription }
    }
    func refresh(now: Date = Date()) {
        var next = snapshot
        BookingEngine.expire(&next, now: now)
        BookingJourney.advance(&next, now: now)
        if let draft = next.draft, !DayKey.upcoming(now: now).contains(draft.day) { next.draft = nil }
        if next != snapshot { commit { $0 = next } }
    }
    func retryStorage() {
        do { let f = try SnapshotFile.applicationFile(); let loaded = try f.load(); file = f; storageBlocked = false; snapshot = loaded; refresh() }
        catch { message = "仍无法读取数据，原文件未修改：\(error.localizedDescription)" }
    }
    func reset() {
        do { let f = try SnapshotFile.applicationFile(); try f.save(AppSnapshot()); file = f; snapshot = AppSnapshot(); storageBlocked = false }
        catch { message = error.localizedDescription }
    }
    func toggleWish(_ id: String) { commit { if $0.wishes.contains(id) { $0.wishes.remove(id) } else { $0.wishes.insert(id) } } }
    func toggleSeen(_ id: String) { commit { if $0.seen.contains(id) { $0.seen.remove(id) } else { $0.seen.insert(id) } } }
    func toggleLike(_ id: UUID) { commit { if $0.likedReviews.contains(id) { $0.likedReviews.remove(id) } else { $0.likedReviews.insert(id) } } }
    func start(movie: String, screening: String, day: String) { commit { state in
        guard !BookingJourney.available(Catalog.screening(screening), movie: movie, day: day, count: 1, state: state, now: Date()).isEmpty else { throw JourneyError.notAvailable }
        state.draft = BookingDraft(movieID: movie, screeningID: screening, day: day, couponID: nil)
    } }
    func selectChoice(_ choice: SessionChoice) -> Bool {
        var selected: BookingDraft?
        commit { state in selected = try ScreeningPlanner.select(choice, state: &state, now: Date()) }
        return selected != nil && snapshot.draft == selected
    }
    func setSeats(_ seats: [String]) {
        commit { state in
            guard var draft = state.draft else { throw BookingError.invalidSeats }
            let occupied = BookingEngine.occupied(state, draft: draft, now: Date())
            guard seats.count <= 4, Set(seats).count == seats.count, seats.allSatisfy(BookingEngine.validSeat) else { throw BookingError.invalidSeats }
            guard seats.allSatisfy({ !occupied.contains($0) }) else { throw BookingError.seatTaken }
            draft.seats = seats.sorted(); state.draft = draft
        }
    }
    func toggleSeat(_ seat: String) {
        guard let draft = snapshot.draft else { return }
        var seats = draft.seats
        if seats.contains(seat) { seats.removeAll { $0 == seat } } else { seats.append(seat) }
        setSeats(seats)
    }
    func chooseCoupon(_ id: String?) { commit { $0.draft?.couponID = id } }
    func autoCoupon() {
        guard let draft = snapshot.draft else { return }
        let subtotal = Catalog.screening(draft.screeningID).priceCents * draft.seats.count
        let coupon = Catalog.coupons.filter { !snapshot.usedCoupons.contains($0.id) && subtotal >= $0.minimumCents }.max { $0.valueCents < $1.valueCents }
        chooseCoupon(coupon?.id)
    }
    func createOrder() -> UUID? {
        var id: UUID?
        commit { state in
            guard let draft = state.draft else { throw BookingError.invalidSeats }
            id = try BookingEngine.createOrder(&state, draft: draft, now: Date()).id
        }
        return id.flatMap { value in snapshot.orders.contains { $0.id == value } ? value : nil }
    }
    func pay(_ id: UUID, method: PaymentMethod, issueFailure: Bool = false) -> Bool {
        refresh(); commit { state in
            let wasPending = state.orders.first { $0.id == id }?.status == .pending
            _ = try BookingEngine.pay(&state, orderID: id, method: method, now: Date())
            if wasPending, let i = state.orders.firstIndex(where: { $0.id == id }) {
                state.orders[i].fulfillment = .issuing; state.orders[i].transitionAt = Date().addingTimeInterval(2)
                state.orders[i].simulateIssueFailure = issueFailure
            }
        }
        return snapshot.orders.first { $0.id == id }?.status == .paid
    }
    func refund(_ id: UUID) { commit { try BookingJourney.refund(&$0, id: id, now: Date()) } }
    func changeOrder(_ id: UUID, session: String, day: String) { commit { try BookingJourney.change(&$0, id: id, sessionID: session, day: day, now: Date()) } }
    func cancel(_ id: UUID) { commit { try BookingEngine.cancel(&$0, id: id) } }
    func removeCoupon(_ id: UUID) { commit { try BookingEngine.removeCoupon(&$0, orderID: id) } }
    func saveReservation(_ value: Reservation) {
        commit { state in
            guard DayKey.date(value.day) != nil, value.day >= DayKey.string(Date()), (1...4).contains(value.count), (2000...30000).contains(value.budgetCents) else { throw BookingError.invalidDay }
            state.reservations.removeAll { $0.movieID == value.movieID }; state.reservations.insert(value, at: 0); state.wishes.insert(value.movieID)
        }
    }
    func postReview(movieID: String, text: String, score: Double, containsSpoilers: Bool = false) -> Bool {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !snapshot.nickname.isEmpty, (5...500).contains(value.count), (1...10).contains(score) else { message = "请填写昵称、评分和至少5个字的影评。"; return false }
        let id = UUID()
        commit { $0.reviews.insert(FilmReview(id: id, movieID: movieID, author: $0.nickname, score: score, text: value, containsSpoilers: containsSpoilers, createdAt: Date()), at: 0); $0.seen.insert(movieID) }
        return snapshot.reviews.contains { $0.id == id }
    }
}
