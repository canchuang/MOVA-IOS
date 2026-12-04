import Foundation

enum DiscoveryChecks {
    static func run() throws -> Int {
        var checks = 0
        func check(_ value: Bool, _ reason: String) { precondition(value, reason); checks += 1 }
        let now = DayKey.date("2026-12-04")!.addingTimeInterval(8 * 3600)
        var state = AppSnapshot()
        let draft = BookingDraft(movieID: "resident", screeningID: "s0", day: "2026-12-05", seats: ["G5", "G6"], couponID: nil)
        let pending = try BookingEngine.createOrder(&state, draft: draft, now: now)
        check(DiscoveryGuide.pending(state, now: now)?.id == pending.id, "Pending order shortcut")
        check(DiscoveryGuide.pending(state, now: pending.expiresAt) == nil, "Expired hold is not offered")
        check(DiscoveryGuide.nextTicket(state, now: now) == nil, "Unpaid orders do not expose tickets")
        _ = try BookingEngine.pay(&state, orderID: pending.id, method: .wechat, now: now)
        let paid = state.orders[0]
        var later = paid; later.id = UUID(); later.day = "2026-12-06"
        var issuing = paid; issuing.id = UUID(); issuing.fulfillment = .issuing
        var refunded = paid; refunded.id = UUID(); refunded.fulfillment = .refunded
        state.orders = [later, refunded, issuing, paid]
        check(DiscoveryGuide.nextTicket(state, now: now)?.id == paid.id, "Nearest issued ticket wins over list order")
        state.orders = [issuing, refunded]
        check(DiscoveryGuide.nextTicket(state, now: now) == nil, "Issuing/refunded orders do not expose tickets")
        state.orders = [paid]
        check(DiscoveryGuide.nextTicket(state, now: DayKey.date("2026-12-06")!) == nil, "Past shows do not appear as upcoming")
        var park = paid; park.id = UUID(); park.screeningID = "s1"
        state.orders = [paid, paid, park, refunded, issuing]
        check(Set(DiscoveryGuide.recentCinemas(state).map(\.id)) == Set(["starlight", "park"]), "Recent cinemas deduplicate issued purchases")
        state.nickname = "已登录"; state.wishes = ["dune"]
        let resident = Catalog.movie("resident")
        check(DiscoveryGuide.recommendationReason(for: resident, state: state) == nil, "A nickname does not imply genre preferences")
        state.preferences.recommendations = true
        check(DiscoveryGuide.recommendationReason(for: resident, state: state)?.contains("沙丘3") == true, "Recommendation cites actual saved preference")
        check(DiscoveryGuide.featured(state).id == "resident", "A matching hot movie is selected")
        state.preferences.recommendations = false
        check(DiscoveryGuide.recommendationReason(for: resident, state: state) == nil, "Opt-out removes personalized claims")
        let url = DiscoveryGuide.mapSearchURL(cinema: Catalog.cinema("starlight"))!
        let parts = URLComponents(url: url, resolvingAgainstBaseURL: false)!
        check(parts.scheme == "https" && parts.host == "maps.apple.com", "Map link uses expected provider")
        check(parts.queryItems?.first?.value?.contains("杭州 星光影城 滨兴路88号") == true, "Map query preserves sample location")
        let review = FilmReview(movieID: "resident", author: "测试", score: 8, text: "包含剧透的内容", containsSpoilers: true, createdAt: now)
        let restored = try JSONDecoder().decode(FilmReview.self, from: JSONEncoder().encode(review))
        check(restored.containsSpoilers == true, "Spoiler flag persists")
        var old = try JSONSerialization.jsonObject(with: JSONEncoder().encode(review)) as! [String: Any]
        old.removeValue(forKey: "containsSpoilers")
        let legacy = try JSONDecoder().decode(FilmReview.self, from: JSONSerialization.data(withJSONObject: old))
        check(legacy.containsSpoilers == nil && legacy.text == review.text, "Old reviews remain readable")
        state.reviews = [review]
        check(DiscoveryGuide.localScores(movieID: "resident", state: state) == [8], "Local average only uses local reviews")
        check(DiscoveryGuide.localScores(movieID: "detective", state: state).isEmpty, "Sample and other-film reviews do not inflate counts")
        return checks
    }
}
